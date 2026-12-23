#include "Rcpp.h"

#include "ritsuko/hdf5/vls/vls.hpp"
#include "H5Cpp.h"
#include "utils.h"

#include <algorithm>
#include <string>
#include <vector>
#include <cstdint>

//[[Rcpp::export(rng=false)]]
Rcpp::List h5_read_vls_array(
    Rcpp::RObject pptr,
    Rcpp::RObject hptr,
    std::size_t buffer_size,
    Rcpp::Nullable<Rcpp::CharacterVector> placeholder
) {
    const auto& phandle = extract_dataset(pptr);
    auto pspace = phandle.getSpace();

    const auto& hhandle = extract_dataset(hptr);
    auto hdspace = hhandle.getSpace();
    hsize_t hfull_length = ritsuko::hdf5::get_1d_length(hdspace, false);
    H5::DataSpace hmspace;

    hsize_t ndims = pspace.getSimpleExtentNdims();
    auto dtype = ritsuko::hdf5::vls::define_pointer_datatype<uint64_t, uint64_t>();
    std::vector<uint8_t> hbbuffer;
    std::string hsbuffer;

    bool has_placeholder = placeholder.isNotNull();
    std::string placeholder_value;
    if (has_placeholder) {
        Rcpp::CharacterVector raw_placeholder_array(placeholder);
        if (raw_placeholder_array.size() != 1) {
            throw std::runtime_error("expected 'placeholder' to be a character vector of length 1");
        }
        Rcpp::String placeholder_string(raw_placeholder_array[0]);
        if (placeholder_string == NA_STRING) {
            throw std::runtime_error("expected 'placeholder' to be a non-NA string");
        }
        placeholder_value = placeholder_string;
    }

    auto fill_heap_buffers = [&](hsize_t start, hsize_t count, Rcpp::CharacterVector& output, std::size_t index) -> void { 
        if (start > hfull_length || start + count > hfull_length) {
            throw std::runtime_error("VLS array pointers are out of range of the heap");
        }

        hsbuffer.clear();
        if (count) {
            hmspace.setExtentSimple(1, &count);
            hmspace.selectAll();
            hdspace.selectHyperslab(H5S_SELECT_SET, &count, &start);
            hbbuffer.resize(count);
            hhandle.read(hbbuffer.data(), H5::PredType::NATIVE_UINT8, hmspace, hdspace);
            const char* text_ptr = reinterpret_cast<const char*>(hbbuffer.data());
            hsbuffer.insert(hsbuffer.end(), text_ptr, text_ptr + ritsuko::hdf5::find_string_length(text_ptr, count));
        }

        if (has_placeholder && hsbuffer == placeholder_value) {
            output[index] = NA_STRING;
        } else {
            output[index] = hsbuffer;
        }
    };

    if (ndims == 0) {
        ritsuko::hdf5::vls::Pointer<std::uint64_t, std::uint64_t> pbuffer;
        hhandle.read(&pbuffer, dtype);
        Rcpp::CharacterVector output(1);
        fill_heap_buffers(pbuffer.offset, pbuffer.length, output, 0);
        return Rcpp::List::create(
            Rcpp::Named("value") = std::move(output),
            Rcpp::Named("dim") = Rcpp::IntegerVector()
        );
    }

    std::vector<hsize_t> dims(ndims); 
    pspace.getSimpleExtentDims(dims.data());
    auto block = ritsuko::hdf5::pick_nd_block_dimensions(phandle.getCreatePlist(), dims, buffer_size);
    ritsuko::hdf5::IterateNdDataset iter(dims, block);

    std::vector<hsize_t> jumps(ndims, 1);
    hsize_t prod = 1;
    for (size_t d1 = ndims; d1 > 0; --d1) {
        size_t d = d1 - 1;
        jumps[d] = prod;
        prod *= dims[d];
    }
    std::vector<hsize_t> relative_position(ndims), reset(ndims);
    Rcpp::CharacterVector output(prod);
    std::vector<ritsuko::hdf5::vls::Pointer<std::uint64_t, std::uint64_t> > buffer;

    while (!iter.finished()) {
        hsize_t block_size = iter.current_block_size();
        buffer.resize(block_size);
        phandle.read(buffer.data(), dtype, iter.memory_space(), iter.file_space());

        const auto& starts = iter.starts();
        const auto& counts = iter.counts();
        std::fill(relative_position.begin(), relative_position.end(), 0);

        size_t index = 0;
        for (size_t d = 0; d < ndims; ++d) {
            index += jumps[d] * starts[d];
            reset[d] = jumps[d] * counts[d];
        }

        for (hsize_t i = 0; i < block_size; ++i) {
            fill_heap_buffers(buffer[i].offset, buffer[i].length, output, index);
            for (size_t d1 = ndims; d1 > 0; --d1) { // HDF5's last dimension is the fastest changing.
                size_t d = d1 - 1;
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

        iter.next();
    }

    return Rcpp::List::create(
        Rcpp::Named("value") = std::move(output),
        Rcpp::Named("dim") = Rcpp::IntegerVector(dims.begin(), dims.end())
    );
}

