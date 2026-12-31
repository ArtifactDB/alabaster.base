#include "Rcpp.h"

#include "cast_to_double.h"

//[[Rcpp::export(rng=false)]]
double report_na_integer_as_double() {
    return cast_to_double(NA_INTEGER);
}
