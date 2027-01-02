# library(testthat); library(alabaster.base); source("test-DataFrameFactor.R")

library(S4Vectors)

test_that("saving and reading of data frame factors work correctly", {
    df <- DataFrame(A=sample(3, 100, replace=TRUE), B=sample(letters[1:3], 100, replace=TRUE))
    X <- DataFrameFactor(x=df)

    tmp <- tempfile()
    saveObject(X, tmp)
    Y <- readObject(tmp)
    expect_identical(X, Y)

    # Works with factor names.
    {
        copy.df <- df
        rownames(copy.df) <- 1:100
        copy.X <- DataFrameFactor(x=copy.df)
        tmp <- tempfile()
        saveObject(copy.X, tmp)
        Y <- readObject(tmp)
        expect_identical(copy.X, Y)
    }

    # Works with internal rownames.
    {
        copy.X <- X
        rownames(copy.X@levels) <- paste0("INTERNAL_", seq_len(nrow(copy.X@levels)))
        tmp <- tempfile()
        saveObject(copy.X, tmp)
        Y <- readObject(tmp)
        expect_identical(copy.X, Y)
    }

    # Empty object.
    {
        copy.X <- X[0]
        tmp <- tempfile()
        saveObject(copy.X, tmp)
        Y <- readObject(tmp)
        expect_identical(copy.X, Y)
    }
})

test_that("validation of data frame factors catches non-unique levels", {
    tmp <- tempfile()

    df <- DataFrame(A=sample(3, 100, replace=TRUE), B=sample(letters[1:3], 100, replace=TRUE))
    X <- DataFrameFactor(x=df)
    saveObject(X, tmp)

    leveldir <- file.path(tmp, "levels")
    unlink(leveldir, recursive=TRUE)
    saveObject(rbind(levels(X), levels(X)), leveldir)
    expect_error(validateObject(tmp), "duplicated rows")
})
