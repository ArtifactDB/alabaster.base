#include "Rcpp.h"
#include "H5Cpp.h"

#include "utils.h"

//[[Rcpp::export(rng=false)]]
SEXP h5_delete_dataset_attribute(Rcpp::RObject dptr, std::string aname) {
    auto& dhandle = extract_dataset(dptr); 
    dhandle.removeAttr(aname);
    return R_NilValue;
}

//[[Rcpp::export(rng=false)]]
SEXP h5_delete_group_attribute(Rcpp::RObject gptr, std::string aname) {
    auto& ghandle = extract_group(gptr); 
    ghandle.removeAttr(aname);
    return R_NilValue;
}

