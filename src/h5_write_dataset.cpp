#include "Rcpp.h"
#include "H5Cpp.h"

#include "utils.h"
#include "extract_dimensions.h"

#include <cstddef>
#include <algorithm>
#include <cstring>
#include <vector>
#include <stdexcept>

void write_string_scalar_dataset(H5::DataSet& dhandle, Rcpp::StringVector svec) {
    H5::StrType stype(dhandle);

    if (stype.isVariableStr()) {
        Rcpp::String current(svec[0]);
        std::vector<const char*> ptrs(1);
        ptrs[0] = current.get_cstring();
        dhandle.write(ptrs.data(), stype);

    } else {
        const auto elsize = stype.getSize();
        auto tmp_buffer = sanisizer::create<std::vector<char> >(elsize);
        Rcpp::String current(svec[0]);
        const auto ptr = current.get_cstring();
        std::copy_n(
            ptr,
            sanisizer::min(elsize, std::strlen(ptr)),
            tmp_buffer.begin()
        );
        dhandle.write(tmp_buffer.data(), stype);
    }
}

// Writing it in full for testing purposes.
void write_string_dataset_test(H5::DataSet& dhandle, hsize_t len, Rcpp::StringVector svec) {
    H5::StrType stype(dhandle);

    if (stype.isVariableStr()) {
        auto block_ptrs = sanisizer::create<std::vector<const char*> >(len);
        auto block_strs = sanisizer::create<std::vector<Rcpp::String> >(len);
        for (I<decltype(len)> i = 0; i < len; ++i) {
            // Storing a temporary to ensure that the C string pointers are valid.
            block_strs[i] = Rcpp::String(svec[i]);
            block_ptrs[i] = block_strs[i].get_cstring();
        }
        dhandle.write(block_ptrs.data(), stype);

    } else {
        const auto elsize = stype.getSize();
        std::vector<char> block_buffer(sanisizer::product<typename std::vector<char>::size_type>(len, elsize));
        for (I<decltype(len)> i = 0; i < len; ++i) {
            Rcpp::String current(svec[i]);
            const auto ptr = current.get_cstring();
            std::copy_n(
                ptr,
                sanisizer::min(elsize, std::strlen(ptr)),
                block_buffer.data() + sanisizer::product_unsafe<std::size_t>(i, elsize)
            );
        }
        dhandle.write(block_buffer.data(), stype);
    }
}

// The idea is to only load each chunk in at a time, and convert it to an R string accordingly. 
void write_string_1d_dataset(H5::DataSet& dhandle, hsize_t len, Rcpp::StringVector svec, const std::vector<hsize_t>& dims, int mock_chunk_size) {
    if (len == 0) {
        return; // protect extract_chunk_dimensions() from having to consider zero-length extents.
    }

    H5::StrType stype(dhandle);
    auto chunkdims = extract_chunk_dimensions(dhandle.getCreatePlist(), dims, sanisizer::cast<hsize_t>(mock_chunk_size));
    const auto chunklen = chunkdims[0]; // this vector had better be length 1!
    H5::DataSpace file_space(1, &len);
    H5::DataSpace mem_space;

    if (stype.isVariableStr()) {
        auto block_ptrs = sanisizer::create<std::vector<const char*> >(chunklen);
        auto block_strs = sanisizer::create<std::vector<Rcpp::String> >(chunklen);
        hsize_t counter = 0;
        while (counter < len) {
            const hsize_t curlen = sanisizer::min(len - counter, chunklen);
            for (I<decltype(curlen)> i = 0; i < curlen; ++i) {
                // Storing a temporary to ensure that the C string pointers are valid.
                block_strs[i] = Rcpp::String(svec[i + counter]);
                block_ptrs[i] = block_strs[i].get_cstring();
            }
            mem_space.setExtentSimple(1, &curlen);
            mem_space.selectAll();
            file_space.selectHyperslab(H5S_SELECT_SET, &curlen, &counter);
            dhandle.write(block_ptrs.data(), stype, file_space, mem_space);
            counter += curlen;
        }

    } else {
        const auto elsize = stype.getSize();
        std::vector<char> block_buffer(sanisizer::product<typename std::vector<char>::size_type>(chunklen, elsize));
        hsize_t counter = 0;
        while (counter < len) {
            const hsize_t curlen = sanisizer::min(len - counter, chunklen);
            for (I<decltype(curlen)> i = 0; i < curlen; ++i) {
                Rcpp::String current(svec[i + counter]);
                const auto ptr = current.get_cstring();
                std::copy_n(
                    ptr,
                    sanisizer::min(elsize, std::strlen(ptr)),
                    block_buffer.data() + sanisizer::product_unsafe<std::size_t>(i, elsize)
                );
            }
            mem_space.setExtentSimple(1, &curlen);
            mem_space.selectAll();
            file_space.selectHyperslab(H5S_SELECT_SET, &curlen, &counter);
            dhandle.write(block_buffer.data(), stype, file_space, mem_space);
            std::fill(block_buffer.begin(), block_buffer.end(), 0);
            counter += curlen;
        }
    }
}

