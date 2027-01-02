# library(testthat); library(alabaster.base); source("test-factor.R")

test_that("factors work correctly without names", {
    {
        input <- factor(LETTERS)
        tmp <- tempfile()
        saveObject(input, tmp)
        expect_identical(readBaseFactor(tmp), input)
    }

    # Not all levels are represented.
    {
        vals <- factor(LETTERS[5:20], LETTERS)
        tmp <- tempfile()
        saveObject(vals, tmp)
        expect_identical(readBaseFactor(tmp), vals)
    }

    # Missing values.
    {
        vals <- factor(LETTERS, LETTERS[2:24])
        tmp <- tempfile()
        saveObject(vals, tmp)
        expect_identical(readBaseFactor(tmp), vals)
    }

    # Ordered factor.
    {
        vals <- factor(LETTERS, rev(LETTERS), ordered=TRUE)
        tmp <- tempfile()
        saveObject(vals, tmp)
        expect_identical(readBaseFactor(tmp), vals)
    }

    # Empty.
    {
        tmp <- tempfile()
        saveObject(factor(), tmp)
        expect_identical(readBaseFactor(tmp), factor())
    }
})

test_that("factors work correctly with names", {
    tmp <- tempfile()
    dir.create(tmp, recursive=TRUE)
    vals <- setNames(factor(LETTERS, rev(LETTERS)), letters)

    saveObject(vals, file.path(tmp, "whee"))
    expect_identical(readBaseFactor(file.path(tmp, "whee")), vals)
})
