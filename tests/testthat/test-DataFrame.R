# library(testthat); library(alabaster.base); source("test-DataFrame.R")

library(S4Vectors)

test_that("DFs with basic column types", {
    ncols <- 123
    df <- DataFrame(
        stuff = sample(LETTERS[1:3], ncols, replace=TRUE),
        blah = factor(sample(LETTERS[1:10], ncols, replace=TRUE), LETTERS[10:1]),
        rabbit = factor(sample(letters[1:3], ncols, replace=TRUE), letters[1:3], ordered=TRUE),
        foo = seq_len(ncols),
        whee = as.numeric(10 + seq_len(ncols)),
        birthday = rep(Sys.Date(), ncols) - sample(100, ncols, replace=TRUE)
    )

    tmp <- tempfile()
    saveObject(df, tmp)
    round <- readDataFrame(tmp)
    expect_identical(round, df)
})

test_that("weird objects as DF columns", {
    df <- DataFrame(A=sample(3, 100, replace=TRUE), B=sample(letters[1:3], 100, replace=TRUE))
    Y <- DataFrameFactor(x=df)

    input <- DataFrame(A=1:3, X=0, B=letters[1:3], Y=0)
    input$X <- df[1:3,] # nested DF.
    input$Y <- Y[1:3] # nested DFFactor.
    input$Z <- DataFrame(whee=4:6) # another nested DF.
    input$AA <- list("AA", "BB", "CC") # nested list

    tmp <- tempfile()
    saveObject(input, tmp)
    round <- readDataFrame(tmp)
    expect_identical(round, input)
})

test_that("DFs with row names", {
    df <- DataFrame(payload = 1:26)
    rownames(df) <- LETTERS

    tmp <- tempfile()
    saveObject(df, tmp)
    round <- readDataFrame(tmp)
    expect_identical(df, round)
})

test_that("empty DFs", {
    df <- DataFrame(matrix(100, 100, 0))
    tmpa <- tempfile()
    saveObject(df, tmpa)
    round <- readDataFrame(tmpa)
    expect_identical(df, round)

    # Plus some row names.
    df2 <- df
    rownames(df2) <- sprintf("WHEE_%s", seq_len(nrow(df2)))
    tmpb <- tempfile()
    saveObject(df2, tmpb)
    round <- readDataFrame(tmpb)
    expect_identical(df2, round)
})

test_that("handling of NAs in basic column types", {
    df <- DataFrame(
        a=c("A", "B", NA), 
        b=c("A", NA, "NA"), 
        c=factor(c("A", NA, "B")), 
        d=factor(c(NA, "B", "NA")), 
        e=c(1L,2L,NA),
        f=c(1.5,NA,2.5),
        g=c(NaN,NA,0),
        h=c(NA,TRUE,FALSE),
        i=as.Date(c("2022-02-02", "2024-01-10", NA))
    )

    tmp <- tempfile()
    saveObject(df, tmp)
    round <- readDataFrame(tmp)
    expect_identical(df, round)
})

test_that("DFs recover NA_integer_ as its actual value", {
    df <- DataFrame(foobar=c(1L,2L,NA))
    tmp2 <- tempfile()
    saveObject(df, tmp2)

    fpath <- file.path(tmp2, "basic_columns.h5")
    local({
        fhandle <- h5OpenFile(fpath, read.only=FALSE)
        on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
        ghandle <- h5OpenGroup(fhandle, "data_frame")
        on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)
        dhandle <- h5OpenGroup(ghandle, "data")
        on.exit(h5CloseGroup(dhandle), add=TRUE, after=FALSE)
        d0handle <- h5OpenDataSet(dhandle, "0")
        on.exit(h5CloseDataSet(d0handle), add=TRUE, after=FALSE)
        alabaster.base:::h5_delete_dataset_attribute(d0handle, "missing-value-placeholder")
    })

    round2 <- readDataFrame(tmp2)
    expect_identical(round2$foobar, c(1, 2, -2^31))
})

