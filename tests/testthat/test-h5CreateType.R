# library(testthat); library(alabaster.base); source("test-h5CreateType.R")

test_that("h5CreateStringType works", {
    stype <- h5CreateStringType(NULL)
    expect_identical(stype$type, "string")
    expect_identical(stype$length, 0L)
    expect_identical(stype$encoding, "UTF-8")

    ftype <- h5CreateStringType(10, "ASCII")
    expect_identical(ftype$type, "string")
    expect_identical(ftype$length, 10L)
    expect_identical(ftype$encoding, "ASCII")

    empty <- h5CreateStringType(0)
    expect_identical(empty$length, 1L)

    expect_error(h5CreateStringType(10, "something"), "UTF-8")
})

test_that("h5CreateStringTypeFromVector works", {
    type <- h5CreateStringTypeFromVector(LETTERS)
    expect_identical(type$length, 1L)
    expect_identical(type$encoding, "ASCII")

    type <- h5CreateStringTypeFromVector(c(LETTERS, "foobar"))
    expect_identical(type$length, 6L)
    expect_identical(type$encoding, "ASCII")

    type <- h5CreateStringTypeFromVector(c(LETTERS, "foobar"), variable=TRUE)
    expect_identical(type$length, 0L)
    expect_identical(type$encoding, "ASCII")

    vals <- c("😂😂😂😂", letters)
    Encoding(vals) <- "UTF-8" # testthat changes the default Encoding, for some reason. 
    type <- h5CreateStringTypeFromVector(vals)
    expect_identical(type$length, 16L)
    expect_identical(type$encoding, "UTF-8")

    type <- h5CreateStringTypeFromVector(character())
    expect_identical(type$length, 1L)
    expect_identical(type$encoding, "ASCII")
})

test_that("h5CreateIntegerType works", {
    itype <- h5CreateIntegerType(32, TRUE)
    expect_identical(itype$type, "integer")
    expect_identical(itype$bits, 32L)
    expect_true(itype$sign)

    itype <- h5CreateIntegerType(64, FALSE)
    expect_identical(itype$type, "integer")
    expect_identical(itype$bits, 64L)
    expect_false(itype$sign)

    expect_error(h5CreateIntegerType(10, FALSE), "32")
})

test_that("h5CreateFloatType works", {
    ftype <- h5CreateFloatType(32)
    expect_identical(ftype$type, "float")
    expect_identical(ftype$bits, 32L)

    expect_error(h5CreateFloatType(10), "32")
})
