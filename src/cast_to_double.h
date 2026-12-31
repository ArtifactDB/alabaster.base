#ifndef CAST_TO_DOUBLE_H
#define CAST_TO_DOUBLE_H

#include <limits>
#include <vector>

#include "utils.h"

template<typename Integer_>
double cast_non_negative_integer_to_double(Integer_ x) {
    // Just a sanity check, R only supports platforms with IEEE floats anyway.
    constexpr auto frad = std::numeric_limits<double>::radix;
    constexpr auto fdig = std::numeric_limits<double>::digits;
    static_assert(frad == 2);
    static_assert(std::numeric_limits<double>::is_iec559);

    // See logic in sanisizer/float.hpp for an explanation check.
    // However, unlike to_float(), we allow cases where non-consecutive integers can be represented in a double.
    if constexpr(std::numeric_limits<Integer_>::digits > fdig) {
        constexpr Integer_ threshold = (static_cast<Integer_>(1) << fdig);
        if (x > threshold) {
            // Now checking if any digits of precision are discarded.
            I<decltype(fdig)> lsb = 0;
            {
                Integer_ copy = x;
                while ((copy & 1) == 0) {
                    ++lsb;
                    copy >>= 1;
                }
            }
            I<decltype(fdig)> msb = fdig - 1; // we already know x > 2^fdig, so the MSB must be at or past the 'fdig'-th bit.
            {
                Integer_ copy = x >> fdig;
                while (copy) {
                    ++msb;
                    copy >>= 1;
                }
            }
            if (sanisizer::is_greater_than_or_equal(msb - lsb, fdig)) { // i.e., checking distance (in bits) from MSB to LSB.
                throw std::range_error("integer cannot be exactly represented by a double-precision float");
            }

            // We won't bother to check the case where the integer itself is too large for the exponent,
            // as that would require something like a 1024-bit integer, and we don't support that in HDF5 anyway.
            static_assert(std::numeric_limits<Integer_>::digits < 1024);
        }
    }

    return x;
}

template<typename Integer_>
double cast_to_double(const Integer_ val) {
    if (val >= 0) {
        return cast_non_negative_integer_to_double(val);
    } else {
        return -cast_non_negative_integer_to_double(static_cast<std::make_unsigned_t<Integer_> >(-(val + 1)) + 1);
    }
}

template<typename Integer_>
void cast_to_double(const std::vector<Integer_>& input, double* output) {
    const auto n = input.size();
    for (I<decltype(n)> i = 0; i < n; ++i) {
        output[i] = cast_to_double(input[i]);
    }
}

#endif