test_that("DF with its own mcols/metadata", {
    df <- DataFrame(A=sample(3, 100, replace=TRUE), B=sample(letters[1:3], 100, replace=TRUE))
    mcols(df)$stuff <- runif(ncol(df))
    mcols(df)$foo <- sample(LETTERS, ncol(df), replace=TRUE)
    metadata(df) <- list(WHEE="foo")

    tmp <- tempfile()
    saveObject(df, tmp)
    round <- readDataFrame(tmp)
    expect_identical(df, round)
})

test_that("DFs preserve odd colnames", {
    ncols <- 123
    df <- DataFrame(
        `foo bar` = seq_len(ncols),
        `rabbit+2+3/5` = as.numeric(10 + seq_len(ncols)),
        check.names=FALSE
    )

    tmp <- tempfile()
    saveObject(df, tmp)
    round <- readDataFrame(tmp)
    expect_identical(df, round)
})

test_that("DFs fails with duplicate or empty colnames", {
    ncols <- 123
    df <- DataFrame(
        foo = seq_len(ncols),
        rabbit = as.numeric(10 + seq_len(ncols)),
        rabbit = factor(sample(LETTERS, ncols, replace=TRUE)),
        check.names=FALSE
    )

    tmp <- tempfile()
    expect_error(saveObject(df, tmp), "duplicate")

    # Trying empty column names.
    df2 <- df
    colnames(df2)[2] <- ""
    tmp <- tempfile()
    expect_error(saveObject(df2, tmp), "empty")
})

test_that("DFs handle date-times correctly", {
    df <- DataFrame(
        foo = as.POSIXct(c(123123, 124235235, 96546546)),
        bar = as.POSIXlt(c(123123, 124235235, 96546546)),
        whee = as.Rfc3339(Sys.time() + c(-1e6, 0, 1e6))
    )

    tmp <- tempfile()
    saveObject(df, tmp)
    round <- readObject(tmp)
    expect_s3_class(round$foo, "Rfc3339")
    expect_s3_class(round$bar, "Rfc3339")
    expect_s3_class(round$whee, "Rfc3339")
    expect_identical(df$foo, as.POSIXct(round$foo))
    expect_equal(df$bar, as.POSIXlt(round$bar))
    expect_identical(df$whee, round$whee)

    # Handles some NAs.
    copy <- df
    copy[2,] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    round2 <- readObject(tmp)
    expected <- round
    expected[2,] <- NA
    expect_identical(round2, expected)
})

test_that("DFs contain package_version columns", {
    df <- DataFrame(
        stuff = as.package_version(c("1.2", "2.3")),
        whee = as.package_version(c("2.3.4", "4.5.6"))
    )

    tmp <- tempfile()
    saveObject(df, tmp)
    roundtrip <- readObject(tmp)
    expect_identical(roundtrip$stuff, as.character(df$stuff))
    expect_identical(roundtrip$whee, as.character(df$whee))
})

test_that("DataFrame character columns work in VLS mode", {
    # Confirm that, actually, VLS is saved.
    has_vls <- function(file, column) {
        fhandle <- h5OpenFile(file)
        on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
        dfhandle <- h5OpenGroup(fhandle, "data_frame")
        on.exit(h5CloseGroup(dfhandle), add=TRUE, after=FALSE)
        dhandle <- h5OpenGroup(dfhandle, "data")
        on.exit(h5CloseGroup(dhandle), add=TRUE, after=FALSE)

        if (!identical(h5ChildExists(dhandle, column, report.type = TRUE), "group")) {
            return(FALSE)
        }
        precolhandle <- h5OpenGroup(dhandle, column)
        on.exit(h5CloseGroup(precolhandle), add=TRUE, after=FALSE)
        ahandle <- h5OpenAttribute(precolhandle, "type")
        on.exit(h5CloseAttribute(ahandle), add=TRUE, after=FALSE)
        h5ReadAttribute(ahandle)$value == "vls"
    }

    df <- DataFrame(x = runif(8), y = c("A", "BC", "DEFG", "HIJKL", "MNOP", "QRS", "TU", "V"), z = seq_len(8))
    {
        tmp <- tempfile()
        saveObject(df, tmp, DataFrame.character.vls=TRUE)
        reloaded <- readObject(tmp)
        expect_identical(df, reloaded)
        expect_true(has_vls(file.path(tmp, 'basic_columns.h5'), '1'))
    }

    # Handles missing values.
    {
        copy <- df
        copy$y[2] <- NA
        tmp <- tempfile()
        saveObject(copy, tmp, DataFrame.character.vls=TRUE)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
        expect_true(has_vls(file.path(tmp, 'basic_columns.h5'), '1'))
    }

    # Automatically switches to VLS if the variance is too high.
    {
        copy <- df
        copy$aa <- copy$y
        copy$aa[4] <- strrep("HIJKL", 100)
        tmp <- tempfile()
        saveObject(copy, tmp, DataFrame.character.vls=NULL)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
        expect_false(has_vls(file.path(tmp, 'basic_columns.h5'), '1'))
        expect_true(has_vls(file.path(tmp, 'basic_columns.h5'), '3'))
    }
})

