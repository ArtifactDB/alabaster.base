#ifndef EXTRACT_DIMENSIONS_H
#define EXTRACT_DIMENSIONS_H

#include "Rcpp.h"
#include "H5Cpp.h"

#include "sanisizer/sanisizer.hpp"

#include "utils.h"

#include <vector>

inline std::vector<hsize_t> extract_dimensions(Rcpp::RObject dim) {
    std::vector<hsize_t> output;

    if (dim.sexp_type() == INTSXP) {
        Rcpp::IntegerVector idim(dim);
        output.reserve(idim.size());
        for (const auto id : idim) {
            if (id < 0) {
                throw std::runtime_error("expected non-negative integers for the dimensions");
            }
            output.push_back(sanisizer::cast<hsize_t>(id));
        }

    } else if (dim.sexp_type() == REALSXP) {
        Rcpp::NumericVector ddim(dim);
        output.reserve(ddim.size());
        for (const auto dd : ddim) {
            if (dd < 0) {
                throw std::runtime_error("expected non-negative integers for the dimensions");
            }
            output.push_back(sanisizer::from_float<hsize_t>(dd));
        }

    } else {
        throw std::runtime_error("expected a numeric vector for the dimensions");
    }

    return output;
}

template<typename Integer_>
inline Integer_ dimprod(const std::vector<hsize_t>& dims) {
    Integer_ len = 1; // defaults to length 1 if scalar, i.e., ndims == 0.
    for (const auto dd : dims) {
        len = sanisizer::product<Integer_>(len, dd);
    }
    return len;
}

inline std::vector<hsize_t> extract_chunk_dimensions(const H5::DSetCreatPropList& dcpl, const std::vector<hsize_t>& dims, const hsize_t mock_chunk_size) {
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

inline Rcpp::RObject report_dimensions(const std::vector<hsize_t>& dim) {
    bool is_okay = true;
    for (const auto dd : dim) {
        try {
            sanisizer::can_cast<int>(dd);
        } catch (std::overflow_error&) {
            is_okay = false;
            break;
        }
    }

    const auto ndim = dim.size();
    if (is_okay) {
        auto output = sanisizer::create<Rcpp::IntegerVector>(ndim);
        for (I<decltype(ndim)> d = 0; d < ndim; ++d) {
            output[d] = dim[d];
        }
        return output;

    } else {
        auto output = sanisizer::create<Rcpp::NumericVector>(ndim);
        for (I<decltype(ndim)> d = 0; d < ndim; ++d) {
            output[d] = sanisizer::to_float<double>(dim[d]);
        }
        return output;
    }
}

#endif
