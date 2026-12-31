# library(testthat); library(alabaster.base); source("test-utils.R")

test_that("preparing a number vector", {
    input <- runif(10000)
    out <- alabaster.base:::.prepare_vector_for_writing_number(input)
    expect_identical(out$x, input)
    expect_null(out$placeholder)

    # Contains NaN.
    copy <- input
    copy[2] <- NaN
    out <- alabaster.base:::.prepare_vector_for_writing_number(copy)
    expect_identical(out$x, copy)
    expect_null(out$placeholder)

    # Contains NA.
    copy <- input
    copy[20:30 * 2] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_number(copy)
    expected <- input
    expected[20:30 * 2] <- NaN
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, NaN)

    # Use a non-NaN placeholder (i.e., zero, as 'copy' must be positive).
    copy <- 2^input
    copy[100] <- NaN
    copy[500:510] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_number(copy)
    expected <- copy
    expected[500:510] <- 0 
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, 0)

    # Move onto the next placeholder if previous candidate already exists.
    copy <- input
    copy[1] <- 0
    copy[100] <- NaN
    copy[500] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_number(copy)
    expected <- copy 
    expected[500] <- Inf 
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, Inf)

    # Maybe all of them exist?
    copy <- input
    copy[1] <- 0
    copy[2] <- Inf
    copy[3] <- -Inf
    copy[4] <- -.Machine$double.max
    copy[5] <- .Machine$double.max
    copy[6] <- -.Machine$double.min
    copy[7] <- .Machine$double.min
    copy[8] <- NaN
    copy[9:12] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_number(copy)
    recover <- out$x
    recover[which(recover == out$placeholder)] <- NA
    expect_identical(recover, copy)

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_number(double())
    expect_identical(out$x, double())
    expect_null(out$placeholder)
})

test_that("preparing an integer vector", {
    input <- sample(10000, 1000)
    out <- alabaster.base:::.prepare_vector_for_writing_integer(input)
    expect_identical(out$x, input)
    expect_null(out$placeholder)

    # Throwing in some NAs.
    copy <- input
    copy[50:80] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_integer(copy)
    expect_identical(out$x, copy)
    expect_identical(out$placeholder, NA_integer_)

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_integer(integer())
    expect_identical(out$x, integer())
    expect_null(out$placeholder)
})

test_that("preparing a boolean vector", {
    input <- rbinom(5000, 1, 0) != 0
    out <- alabaster.base:::.prepare_vector_for_writing_boolean(input)
    expect_identical(out$x, as.integer(input))
    expect_null(out$placeholder)

    # Throwing in some NAs.
    copy <- input
    copy[5:12 * 10] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_boolean(copy)
    expected <- as.integer(input)
    expected[5:12 * 10] <- -1L
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, -1L)

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_boolean(logical())
    expect_identical(out$x, integer())
    expect_null(out$placeholder)
})

#####################################

test_that("preparing a string vector", {
    input <- paste0(
        sample(c("", LETTERS), 1000, replace=TRUE), 
        sample(c("", letters), 1000, replace=TRUE), 
        sample(c("", 0:9), 1000, replace=TRUE)
    )
    out <- alabaster.base:::.prepare_vector_for_writing_string(input)
    expect_identical(out$x, input)
    expect_null(out$placeholder)

    # Throwing in some NAs.
    copy <- input
    copy[1000:1011] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_string(copy)
    expected <- copy
    expected[1000:1011] <- "NA" # can't have two capital letters randomly sampled in 'input'.
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, "NA")

    # Checking that we divert correctly.
    copy <- input
    copy[998] <- NA
    copy[999] <- "NA"
    copy[1000] <- "_NA_"
    out <- alabaster.base:::.prepare_vector_for_writing_string(copy)
    expected <- copy
    expected[998] <- "__NA__"
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, "__NA__")

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_string(character())
    expect_identical(out$x, character())
    expect_null(out$placeholder)

    # Weird encoding (copied from ?Encoding) forced to UTF-8.
    x <- "fran\xE7ais"
    Encoding(x) <- "latin1"
    out <- alabaster.base:::.prepare_vector_for_writing_string(x)
    expected <- "français"
    Encoding(expected) <- "UTF-8"
    expect_identical(out$x, expected)
    expect_null(out$placeholder)
})

