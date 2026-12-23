#include "Rcpp.h"

#include "ritsuko/hdf5/vls/vls.hpp"
#include "H5Cpp.h"

#include "utils.h"
#include "extract_dimensions.h"

#include <algorithm>
#include <string>
#include <vector>
#include <cstdint>

//[[Rcpp::export(rng=false)]]
bool h5_use_vls(Rcpp::CharacterVector x) {
    size_t max = 0, sum = 0;
    for (Rcpp::String val : x) {
        size_t l = Rf_length(val.get_sexp());
        sum += l;
        max = std::max(max, l);
    }
    // Checking whether the pointer overhead is worth it.
    return max * x.size() > sum + 2 * sizeof(uint64_t) * x.size();
}

H5::DSetCreatPropList initialize_creat_prop_list(const std::vector<hsize_t>& chunks, int compress) {
    if (compress == 0) {
        return H5::DSetCreatPropList::DEFAULT;
    } else {
        H5::DSetCreatPropList cplist;
        H5Pset_obj_track_times(cplist.getId(), 0); // hm, don't know the C++ version of this.
        return cplist;
    }
}

//[[Rcpp::export(rng=false)]]
Rcpp::List h5_write_vls_array(
    Rcpp::RObject gptr,
    std::string pointers_name,
    std::string heap_name,
    Rcpp::CharacterVector x,
    Rcpp::RObject raw_dim,
    int compress,
    Rcpp::RObject raw_chunks,
    size_t buffer_size
) {
    auto ghandle = extract_group(gptr);

    auto dims = extract_dimensions(raw_dim);
    std::reverse(dims.begin(), dims.end()); // saving in native form, so we need to transpose to match the real fastest changing dimension.
    const size_t ndims = dims.size();

    size_t heap_length = 0;

    // Firstly saving the pointers.
    H5::DataSet phandle;
    {
        auto pdtype = ritsuko::hdf5::vls::define_pointer_datatype<uint64_t, uint64_t>();
        H5::DSetCreatPropList pcplist(H5::DSetCreatPropList::DEFAULT);
        H5Pset_obj_track_times(pcplist.getId(), false);
        pcplist.setFillTime(H5D_FILL_TIME_NEVER);

        if (ndims == 0) {
            if (x.size() != 1) {
                throw std::runtime_error("expected 'x' to have length 1 for 'scalar=true'");
            }
            Rcpp::String val(x[0]);

            ritsuko::hdf5::vls::Pointer<uint64_t, uint64_t> pbuffer;
            pbuffer.offset = 0;
            pbuffer.length = Rf_length(val.get_sexp());
            heap_length = pbuffer.length;

            phandle = ghandle.createDataSet(pointers_name, pdtype, H5S_SCALAR, pcplist);
            phandle.write(&pbuffer, pdtype);

        } else {
            bool is_empty = false;
            for (auto dd : dims) {
                if (dd == 0) {
                    is_empty = true;
                    break;
                }
            }
            if (compress && !is_empty) {
                auto chunkdims = extract_dimensions(raw_chunks);
                std::reverse(chunkdims.begin(), chunkdims.end()); // saving in native form, see comments below.
                for (I<decltype(ndims)> d = 0; d < ndims; ++d) {
                    chunkdims[d] = std::min(chunkdims[d], dims[d]);
                }
                pcplist.setShuffle();
                pcplist.setDeflate(compress);
                pcplist.setChunk(chunkdims.size(), chunkdims.data());
            }

            H5::DataSpace pdspace(ndims, dims.data()); 
            phandle = ghandle.createDataSet(pointers_name, pdtype, pdspace, pcplist);

            auto block = ritsuko::hdf5::pick_nd_block_dimensions(pcplist, dims, buffer_size);
            ritsuko::hdf5::IterateNdDataset iter(dims, block);
            std::vector<ritsuko::hdf5::vls::Pointer<uint64_t, uint64_t> > buffer;

            std::vector<uint64_t> cumulative(1);
            cumulative.reserve(x.size() + 1);
            for (Rcpp::String val : x) {
                size_t l = Rf_length(val.get_sexp());
                heap_length += l;
                cumulative.push_back(heap_length);
            }

            std::vector<hsize_t> jumps(ndims, 1);
            hsize_t jump = 1;
            for (size_t d1 = ndims; d1 > 0; --d1) { // reversing as HDF5's last dimension is the fastest changing.
                size_t d = d1 - 1; 
                jumps[d] = jump;
                jump *= dims[d];
            }
            std::vector<hsize_t> relative_position(ndims), reset(ndims);

            while (!iter.finished()) {
                hsize_t block_size = iter.current_block_size();
                buffer.resize(block_size);

                const auto& starts = iter.starts();
                const auto& counts = iter.counts();
                std::fill(relative_position.begin(), relative_position.end(), 0);

                size_t index = 0;
                for (size_t d = 0; d < ndims; ++d) {
                    index += jumps[d] * starts[d];
                    reset[d] = jumps[d] * counts[d];
                }

                for (hsize_t i = 0; i < block_size; ++i) {
                    buffer[i].offset = cumulative[index];
                    buffer[i].length = cumulative[index + 1] - cumulative[index];

                    for (hsize_t d1 = ndims; d1 > 0; --d1) { // again, HDF5's last dimension is the fastest changing, so we go back to front.
                        hsize_t d = d1 - 1;
                        auto& relpos = relative_position[d];
                        ++relpos;
                        index += jumps[d];
                        if (relpos < counts[d]) {
                            break;
                        } 
                        relpos = 0;
                        index -= reset[d];
                    }
                }

                phandle.write(buffer.data(), pdtype, iter.memory_space(), iter.file_space());
                iter.next();
            }
        }
    }

    // Now saving the heap.
    H5::DataSet hhandle;
    {
        H5::DSetCreatPropList hcplist;
        H5Pset_obj_track_times(hcplist.getId(), false);
        hcplist.setFillTime(H5D_FILL_TIME_NEVER);
        if (heap_length) {
            std::vector<hsize_t> chunks;
            chunks.push_back(std::ceil(std::sqrt(static_cast<double>(heap_length))));
            if (chunks.front() < 1000) {
                chunks[0] = std::min(static_cast<size_t>(1000), heap_length);
            } else if (chunks.front() > 50000) {
                chunks[0] = 50000;
            }
            hcplist.setShuffle();
            hcplist.setDeflate(compress);
            hcplist.setChunk(chunks.size(), chunks.data());
        }

        hsize_t hdims = heap_length;
        H5::DataSpace hspace(1, &hdims), mspace;
        hhandle = ghandle.createDataSet(heap_name, H5::PredType::NATIVE_UINT8, hspace, hcplist);

        std::vector<uint8_t> buffer;
        size_t vlen = x.size();
        hsize_t last = 0;
        auto save_buffer = [&]() -> void {
            hsize_t bsize = buffer.size();
            mspace.setExtentSimple(1, &bsize);
            mspace.selectAll();
            hspace.selectHyperslab(H5S_SELECT_SET, &bsize, &last);
            hhandle.write(buffer.data(), H5::PredType::NATIVE_UINT8, mspace, hspace);
        };

        for (size_t i = 0; i < vlen; ++i) {
            Rcpp::String val(x[i]);
            size_t len = Rf_length(val.get_sexp());
            auto cptr = reinterpret_cast<const unsigned char*>(val.get_cstring());
            buffer.insert(buffer.end(), cptr, cptr + len);
            if (buffer.size() < buffer_size) {
                continue;
            }
            save_buffer();
            last += buffer.size();
            buffer.clear();
        }

        if (!buffer.empty()) {
            save_buffer();
        }
    }

    Rcpp::XPtr<H5::DataSet> pptr(new H5::DataSet(std::move(phandle)), true);
    Rcpp::XPtr<H5::DataSet> hptr(new H5::DataSet(std::move(hhandle)), true);
    return Rcpp::List::create(
        Rcpp::Named("pointers") = std::move(pptr),
        Rcpp::Named("heap") = std::move(hptr)
    );
}
