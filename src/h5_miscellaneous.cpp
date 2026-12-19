#include "Rcpp.h"
#include "H5Cpp.h"

#include "traverse_array_by_chunk.h"
#include "extract_dimensions.h"
#include "utils.h"

//[[Rcpp::export(rng=false)]]
SEXP test_mock_chunk_dims(Rcpp::RObject raw_dims, int mock_chunk_size) {
    const auto dims = extract_dimensions(raw_dims);
    H5::DSetCreatPropList dcpl;
    auto chunk_dims = extract_chunk_dims(dcpl, dims, mock_chunk_size);
    return report_dimensions(chunk_dims);
}

//[[Rcpp::export(rng=false)]]
SEXP test_report_dims(Rcpp::RObject raw_dims) {
    const auto dims = extract_dimensions(raw_dims);
    return report_dimensions(dims);
}