test_that("saving of arrays within DFs works correctly", {
    skip("SKIP FOR NOW")
    skip_if_not_installed("alabaster.matrix")

    input <- DataFrame(A=1:3, X=0, Y=0)
    input$X <- array(runif(3)) # 1D array
    input$Y <- cbind(runif(3)) # matrix with 1 column 
    input$Z <- cbind(V=runif(3), Z=rnorm(3)) # matrix with 2 columns.

    tmp <- tempfile()
    saveObject(input, tmp)
    roundtrip <- readObject(tmp)
    expect_s4_class(roundtrip$X, "ReloadedArray")
    roundtrip$X <- as.array(roundtrip$X)
    expect_s4_class(roundtrip$Y, "ReloadedArray")
    roundtrip$Y <- as.array(roundtrip$Y)
    expect_s4_class(roundtrip$Z, "ReloadedArray")
    roundtrip$Z <- as.array(roundtrip$Z)
    expect_identical(roundtrip, input)
})

test_that("staging of arrays continues to work with character matrices", {
    skip("SKIP FOR NOW")
    skip_if_not_installed("alabaster.matrix")

    input <- DataFrame(A=1:3, X=0, Y=0)
    input$X <- array(letters[1:3]) # 1D array
    input$Y <- cbind(LETTERS[1:3]) # matrix with 1 column 
    input$Z <- cbind(V=letters[4:6], Z=LETTERS[4:6]) # matrix with 2 columns.

    tmp <- tempfile()
    saveObject(input, tmp)
    roundtrip <- readObject(tmp)
    expect_s4_class(roundtrip$X, "ReloadedArray")
    roundtrip$X <- as.array(roundtrip$X)
    expect_s4_class(roundtrip$Y, "ReloadedArray")
    roundtrip$Y <- as.array(roundtrip$Y)
    expect_s4_class(roundtrip$Z, "ReloadedArray")
    roundtrip$Z <- as.array(roundtrip$Z)
    expect_identical(roundtrip, input)
})

test_that("saving works for base data.frames", {
    nrows <- 123
    df <- data.frame(
        stuff = rep(LETTERS[1:3], length.out=nrows),
        foo = seq_len(nrows),
        whee = as.numeric(10 + seq_len(nrows))
    )
    df$blah <- factor(df$stuff, LETTERS[10:1])
    df$rabbit <- factor(df$stuff, LETTERS[1:3], ordered=TRUE)

    # Correctly ignores the placeholder row names.
    tmp <- tempfile()
    saveObject(df, tmp)
    roundtrip <- readObject(tmp)
    expect_null(rownames(roundtrip))
    expect_identical(as.data.frame(roundtrip), df)

    # Respects actual row names.
    rownames(df) <- sprintf("GENE_%i", seq_len(nrows))
    tmp <- tempfile()
    saveObject(df, tmp)
    roundtrip <- readObject(tmp)
    expect_identical(as.data.frame(roundtrip), df)
})
