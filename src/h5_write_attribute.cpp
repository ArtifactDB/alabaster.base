#include "Rcpp.h"
#include "H5Cpp.h"

#include "utils.h"
#include "extract_dimensions.h"

#include <cstddef>
#include <algorithm>
#include <cstring>

//[[Rcpp::export(rng=false)]]
SEXP h5_write_attribute(Rcpp::RObject aptr, Rcpp::RObject vec) {
    auto& ahandle = extract_attribute(aptr);

    auto aspace = ahandle.getSpace();
    std::vector<hsize_t> dims;
    const auto ndims = aspace.getSimpleExtentNdims();
    if (ndims) {
        sanisizer::resize(dims, ndims);
        aspace.getSimpleExtentDims(dims.data());
    }

    const auto len = dimprod<hsize_t>(dims);

    if (vec.sexp_type() == INTSXP) {
        Rcpp::IntegerVector ivec(vec);
        if (!sanisizer::is_equal(len, ivec.size())) {
            throw std::runtime_error("attribute and vector lengths are not consistent");
        }
        ahandle.write(H5::PredType::NATIVE_INT, static_cast<const int*>(ivec.begin()));

    } else if (vec.sexp_type() == LGLSXP) {
        Rcpp::LogicalVector lvec(vec);
        if (!sanisizer::is_equal(len, lvec.size())) {
            throw std::runtime_error("attribute and vector lengths are not consistent");
        }
        ahandle.write(H5::PredType::NATIVE_INT, static_cast<const int*>(lvec.begin()));

    } else if (vec.sexp_type() == REALSXP) {
        Rcpp::NumericVector dvec(vec);
        if (!sanisizer::is_equal(len, dvec.size())) {
            throw std::runtime_error("attribute and vector lengths are not consistent");
        }
        ahandle.write(H5::PredType::NATIVE_DOUBLE, static_cast<const double*>(dvec.begin()));

    } else if (vec.sexp_type() == STRSXP) {
        auto stype = ahandle.getStrType();
        Rcpp::StringVector svec(vec);
        if (!sanisizer::is_equal(len, svec.size())) {
            throw std::runtime_error("attribute and vector lengths are not consistent");
        }
        for (hsize_t s = 0; s < len; ++s) {
            if (svec[s] == NA_STRING) {
                throw std::runtime_error("missing strings should be replaced with a placeholder");
            }
        }
            
        // HDF5 doesn't allow partial writes of attributes.
        // They're not chunked so you'd still have to read/write the entire block.
        if (stype.isVariableStr()) {
            std::vector<Rcpp::String> block_strs;
            sanisizer::reserve(block_strs, len); // ensure that push_backs() do not allocate that we can safely refer to back() to get a non-dangling pointer.
            std::vector<const char*> block_ptrs;
            block_ptrs.reserve(len);
            for (I<decltype(len)> s = 0; s < len; ++s) {
                block_strs.push_back(svec[s]);
                block_ptrs.push_back(block_strs.back().get_cstring());
            }
            ahandle.write(stype, block_ptrs.data());

        } else {
            const auto elsize = stype.getSize();
            std::vector<char> block_buffer(sanisizer::product<typename std::vector<char>::size_type>(elsize, len));
            for (hsize_t s = 0; s < len; ++s) {
                Rcpp::String curstr(svec[s]);
                const auto ptr = curstr.get_cstring();
                std::copy_n(
                    ptr,
                    sanisizer::min(elsize, std::strlen(ptr)),
                    block_buffer.data() + sanisizer::product_unsafe<std::size_t>(s, elsize)
                );
            }
            ahandle.write(stype, block_buffer.data());
        }

    } else if (vec.sexp_type() == VECSXP) {
        // A list of length 2 is interpreted as large integer data for values beyond the range of a double.
        // This should only be used to generate large integer HDF5 datasets for testing h5_read_attribute().
        Rcpp::List ll(vec);
        if (ll.size() != 2) {
            throw std::runtime_error("expected two integer vectors of the same length to test large integer writes");
        }
        Rcpp::IntegerVector first(ll[0]);
        if (!sanisizer::is_equal(len, first.size())) {
            throw std::runtime_error("attribute and vector lengths are not consistent");
        }
        Rcpp::IntegerVector second(ll[1]);
        if (!sanisizer::is_equal(len, second.size())) {
            throw std::runtime_error("attribute and vector lengths are not consistent");
        }
        auto res = sanisizer::create<std::vector<std::int64_t> >(len);
        for (hsize_t s = 0; s < len; ++s) {
            res[s] = first[s]; 
            res[s] <<= 32;
            res[s] += second[s];
        }
        ahandle.write(H5::PredType::NATIVE_INT64, res.data());

    } else {
        throw std::runtime_error("unsupported vector type");
    }

    return R_NilValue;
}
