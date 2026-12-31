#include "Rcpp.h"

#include "cast_to_double.h"

#include <cstdint>

//[[Rcpp::export(rng=false)]]
double report_na_integer_as_double() {
    return cast_to_double(NA_INTEGER);
}

template<typename Integer_>
Integer_ define_integer(const std::string& digits) {
    auto dIt = digits.begin();
    bool is_neg = false;
    if (*dIt == '-') {
        is_neg = true;
        ++dIt;
    }
    Integer_ output = 0;
    for (auto dEnd = digits.end(); dIt != dEnd; ++dIt) {
        output *= 10;
        output += (*dIt - '0');
    }
    if (is_neg) {
        output *= -1;
    }
    return output;
}

//[[Rcpp::export(rng=false)]]
double test_cast_to_double(std::string digits, bool big, bool sign) {
    if (sign) {
        if (big) {
            return cast_to_double(define_integer<std::int64_t>(digits));
        } else {
            return cast_to_double(define_integer<std::int32_t>(digits));
        }
    } else {
        if (big) {
            return cast_to_double(define_integer<std::uint64_t>(digits));
        } else {
            return cast_to_double(define_integer<std::uint32_t>(digits));
        }
    }
}
