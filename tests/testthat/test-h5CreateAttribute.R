# library(testthat); library(alabaster.base); source("test-h5CreateAttribute.R")

test_that("attributes work for groups, small integer types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")

    all.dims <- list(integer(0), 100L, c(2L, 3L, 4L))
    all.payloads <- list(99L, 100:1, 1:24)
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (type in list(
            h5CreateIntegerType(8, FALSE),
            h5CreateIntegerType(8, TRUE),
            h5CreateIntegerType(16, FALSE),
            h5CreateIntegerType(16, TRUE),
            h5CreateIntegerType(32, TRUE)
        )) {
            aname <- paste0("bar_", if (type$sign) "U" else "I", type$bits, "_", d)
            ahandle <- h5CreateAttribute(ghandle, aname, type = type, dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, payload)
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(ghandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for groups, large integer types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")

    all.dims <- list(integer(0), 50L, c(6L, 4L))
    all.payloads <- list(99L, 1:50 * 10L, 48:25 * 2L)
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (type in list(
            h5CreateIntegerType(32, FALSE),
            h5CreateIntegerType(64, TRUE),
            h5CreateIntegerType(64, FALSE)
        )) {
            aname <- paste0("bar_", if (type$sign) "U" else "I", type$bits, "_", d)
            ahandle <- h5CreateAttribute(ghandle, aname, type = type, dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, as.double(payload))
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(ghandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for groups, float types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")

    all.dims <- list(integer(0), 10L, c(3L, 2L, 4L))
    all.payloads <- list(1/128, 1/2^(1:10), -2^(-12:11))
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (bits in c(32, 64)) {
            aname <- paste0("foo_F", bits, "_", d)
            ahandle <- h5CreateAttribute(ghandle, aname, type = h5CreateFloatType(bits), dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, payload)
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(ghandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for groups, string types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")

    all.dims <- list(integer(0), 10L, c(2L, 3L))
    all.payloads <- list("FOOBAR", paste0("FOO_", 1:10), paste0("BAR_", 1:6 * 1000))
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (strlen in list(NULL, 10)) {
            aname <- paste0("stuff_", if (is.null(strlen)) "vlen" else paste0("s", strlen), "_", d)
            ahandle <- h5CreateAttribute(ghandle, aname, type = h5CreateStringType(strlen), dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, payload)
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(ghandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for dataset, small integer types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    dhandle <- h5CreateDataSet(fhandle, "blah", type = h5CreateIntegerType(), dims = NULL)

    all.dims <- list(integer(0), 100L, c(2L, 3L, 4L))
    all.payloads <- list(99L, 100:1, 1:24)
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (type in list(
            h5CreateIntegerType(8, FALSE),
            h5CreateIntegerType(8, TRUE),
            h5CreateIntegerType(16, FALSE),
            h5CreateIntegerType(16, TRUE),
            h5CreateIntegerType(32, TRUE)
        )) {
            aname <- paste0("bar_", if (type$sign) "U" else "I", type$bits, "_", d)
            ahandle <- h5CreateAttribute(dhandle, aname, type = type, dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, payload)
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(dhandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseDataSet(dhandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for dataset, large integer types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    dhandle <- h5CreateDataSet(fhandle, "blah", type = h5CreateFloatType(), dims = c(10, 20))

    all.dims <- list(integer(0), 50L, c(6L, 4L))
    all.payloads <- list(99L, 1:50 * 10L, 48:25 * 2L)
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (type in list(
            h5CreateIntegerType(32, FALSE),
            h5CreateIntegerType(64, TRUE),
            h5CreateIntegerType(64, FALSE)
        )) {
            aname <- paste0("bar_", if (type$sign) "U" else "I", type$bits, "_", d)
            ahandle <- h5CreateAttribute(dhandle, aname, type = type, dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, as.double(payload))
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(dhandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseDataSet(dhandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for dataset, float types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    dhandle <- h5CreateDataSet(fhandle, "blah", type = h5CreateStringType(), dims = 25)

    all.dims <- list(integer(0), 10L, c(3L, 2L, 4L))
    all.payloads <- list(1/128, 1/2^(1:10), -2^(-12:11))
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (bits in c(32, 64)) {
            aname <- paste0("foo_F", bits, "_", d)
            ahandle <- h5CreateAttribute(dhandle, aname, type = h5CreateFloatType(bits), dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, payload)
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(dhandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseDataSet(dhandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work for dataset, string types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    dhandle <- h5CreateDataSet(fhandle, "blah", type = h5CreateIntegerType(), dims = c(1,2,3))

    all.dims <- list(integer(0), 10L, c(2L, 3L))
    all.payloads <- list("FOOBAR", paste0("FOO_", 1:10), paste0("BAR_", 1:6 * 1000))
    for (d in seq_along(all.dims)) {
        dims <- all.dims[[d]]
        payload <- all.payloads[[d]]

        for (strlen in list(NULL, 10)) {
            aname <- paste0("stuff_", if (is.null(strlen)) "vlen" else paste0("s", strlen), "_", d)
            ahandle <- h5CreateAttribute(dhandle, aname, type = h5CreateStringType(strlen), dims = dims)
            h5WriteAttribute(ahandle, payload)

            reloaded <- h5ReadAttribute(ahandle)
            expect_identical(reloaded$value, payload)
            expect_identical(reloaded$dims, dims)
            h5CloseAttribute(ahandle)

            # Same result if we re-h5Open it.
            ahandle2 <- h5OpenAttribute(dhandle, aname)
            reloaded2 <- h5ReadAttribute(ahandle2)
            expect_identical(reloaded, reloaded2)
            h5CloseAttribute(ahandle2)
        }
    }

    h5CloseDataSet(dhandle)
    h5CloseGroup(fhandle)
})

test_that("h5WriteAttribute throws the right errors", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    dhandle <- h5CreateDataSet(fhandle, "blah", type = h5CreateIntegerType(), dims = c(1,2,3))

    ahandle <- h5CreateAttribute(dhandle, "foo", type = h5CreateIntegerType(), dims = 10)
    expect_error(h5WriteAttribute(ahandle, 1:5), "not consistent")
    h5CloseAttribute(ahandle)

    ahandle <- h5CreateAttribute(dhandle, "bar", type = h5CreateFloatType(), dims = c(5, 2))
    expect_error(h5WriteAttribute(ahandle, runif(6)), "not consistent")
    h5CloseAttribute(ahandle)

    ahandle <- h5CreateAttribute(dhandle, "stuff", type = h5CreateIntegerType(8, FALSE), dims = c(3, 2, 1))
    expect_error(h5WriteAttribute(ahandle, c(TRUE, FALSE)), "not consistent")
    h5CloseAttribute(ahandle)

    ahandle <- h5CreateAttribute(dhandle, "whee", type = h5CreateStringType(10), dims = c(3, 9))
    expect_error(h5WriteAttribute(ahandle, "FOOBAR"), "not consistent")
    expect_error(h5WriteAttribute(ahandle, c(LETTERS, NA)), "missing strings")
    h5CloseAttribute(ahandle)

    h5CloseDataSet(dhandle)
    h5CloseGroup(fhandle)
})

test_that("attributes work with zero extents", {
    # Providing this test for completeness and consistency with the dataset tests.
    # This is not as critical here as it is for the dataset tests, as we don't have compression or chunking.
    skip("H5Aread currently freaks out with NULL pointers")

    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)

    dname <- "iBAR"
    dhandle <- h5CreateAttribute(fhandle, dname, type = h5CreateIntegerType(), dims = c(0, 0))
    h5WriteAttribute(dhandle, integer(0))
    expect_identical(h5ReadAttribute(dhandle)$value, integer(0))
    h5CloseAttribute(dhandle)

    dname <- "iBAR2"
    dhandle <- h5CreateAttribute(fhandle, dname, type = h5CreateIntegerType(64, TRUE), dims = c(0, 10))
    h5WriteAttribute(dhandle, integer(0))
    expect_identical(h5ReadAttribute(dhandle)$value, numeric(0))
    h5CloseAttribute(dhandle)

    dname <- "fBAR"
    dhandle <- h5CreateAttribute(fhandle, dname, type = h5CreateFloatType(64), dims = c(20, 0))
    h5WriteAttribute(dhandle, numeric(0))
    expect_identical(h5ReadAttribute(dhandle)$value, numeric(0))
    h5CloseAttribute(dhandle)

    dname <- "sBAR"
    dhandle <- h5CreateAttribute(fhandle, dname, type = h5CreateStringType(), dims = 0)
    h5WriteAttribute(dhandle, character(0))
    expect_identical(h5ReadAttribute(dhandle)$value, character(0))
    h5CloseAttribute(dhandle)

    dname <- "sBAR2"
    dhandle <- h5CreateAttribute(fhandle, dname, type = h5CreateStringType(10), dims = 0)
    h5WriteAttribute(dhandle, character(0))
    expect_identical(h5ReadAttribute(dhandle)$value, character(0))
    h5CloseAttribute(dhandle)

    h5CloseGroup(fhandle)
})

test_that("h5WriteAttribute truncates fixed-length strings", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")

    payload <- c("akira", "ai", "akari", "alice", "athena", "alicia", "aika")
    ahandle <- h5CreateAttribute(ghandle, "foo", type = h5CreateStringType(3), dims = length(payload))
    h5WriteAttribute(ahandle, payload)
    h5CloseAttribute(ahandle)

    ahandle <- h5CreateAttribute(ghandle, "bar", type = h5CreateStringType(NULL), dims = length(payload))
    h5WriteAttribute(ahandle, payload)
    h5CloseAttribute(ahandle)

    ahandle <- h5OpenAttribute(ghandle, "foo")
    reloaded <- h5ReadAttribute(ahandle)
    expect_identical(reloaded$value, substr(payload, 1, 3))
    h5CloseAttribute(ahandle)

    ahandle <- h5OpenAttribute(ghandle, "bar")
    reloaded <- h5ReadAttribute(ahandle)
    expect_identical(reloaded$value, payload)
    h5CloseAttribute(ahandle)

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})

test_that("h5ReadAttribute error on too-large integers", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")

    # First series of integers are left-shifted by 32 bits before adding the second vector.
    # This gives us a few numbers that are just over 2^53, and the odd ones can't be represented by a double.
    big.int <- list(rep(2L^21L, 10), 1:10)

    ahandle <- h5CreateAttribute(ghandle, "bar", type = h5CreateIntegerType(64, TRUE), dims = 10)
    h5WriteAttribute(ahandle, big.int)
    expect_error(h5ReadAttribute(ahandle), "cannot be exactly represented")
    h5CloseAttribute(ahandle)

    # Same for unsigned 64-bit integers.
    ahandle <- h5CreateAttribute(ghandle, "foo", type = h5CreateIntegerType(64, FALSE), dims = 10)
    h5WriteAttribute(ahandle, big.int)
    expect_error(h5ReadAttribute(ahandle), "cannot be exactly represented")
    h5CloseAttribute(ahandle)

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})