//[[Rcpp::export(rng=false)]]
SEXP h5_write_dataset(Rcpp::RObject dptr, Rcpp::RObject vec, int str_test_write_full, int str_mock_chunk_size) {
    auto& dhandle = extract_dataset(dptr);

    auto dspace = dhandle.getSpace();
    std::vector<hsize_t> dims;
    const auto ndims = dspace.getSimpleExtentNdims();
    if (ndims) {
        sanisizer::resize(dims, ndims);
        dspace.getSimpleExtentDims(dims.data());
    }

    const auto len = dimprod<R_xlen_t>(dims); // defaults to length 1 if scalar, i.e., ndims == 0.

    if (vec.sexp_type() == INTSXP) {
        Rcpp::IntegerVector ivec(vec);
        if (!sanisizer::is_equal(len, ivec.size())) {
            throw std::runtime_error("dataset and vector lengths are not consistent");
        }
        dhandle.write(static_cast<const int*>(ivec.begin()), H5::PredType::NATIVE_INT);

    } else if (vec.sexp_type() == LGLSXP) {
        Rcpp::LogicalVector lvec(vec);
        if (!sanisizer::is_equal(len, lvec.size())) {
            throw std::runtime_error("dataset and vector lengths are not consistent");
        }
        dhandle.write(static_cast<const int*>(lvec.begin()), H5::PredType::NATIVE_INT);

    } else if (vec.sexp_type() == REALSXP) {
        Rcpp::NumericVector dvec(vec);
        if (!sanisizer::is_equal(len, dvec.size())) {
            throw std::runtime_error("dataset and vector lengths are not consistent");
        }
        dhandle.write(static_cast<const double*>(dvec.begin()), H5::PredType::NATIVE_DOUBLE);

    } else if (vec.sexp_type() == STRSXP) {
        Rcpp::StringVector svec(vec);
        if (!sanisizer::is_equal(len, svec.size())) {
            throw std::runtime_error("dataset and vector lengths are not consistent");
        }
        for (hsize_t s = 0; s < len; ++s) {
            if (svec[s] == NA_STRING) {
                throw std::runtime_error("missing strings should be replaced with a placeholder");
            }
        }

        if (str_test_write_full) {
            write_string_dataset_test(dhandle, len, svec);
        } else if (ndims == 1) {
            write_string_1d_dataset(dhandle, len, svec, dims, str_mock_chunk_size);
        } else if (ndims == 0) {
            write_string_scalar_dataset(dhandle, svec);
        } else {
            // TODO: implement this with ritsuko's new IterateChunks class.
            throw std::runtime_error("only 1-dimensional or scalar string dataset are currently supported");
        }

    } else {
        throw std::runtime_error("unsupported SEXP type");
    }

    return R_NilValue;
}
