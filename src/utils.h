#ifndef UTILS_H
#define UTILS_H

#include "Rcpp.h"
#include "H5Cpp.h"

#include "sanisizer/sanisizer.hpp"

#include <type_traits>

inline H5::Group& extract_group(Rcpp::RObject ptr) {
    Rcpp::XPtr<H5::Group> gptr(ptr);
    return *gptr;
}

inline H5::DataSet& extract_dataset(Rcpp::RObject ptr) {
    Rcpp::XPtr<H5::DataSet> dptr(ptr);
    return *dptr;
}

inline H5::Attribute& extract_attribute(Rcpp::RObject ptr) {
    Rcpp::XPtr<H5::Attribute> aptr(ptr);
    return *aptr;
}

template<typename Input_>
using I = std::remove_cv_t<std::remove_reference_t<Input_> >;

template<typename Integer_>
inline Integer_ dimprod(const std::vector<hsize_t>& dims) {
    Integer_ len = 1; // defaults to length 1 if scalar, i.e., ndims == 0.
    for (const auto dd : dims) {
        len = sanisizer::product<Integer_>(len, dd);
    }
    return len;
}

inline std::vector<hsize_t> extract_chunk_dims(const H5::DSetCreatPropList& dcpl, const std::vector<hsize_t>& dims, const hsize_t mock_chunk_size) {
    const auto ndims = dims.size();
    assert(ndims > 0);
    auto chunkdims = sanisizer::create<std::vector<hsize_t> >(ndims, 1);
    if (dcpl.getLayout() == H5D_CHUNKED) {
        dcpl.getChunk(ndims, chunkdims.data());
    } else {
        hsize_t remaining = mock_chunk_size;
        auto d = ndims - 1;
        while (true) {
            if (remaining <= dims[d]) {
                chunkdims[d] = remaining;
                break;
            }
            chunkdims[d] = dims[d];
            assert(dims[d] > 0);
            remaining /= dims[d];
            if (d == 0) {
                break;
            }
            --d;
        }
    }
    return chunkdims;
}

#endif