test_that("preparing a version vector", {
    vals <- c("1.2.0", "1.2", "0.1.0")
    input <- as.package_version(vals)
    out <- alabaster.base:::.prepare_vector_for_writing_version(input)
    expect_identical(out$x, vals)
    expect_null(out$placeholder)

    # Throwing in some NAs.
    copy <- input
    copy[1] <- NA_character_
    out <- alabaster.base:::.prepare_vector_for_writing_version(copy)
    expected <- vals
    expected[1] <- "NA"
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, "NA")

    # Empty. 
    out <- alabaster.base:::.prepare_vector_for_writing_version(as.package_version(character()))
    expect_identical(out$x, character())
    expect_null(out$placeholder)
})

test_that("preparing a date vector", {
    input <- Sys.Date() + round(runif(975, -10000, 10000))
    out <- alabaster.base:::.prepare_vector_for_writing_date(input)
    expect_true(all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", out$x)))
    expect_null(out$placeholder)

    # Throwing in some NAs.
    original <- out
    copy <- input
    copy[1] <- NA
    copy[900] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_date(copy)
    expected <- original$x
    expected[1] <- "NA"
    expected[900] <- "NA"
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, "NA")

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_date(as.Date(NULL))
    expect_identical(out$x, character())
    expect_null(out$placeholder)
})

test_that("preparing a date-time vector from POSIXt objects", {
    input <- Sys.time() + runif(333, -10000, 10000)
    out <- alabaster.base:::.prepare_vector_for_writing_datetime(input)
    expect_true(all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}.*[+-][0-9]{2}:[0-9]{2}", out$x)))
    expect_null(out$placeholder)
    original <- out

    # Throwing in some NAs.
    copy <- input
    copy[100] <- NA
    copy[200] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_datetime(copy)
    expected <- original$x
    expected[100] <- "NA"
    expected[200] <- "NA"
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, "NA")

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_datetime(as.POSIXct(NULL))
    expect_identical(out$x, character())
    expect_null(out$placeholder)

    # Also works with POSIXlt.
    copy <- as.POSIXlt(input)
    out <- alabaster.base:::.prepare_vector_for_writing_datetime(input)
    expect_identical(out, original)
})

