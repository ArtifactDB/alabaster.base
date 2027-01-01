# library(testthat); library(alabaster.base); source("test-vector.R")

test_that("character vectors work correctly", {
    tmp <- tempfile()
    saveObject(LETTERS, tmp)
    expect_identical(readAtomicVector(tmp), LETTERS)

    # Now with some names.
    copy <- LETTERS
    names(copy) <- paste0("foo", seq_along(copy))
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Throwing in some missing values.
    copy <- LETTERS
    copy[2] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Making it a little more complicated.
    copy <- LETTERS
    copy[2] <- NA
    copy[10] <- "NA"
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Works correctly with zero length.
    tmp <- tempfile()
    saveObject(character(), tmp)
    expect_identical(readAtomicVector(tmp), character())
})

test_that("integer vectors work correctly", {
    input <- sample(10000, 1000, replace=TRUE) 
    tmp <- tempfile()
    saveObject(input, tmp)
    expect_identical(readAtomicVector(tmp), input)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("THINGY-", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Injecting NAs.
    copy <- input
    copy[20] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Making it a little more complicated.
    copy <- input
    copy[14] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    local({
        fhandle <- h5OpenFile(file.path(tmp, "contents.h5"), read.only=FALSE)
        on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
        ghandle <- h5OpenGroup(fhandle, "atomic_vector")
        on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)
        dhandle <- h5OpenDataSet(ghandle, "values")
        on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
        alabaster.base:::h5_delete_dataset_attribute(dhandle, "missing-value-placeholder")
    })
    refined <- as.numeric(input)
    refined[14] <- -2^31
    expect_identical(readAtomicVector(tmp), refined)

    # Empty vector.
    tmp <- tempfile()
    saveObject(integer(), tmp)
    expect_identical(readAtomicVector(tmp), integer())
})

test_that("double vectors work correctly", {
    input <- runif(5000)
    tmp <- tempfile()
    saveObject(input, tmp)
    expect_identical(readAtomicVector(tmp), input)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("x", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Injecting NAs.
    copy <- input
    copy[20] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Making it a little more complicated.
    copy <- input
    copy[14] <- NA
    copy[101] <- NaN
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Empty vector.
    tmp <- tempfile()
    saveObject(double(), tmp)
    expect_identical(readAtomicVector(tmp), double())
})

test_that("logical vectors work correctly", {
    input <- rbinom(2000, 1, 0.5) > 0
    tmp <- tempfile()
    saveObject(input, tmp)
    expect_identical(readAtomicVector(tmp), input)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("foo", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Injecting NAs.
    copy <- input
    copy[1000] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Empty vector.
    tmp <- tempfile()
    saveObject(logical(), tmp)
    expect_identical(readAtomicVector(tmp), logical())
})

test_that("date vectors work correctly", {
    input <- Sys.Date() + round(runif(1000, -1000, 1000))
    expect_s3_class(input, "Date")
    tmp <- tempfile()
    saveObject(input, tmp)
    expect_identical(readAtomicVector(tmp), input)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("blah-", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Injecting NAs.
    copy <- input
    copy[1000] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), copy)

    # Empty vector.
    tmp <- tempfile()
    empty <- as.Date(character())
    saveObject(empty, tmp)
    expect_identical(readAtomicVector(tmp), empty)
})

test_that("POSIXct vectors work correctly", {
    check_datetime <- function(reloaded, original) {
        expect_s3_class(reloaded, "Rfc3339")
        expect_true(all(abs(as.POSIXct(reloaded) - original) < 1, na.rm=TRUE)) # sub-second resolution on the strings.
        expect_identical(names(reloaded), names(original))
        expect_identical(is.na(reloaded), is.na(original))
    }

    input <- Sys.time() + runif(1000, -100000, 1000000)
    tmp <- tempfile()
    saveObject(input, tmp)
    check_datetime(readAtomicVector(tmp), input)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("time_", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    check_datetime(readAtomicVector(tmp), copy)

    # Injecting NAs.
    copy <- input
    copy[999] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    check_datetime(readAtomicVector(tmp), copy)

    # Empty vector.
    tmp <- tempfile()
    empty <- input[0]
    saveObject(empty, tmp)
    check_datetime(readAtomicVector(tmp), empty)
})

test_that("POSIXlt vectors work correctly", {
    check_datetime <- function(reloaded, original) {
        expect_s3_class(reloaded, "Rfc3339")
        expect_true(all(abs(as.POSIXct(reloaded) - original) < 1, na.rm=TRUE)) # sub-second resolution on the strings.
        expect_identical(names(reloaded), names(original))
        expect_identical(is.na(reloaded), is.na(original))
    }

    input <- as.POSIXlt(Sys.time() + runif(1000, -100000, 1000000))
    tmp <- tempfile()
    saveObject(input, tmp)
    check_datetime(readAtomicVector(tmp), input)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("day_", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    check_datetime(readAtomicVector(tmp), copy)

    # Injecting NAs.
    copy <- input
    copy[999] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp)
    check_datetime(readAtomicVector(tmp), copy)

    # Empty vector.
    tmp <- tempfile()
    empty <- input[0]
    saveObject(empty, tmp)
    check_datetime(readAtomicVector(tmp), empty)
})

test_that("version vectors work correctly", {
    vals <- c("1.0", "1.0.0", "1.2.1")
    input <- as.package_version(vals)
    tmp <- tempfile()
    saveObject(input, tmp)
    expect_identical(readAtomicVector(tmp), vals)

    # Now with some names.  
    copy <- input
    names(copy) <- paste0("v", sample(length(copy)))
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), setNames(as.character(copy), names(copy)))

    # Injecting NAs.
    copy <- input
    copy[1] <- NA_character_
    tmp <- tempfile()
    saveObject(copy, tmp)
    expect_identical(readAtomicVector(tmp), as.character(copy))

    # Empty vector.
    tmp <- tempfile()
    empty <- input[0]
    saveObject(empty, tmp)
    expect_identical(readAtomicVector(tmp), vals[0])
})

test_that("vectors work in VLS mode", {
    input <- c("A", "BC", "DEFG", "HIJKL", "MNOP", "QRS", "TU", "V")
    tmp <- tempfile()
    saveObject(input, tmp, character.vls=TRUE)
    expect_identical(readAtomicVector(tmp), input)

    # Works with names.
    copy <- input
    names(copy) <- seq_along(copy)
    tmp <- tempfile()
    saveObject(copy, tmp, character.vls=TRUE)
    expect_identical(readAtomicVector(tmp), copy)

    # Works with NAs.
    copy <- input
    copy[2] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp, character.vls=TRUE)
    expect_identical(readAtomicVector(tmp), copy)

    # A bit more complicated, again.
    copy <- input
    copy[2] <- "NA"
    copy[6] <- NA
    tmp <- tempfile()
    saveObject(copy, tmp, character.vls=TRUE)
    expect_identical(readAtomicVector(tmp), copy)

    # Empty vector.
    tmp <- tempfile()
    saveObject(character(0), tmp, character.vls=TRUE)
    expect_identical(readAtomicVector(tmp), character(0))

    # Auto-detection works correctly.
    copy <- input
    copy[4] <- strrep("HIJKL", 100)
    tmp <- tempfile()
    saveObject(copy, tmp, character.vls=NULL)
    expect_identical(readAtomicVector(tmp), copy)
})
