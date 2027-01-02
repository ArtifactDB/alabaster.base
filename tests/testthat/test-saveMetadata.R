# library(alabaster.base); library(testthat); source("test-saveMetadata.R")

library(S4Vectors)

test_that("saving non-trivial metadata", {
    df <- DataFrame(A=1, B=2)
    mcols(df) <- DataFrame(X="a", Y="b", Z="c")
    metadata(df) <- list(foo="bar")

    tmp <- tempfile()
    dir.create(tmp)
    saveMetadata(df, file.path(tmp, "meta"), file.path(tmp, "mcols"))
    expect_identical(sort(list.files(tmp)), c("mcols", "meta"))

    alt <- DataFrame(A = 1, B = 2)
    recovered <- readMetadata(alt, file.path(tmp, "meta"), file.path(tmp, "mcols"))
    expect_identical(recovered, df)

    # Disabled when paths are NULL.
    saveMetadata(df, NULL, NULL)
    expect_identical(readMetadata(alt, NULL, NULL), alt)
})

test_that("trivial metadata is not saved", {
    df <- DataFrame(A=1, B=2)

    tmp <- tempfile()
    dir.create(tmp)
    saveMetadata(df, file.path(tmp, "mcols"), file.path(tmp, "meta"))
    expect_identical(list.files(tmp), character())
    expect_identical(readMetadata(df, file.path(tmp, "mcols"), file.path(tmp, "meta")), df)

    # Empty mcols, not NULL.
    {
        copy <- df
        mcols(copy) <- make_zero_col_DFrame(2)
        tmp <- tempfile()
        dir.create(tmp)
        saveMetadata(df, file.path(tmp, "mcols"), file.path(tmp, "meta"))
        expect_identical(list.files(tmp), character())
    }
})