test_that("preparing a date-time vector from Rfc3339 objects", {
    input <- as.Rfc3339(Sys.time() + runif(333, -10000, 10000))
    out <- alabaster.base:::.prepare_vector_for_writing_rfc3339(input)
    expect_true(all(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}.*[+-][0-9]{2}:[0-9]{2}", out$x)))
    expect_null(out$placeholder)
    original <- out

    # Throwing in some NAs.
    copy <- input
    copy[100] <- NA
    copy[200] <- NA
    out <- alabaster.base:::.prepare_vector_for_writing_rfc3339(copy)
    expected <- original$x
    expected[100] <- "NA"
    expected[200] <- "NA"
    expect_identical(out$x, expected)
    expect_identical(out$placeholder, "NA")

    # Empty.
    out <- alabaster.base:::.prepare_vector_for_writing_rfc3339(as.Rfc3339(NULL))
    expect_identical(out$x, character())
    expect_null(out$placeholder)
})

#####################################

test_that("cast vector to boolean (from integer)", {
    input <- sample((-1):1, 500, replace=TRUE)
    expect_type(input, "integer")
    out <- alabaster.base:::.cast_vector_to_boolean(input, NULL)
    expect_identical(out, input != 0L)

    # No placeholder but NA_integer_ is present and treated as truthy.
    copy <- input
    copy[1:10] <- NA_integer_
    out <- alabaster.base:::.cast_vector_to_boolean(copy, NULL)
    expect_identical(out, is.na(copy) | copy != 0L)

    # Non-NA placeholder.
    out <- alabaster.base:::.cast_vector_to_boolean(input, -1L)
    expected <- input != 0L
    expected[input == -1L] <- NA
    expect_identical(out, expected)

    # NA placeholder. 
    copy <- input
    copy[1:10] <- NA_integer_
    out <- alabaster.base:::.cast_vector_to_boolean(copy, NA_integer_)
    expect_identical(out, copy != 0L)

    # Non-NA placeholder but NA_integer_ is present and treated as truthy.
    copy <- input
    copy[1:10] <- NA_integer_
    out <- alabaster.base:::.cast_vector_to_boolean(copy, -1L)
    expected <- is.na(copy) | copy != 0L
    expected[which(copy == -1L)] <- NA
    expect_identical(out, expected)
})

test_that("cast vector to boolean (from double)", {
    input <- as.double(sample((-1):1, 500, replace=TRUE))
    out <- alabaster.base:::.cast_vector_to_boolean(input, NULL)
    expect_identical(out, input != 0)

    # Placeholder supplied. 
    out <- alabaster.base:::.cast_vector_to_boolean(input, -1)
    expected <- input != 0L
    expected[input == -1L] <- NA
    expect_identical(out, expected)
})

test_that("cast vector to boolean (misc)", {
    out <- alabaster.base:::.cast_vector_to_boolean(integer(), NULL)
    expect_identical(out, logical())

    out <- alabaster.base:::.cast_vector_to_boolean(double(), NULL)
    expect_identical(out, logical())

    expect_error(alabaster.base:::.cast_vector_to_boolean(character(), NULL), "unsupported type") 
})

#####################################

na_int_as_double <- alabaster.base:::report_na_integer_as_double()

test_that("cast vector to integer (from integer)", {
    input <- as.integer(sample(100000, 1000, replace=TRUE)) * sample(c(-1L, 1L), 1000, replace=TRUE)
    out <- alabaster.base:::.cast_vector_to_integer(input, NULL)
    expect_identical(out, input)

    # No placeholder, but NA_integer_ is present and needs to be converted to its actual value.
    copy <- input
    copy[10] <- copy[900] <- NA_integer_
    out <- alabaster.base:::.cast_vector_to_integer(copy, NULL)
    expected <- as.double(input)
    expected[10] <- expected[900] <- na_int_as_double
    expect_identical(out, expected)
    expect_type(out, "double")

    # Non-NA placeholder supplied. 
    copy <- input
    copy[5:100 * 10] <- 100L
    out <- alabaster.base:::.cast_vector_to_integer(copy, 100L)
    expected <- input
    expected[5:100 * 10] <- NA_integer_
    expect_identical(out, expected)

    # NA placeholder supplied. 
    copy <- input
    copy[5:100 * 10] <- NA_integer_
    out <- alabaster.base:::.cast_vector_to_integer(copy, NA_integer_)
    expect_identical(out, copy)

    # Non-NA placeholder supplied and there are existing NAs that need to be converted to their numeric values.
    copy <- input
    copy[95:99] <- NA_integer_ 
    copy[100:105] <- 100L
    out <- alabaster.base:::.cast_vector_to_integer(copy, 100L)
    expected <- input
    expected[95:99] <- na_int_as_double
    expected[100:105] <- NA_real_ 
    expect_identical(out, expected)
})

test_that("cast vector to integer (from double)", {
    input <- as.integer(sample(100000, 1000, replace=TRUE)) * sample(c(-1L, 1L), 1000, replace=TRUE)

    # No placeholder, and no large numbers.
    out <- alabaster.base:::.cast_vector_to_integer(as.double(input), NULL)
    expect_identical(out, input)

    # No placeholder, now with large numbers.
    copy <- as.double(input)
    copy[200] <- .Machine$integer.max + 1
    out <- alabaster.base:::.cast_vector_to_integer(copy, NULL)
    expect_identical(out, copy)

    # Any placeholder, no large numbers.
    copy <- as.double(input)
    copy[1:10 * 100] <- 50
    out <- alabaster.base:::.cast_vector_to_integer(copy, 50)
    expected <- input
    expected[1:10 * 100] <- NA_integer_
    expect_identical(out, expected)

    # Any placeholder, with large numbers.
    copy <- as.double(input)
    copy[1:10 * 100] <- 50
    copy[250] <- -.Machine$integer.max - 1
    out <- alabaster.base:::.cast_vector_to_integer(copy, 50)
    expected <- copy
    expected[1:10 * 100] <- NA_integer_
    expect_identical(out, expected)
})

test_that("cast vector to integer (misc)", {
    out <- alabaster.base:::.cast_vector_to_integer(integer(), NULL)
    expect_identical(out, integer())

    out <- alabaster.base:::.cast_vector_to_integer(double(), NULL)
    expect_identical(out, integer())

    expect_error(alabaster.base:::.cast_vector_to_integer(character(), NULL), "unsupported type") 
})

#####################################

test_that("cast vector to number (from integer)", {
    input <- as.integer(round(runif(1000, -1e6, 1e6)))
    out <- alabaster.base:::.cast_vector_to_number(input, NULL)
    expect_identical(out, as.double(input))

    # No placeholder, but NA_integer is present and needs to be treated as its actual value.
    copy <- input
    copy[10] <- copy[900] <- NA_integer_ 
    out <- alabaster.base:::.cast_vector_to_number(copy, NULL)
    expected <- as.double(input)
    expected[10] <- expected[900] <- na_int_as_double
    expect_identical(out, expected)

    # Non-NA placeholder supplied. 
    copy <- input
    copy[5:100 * 10] <- 100L
    out <- alabaster.base:::.cast_vector_to_number(copy, 100L)
    expected <- as.double(input)
    expected[5:100 * 10] <- NA_real_
    expect_identical(out, expected)

    # NA placeholder supplied. 
    copy <- input
    copy[5:100 * 10] <- NA_integer_
    out <- alabaster.base:::.cast_vector_to_number(copy, NA_integer_)
    expect_identical(out, as.double(copy))

    # Non-NA placeholder supplied and there are existing NAs that need to be converted to their actual values.
    copy <- input
    copy[99:105] <- NA_integer_
    copy[110:120] <- 100L
    out <- alabaster.base:::.cast_vector_to_number(copy, 100L)
    expected <- as.double(input)
    expected[99:105] <- na_int_as_double
    expected[110:120] <- NA_real_ 
    expect_identical(out, expected)
})

test_that("cast vector to number (from double)", {
    input <- runif(1238, -1e6, 1e6)

    # No placeholder.
    out <- alabaster.base:::.cast_vector_to_number(input, NULL)
    expect_identical(out, input)

    # Non-NA placeholder.
    copy <- input
    copy[1:10 * 100] <- 50
    out <- alabaster.base:::.cast_vector_to_number(copy, 50)
    expected <- input
    expected[1:10 * 100] <- NA_real_ 
    expect_identical(out, expected)

    # Non-NA placeholder with some NaNs thrown in.
    copy <- input
    copy[1:10 * 100] <- 50
    copy[1:10 * 80 + 50] <- NaN
    out <- alabaster.base:::.cast_vector_to_number(copy, 50)
    expected <- input
    expected[1:10 * 100] <- NA_real_ 
    expected[1:10 * 80 + 50] <- NaN
    expect_identical(out, expected)

    # NaN placeholder, coerced to NA.
    copy <- input
    copy[1:10 * 100] <- NaN
    out <- alabaster.base:::.cast_vector_to_number(copy, NaN)
    expected <- input 
    expected[1:10 * 100] <- NA_real_
    expect_identical(out, expected)
})

test_that("cast vector to number (misc)", {
    out <- alabaster.base:::.cast_vector_to_number(integer(), NULL)
    expect_identical(out, double())

    out <- alabaster.base:::.cast_vector_to_number(double(), NULL)
    expect_identical(out, double())

    expect_error(alabaster.base:::.cast_vector_to_number(character(), NULL), "unsupported type") 
})

#####################################

test_that("cast vector to string", {
    input <- paste0(
        sample(c("", LETTERS), 1000, replace=TRUE), 
        sample(c("", letters), 1000, replace=TRUE), 
        sample(c("", 0:9), 1000, replace=TRUE)
    )

    out <- alabaster.base:::.cast_vector_to_string(input, NULL, NULL)
    expect_identical(out, input)

    # Add a placeholder.
    copy <- input
    copy[521 + 1:20 * 3] <- "foobar"
    out <- alabaster.base:::.cast_vector_to_string(copy, "foobar", NULL)
    expected <- input
    expected[521 + 1:20 * 3] <- NA_character_
    expect_identical(out, expected)
})

test_that("cast vector to other string formats", {
    out <- alabaster.base:::.cast_vector_to_string("2022-02-02", NULL, "date")
    expect_identical(out, as.Date("2022-02-02"))

    out <- alabaster.base:::.cast_vector_to_string("2022-02-02", NULL, "none")
    expect_identical(out, "2022-02-02")

    out <- alabaster.base:::.cast_vector_to_string("2022-02-02T22:22:22+22:00", NULL, "date-time")
    expect_identical(out, as.Rfc3339("2022-02-02T22:22:22+22:00"))

    expect_error(alabaster.base:::.cast_vector_to_string("2022-02-02T22:22:22+22:00", NULL, "other"), "unknown format")
})

test_that("cast vector to string (misc)", {
    out <- alabaster.base:::.cast_vector_to_string(character(), NULL, NULL)
    expect_identical(out, character())
})

#####################################

test_that("small integer casts to double", {
    expect_identical(alabaster.base:::test_cast_to_double("0", big=FALSE, sign=TRUE), 0)
    expect_identical(alabaster.base:::test_cast_to_double("2147483647", big=FALSE, sign=TRUE), 2147483647)
    expect_identical(alabaster.base:::test_cast_to_double("-2147483648", big=FALSE, sign=TRUE), -2147483648)

    expect_identical(alabaster.base:::test_cast_to_double("0", big=FALSE, sign=FALSE), 0)
    expect_identical(alabaster.base:::test_cast_to_double("2147483648", big=FALSE, sign=FALSE), 2147483648)
    expect_identical(alabaster.base:::test_cast_to_double("4294967295", big=FALSE, sign=FALSE), 4294967295)
})

test_that("large integer casts to double", {
    library(testthat)
    expect_identical(alabaster.base:::test_cast_to_double("0", big=TRUE, sign=TRUE), 0)
    expect_identical(alabaster.base:::test_cast_to_double("9007199254740992", big=TRUE, sign=TRUE), 9007199254740992)
    expect_identical(alabaster.base:::test_cast_to_double("-9007199254740992", big=TRUE, sign=TRUE), -9007199254740992)

    expect_error(alabaster.base:::test_cast_to_double("9007199254740993", big=TRUE, sign=TRUE), "cannot be exactly represented")
    expect_error(alabaster.base:::test_cast_to_double("-9007199254740993", big=TRUE, sign=TRUE), "cannot be exactly represented")
    expect_identical(alabaster.base:::test_cast_to_double("9007199254740994", big=TRUE, sign=TRUE), 9007199254740994) # i.e., 2^53 + 2
    expect_identical(alabaster.base:::test_cast_to_double("-9007199254740994", big=TRUE, sign=TRUE), -9007199254740994)
    expect_error(alabaster.base:::test_cast_to_double("1152921504606847104", big=TRUE, sign=TRUE), "cannot be exactly represented") # i.e., 2^60 + 2^7 
    expect_identical(alabaster.base:::test_cast_to_double("1152921504606847232", big=TRUE, sign=TRUE), 1152921504606847232) #i.e., 2^60 + 2^8

    expect_identical(alabaster.base:::test_cast_to_double("0", big=TRUE, sign=FALSE), 0)
    expect_identical(alabaster.base:::test_cast_to_double("9007199254740992", big=TRUE, sign=FALSE), 9007199254740992)
    expect_error(alabaster.base:::test_cast_to_double("9007199254740993", big=TRUE, sign=FALSE), "cannot be exactly represented")
    expect_identical(alabaster.base:::test_cast_to_double("9007199254740994", big=TRUE, sign=FALSE), 9007199254740994)
    expect_error(alabaster.base:::test_cast_to_double("1152921504606847104", big=TRUE, sign=FALSE), "cannot be exactly represented") # i.e., 2^60 + 2^7 
    expect_identical(alabaster.base:::test_cast_to_double("1152921504606847232", big=TRUE, sign=FALSE), 1152921504606847232) #i.e., 2^60 + 2^8
})
