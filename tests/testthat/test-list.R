# library(testthat); library(alabaster.base); source("test-list.R")

library(S4Vectors)

test_that("lists with simple types", {
    vals <- list(
        A = 1:5,
        B = (1:5) * 0.5, # numeric...
        C = LETTERS[1:5],
        D1 = factor(LETTERS[1:5], LETTERS),
        D2 = factor(LETTERS[1:5], rev(LETTERS), ordered=TRUE),
        E = c(Sys.Date(), Sys.Date() - 1, Sys.Date() + 1)
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp <- tempfile()
    saveObject(vals, tmp, list.format = "hdf5")
    expect_identical(readObject(tmp), vals)

    # Preserve non-alphabetical ordering of names.
    {
        copy <- rev(vals)
        tmp <- tempfile()
        saveObject(copy, tmp)
        expect_identical(readObject(tmp), copy)

        tmp <- tempfile()
        saveObject(copy, tmp, list.format = "hdf5")
        expect_identical(readObject(tmp), copy)
    }
})

test_that("lists with NAs", {
    vals <- list(
        A=c(TRUE, FALSE, NA), 
        B1=c(1, 2, 3, NA), 
        B2=c(NaN, 1, NA, 3),
        B3=c(NaN, NaN, 2, 3),
        C=c(NA, 4L, 5L), 
        D1=c("A", "B", NA), 
        D2=c(NA, "B", "NA"), 
        E1=factor(c("A", NA, "C"), c("a", "A", "b", "B", "c", "C")),
        E2=factor(c("NA", NA, "A", "C"), c("NA", "A", "C"), ordered=TRUE)
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp <- tempfile()
    saveObject(vals, tmp, list.format = "hdf5")
    expect_identical(readObject(tmp), vals)
})

test_that("S4 Lists can also be staged", {
    vals <- List(
        A = 1:5,
        B = (1:5) * 0.5,
        C = LETTERS[1:5]
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), as.list(vals))

    tmp <- tempfile()
    saveObject(vals, tmp, list.format = "hdf5")
    expect_identical(readObject(tmp), as.list(vals))
})

test_that("list supports vector names", {
    vals <- list(
        X = setNames((1:5) * 0.5, LETTERS[1:5]),
        Y = setNames(factor(letters[6:15]), 1:10),
        Z = setNames(LETTERS[10:1], letters[1:10]),
        AA = setNames(c(TRUE, FALSE), c("foo", "bar")),
        BB = setNames(sample(10), paste0("v", 1:10)),
        CC = setNames(Sys.Date() + round(runif(26, -100, 100)), paste0("v", letters))
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp <- tempfile()
    saveObject(vals, tmp, list.format = "hdf5")
    expect_identical(readObject(tmp), vals)
})

test_that("lists can be unnamed", {
    vals <- list("A", 1.5, 2.3, list("C", list(DataFrame(X=1:10)), 3.5), (2:6)*1.5)

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp2 <- tempfile()
    saveObject(vals, tmp2, list.format = "hdf5")
    expect_identical(readObject(tmp2), vals)
})

test_that("partially named or duplicate named lists fail", {
    tmp <- tempfile()
    expect_error(saveObject(list(1, A=2), tmp), "non-empty")

    tmp <- tempfile()
    expect_error(saveObject(list(A=1, A=2), tmp), "multiple instances of 'A'")
})

test_that("external references work correctly", {
    vals <- list(
        A = 1:5,
        B = list(
            C = DataFrame(X = 1:10),
            D = DataFrame(Y = 2:5)
        ),
        E = DataFrame(Z = runif(5))
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp2 <- tempfile()
    saveObject(vals, tmp2, list.format = "hdf5")
    expect_identical(readObject(tmp2), vals)
})

test_that("external references work correctly with lots of objects", {
    # We use lots of objects to check that the sorting order is reproduced;
    # this is not always safe to assume, as the directories in other_content
    # are sorted by string and not number, e.g., 10 sorts before 2.
    vals <- list()
    for (i in 1:20) {
        vals[[i]] <- DataFrame(X = i)
    }

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp2 <- tempfile()
    saveObject(vals, tmp2, list.format = "hdf5")
    expect_identical(readObject(tmp2), vals)
})

test_that("data.frames are treated as external objects, not named lists", {
    vals <- list(
        X = data.frame(X1 = runif(2), X2 = rnorm(2), X3 = LETTERS[1:2]),
        Y = list(data.frame(Y1 = runif(5), Y2 = letters[1:5], row.names=as.character(5:1))),
        Z = data.frame(Z1 = runif(5), row.names=c("alpha", "bravo", "charlie", "delta", "echo"))
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    roundtrip <- readObject(tmp)
    roundtrip$X <- as.data.frame(roundtrip$X)
    roundtrip$Y[[1]] <- as.data.frame(roundtrip$Y[[1]])
    roundtrip$Z <- as.data.frame(roundtrip$Z)
    expect_identical(roundtrip, vals)

    tmp2 <- tempfile()
    saveObject(vals, tmp2, list.format = "hdf5")
    roundtrip <- readObject(tmp2)
    roundtrip$X <- as.data.frame(roundtrip$X)
    roundtrip$Y[[1]] <- as.data.frame(roundtrip$Y[[1]])
    roundtrip$Z <- as.data.frame(roundtrip$Z)
    expect_identical(roundtrip, vals)
})

test_that("IEEE special floats are supported in JSON", {
    vals <- list(XXX=c(1.2, Inf, 2.3, -Inf, 3.4, NaN, 4.5, NA))

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    # Might as well check HDF5 for completeness.
    tmp2 <- tempfile()
    saveObject(vals, tmp2, list.format = "hdf5")
    expect_identical(readObject(tmp), vals)

    # Check specials work with scalars.
    tmp <- tempfile()
    alt <- list(Inf, I(NaN))
    saveObject(alt, tmp)
    expect_identical(readObject(tmp), alt)
})

test_that("we handle lists with NULLs", {
    vals <- list(NULL, list(list(NULL), NULL))

    tmp <- tempfile()
    saveObject(vals, tmp)
    expect_identical(readObject(tmp), vals)

    tmp2 <- tempfile()
    saveObject(vals, tmp2, list.format = "hdf5")
    expect_identical(readObject(tmp2), vals)
})

test_that("lists with date-times", {
    now <- as.POSIXct(round(Sys.time()), tz="")
    vals <- list(
        now,
        list(
            list(c(now + 10000, NA, now - 10000)), # missing values
            c(Z=now + 400000, Y=now + 1000000, X=now - 12345) # throwing in some names.
        )
    )

    scan_list <- function(x, fun, ...) {
        if (is.list(x)) {
            lapply(x, scan_list, fun=fun, ...)
        } else {
            fun(x, ...)
        }
    }

    # Default type for Sys.time() is POSIXct.
    {
        tmp <- tempfile()
        saveObject(vals, tmp)
        reloaded <- readObject(tmp)
        scan_list(reloaded, expect_s3_class, "Rfc3339")
        expect_equal(scan_list(reloaded, as.POSIXct), vals)

        tmp <- tempfile()
        saveObject(vals, tmp, list.format = "hdf5")
        reloaded <- readObject(tmp)
        scan_list(reloaded, expect_s3_class, "Rfc3339")
        expect_equal(scan_list(reloaded, as.POSIXct), vals)
    }

    # Works with POSIXlt objects.
    {
        copy <- scan_list(vals, as.POSIXlt)

        tmp <- tempfile()
        saveObject(copy, tmp)
        reloaded <- readObject(tmp)
        scan_list(reloaded, expect_s3_class, "Rfc3339")
        expect_equal(scan_list(reloaded, as.POSIXlt), copy)

        tmp2 <- tempfile()
        saveObject(copy, tmp2, list.format = "hdf5")
        reloaded <- readObject(tmp2)
        scan_list(reloaded, expect_s3_class, "Rfc3339")
        expect_equal(scan_list(reloaded, as.POSIXlt), copy)
    }

    # Obviously works with Rfc3339 objects themselves.
    {
        copy <- scan_list(vals, as.Rfc3339)

        tmp <- tempfile()
        saveObject(copy, tmp)
        reloaded <- readObject(tmp)
        expect_identical(reloaded, copy)

        tmp2 <- tempfile()
        saveObject(copy, tmp2, list.format = "hdf5")
        reloaded <- readObject(tmp2)
        expect_identical(reloaded, copy)
    }
})

test_that("lists convert package versions to strings", {
    vals <- list(
        foo = as.package_version(c("1.0", "1.0.0", "1.2.1")),
        bar = as.package_version(c(X = "1.2.3.4", Y = "1.3")), # add some names.
        whee = as.package_version(c("2.2.0", "2.5.8", NA, "2.5.1")) # add some missing values.
    )

    tmp <- tempfile()
    saveObject(vals, tmp)
    reloaded <- readObject(tmp)
    expected <- lapply(vals, as.character)
    names(expected$bar) <- names(vals$bar)
    expect_identical(reloaded, expected)

    tmp <- tempfile()
    saveObject(vals, tmp, list.format="hdf5")
    reloaded <- readObject(tmp)
    expected <- lapply(vals, as.character)
    names(expected$bar) <- names(vals$bar)
    expect_identical(reloaded, expected)
})

test_that("lists distinguish between scalars and length-1 vectors", {
    ll <- list(
        A1 = 1L,
        A2 = I(2L),
        B1 = 1.5,
        B2 = I(2.5),
        C1 = "foo",
        C2 = I("bar"),
        D1 = TRUE,
        D2 = I(FALSE),
        E1 = Sys.Date(),
        E2 = I(Sys.Date()),
        F1 = Sys.time(),
        F2 = I(Sys.time()),
        G1 = as.Rfc3339(Sys.time()),
        G2 = I(as.Rfc3339(Sys.time())),
        H1 = as.package_version("1.0.0"),
        H2 = I(as.package_version("1.0.0"))
    )

    expected <- ll
    expected$F1 <- as.Rfc3339(expected$F1)
    expected$F2 <- I(as.Rfc3339(expected$F2))
    expected$H1 <- as.character(expected$H1)
    expected$H2 <- I(as.character(expected$H2))

    local({
        tmp <- tempfile()
        saveObject(ll, tmp)
        reloaded <- readObject(tmp)
        expect_equal(expected, reloaded)

        # Checking that the values are indeed scalar.
        y <- jsonlite::fromJSON(file.path(tmp, "list_contents.json.gz"), simplifyVector=FALSE)
        expect_type(y$values[[1]]$values, "integer")
        expect_type(y$values[[2]]$values, "list")
        expect_type(y$values[[3]]$values, "double")
        expect_type(y$values[[4]]$values, "list")
        expect_type(y$values[[5]]$values, "character")
        expect_type(y$values[[6]]$values, "list")
        expect_type(y$values[[7]]$values, "logical")
        expect_type(y$values[[8]]$values, "list")
        expect_type(y$values[[9]]$values, "character")
        expect_type(y$values[[10]]$values, "list")
        expect_type(y$values[[11]]$values, "character")
        expect_type(y$values[[12]]$values, "list")
        expect_type(y$values[[13]]$values, "character")
        expect_type(y$values[[14]]$values, "list")
        expect_type(y$values[[15]]$values, "character")
        expect_type(y$values[[16]]$values, "list")
    })

    # Same for HDF5.
    local({
        tmp <- tempfile()
        saveObject(ll, tmp, list.format="hdf5")
        reloaded <- readObject(tmp)
        expect_equal(expected, reloaded)

        # Checking that the values are indeed scalar.
        fhandle <- h5OpenFile(file.path(tmp, "list_contents.h5"))
        on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
        ghandle <- h5OpenGroup(fhandle, "simple_list")
        on.exit(h5CloseFile(ghandle), add=TRUE, after=FALSE)
        dhandle <- h5OpenGroup(ghandle, "data")
        on.exit(h5CloseFile(dhandle), add=TRUE, after=FALSE)
        peek_at_shape <- function(name) {
            ihandle <- h5OpenGroup(dhandle, name)
            on.exit(h5CloseGroup(ihandle), add=TRUE, after=FALSE)
            xhandle <- h5OpenDataSet(ihandle, "data")
            on.exit(h5CloseDataSet(xhandle), add=TRUE, after=FALSE)
            h5ReadDataSet(xhandle)$dims
        }
        expect_identical(peek_at_shape("0"), integer(0))
        expect_identical(peek_at_shape("1"), 1L)
        expect_identical(peek_at_shape("2"), integer(0))
        expect_identical(peek_at_shape("3"), 1L)
        expect_identical(peek_at_shape("4"), integer(0))
        expect_identical(peek_at_shape("5"), 1L)
        expect_identical(peek_at_shape("6"), integer(0))
        expect_identical(peek_at_shape("7"), 1L)
        expect_identical(peek_at_shape("8"), integer(0))
        expect_identical(peek_at_shape("9"), 1L)
        expect_identical(peek_at_shape("10"), integer(0))
        expect_identical(peek_at_shape("11"), 1L)
        expect_identical(peek_at_shape("12"), integer(0))
        expect_identical(peek_at_shape("13"), 1L)
        expect_identical(peek_at_shape("14"), integer(0))
        expect_identical(peek_at_shape("15"), 1L)
    })
})

test_that("HDF5 lists support VLS", {
    x <- list(u=runif(5), w=c("A", "BC", "DEFG"), x=TRUE, y=list(a=c("HIJKL", "MNOP", "QRS", "TU", "V")), z=2:10)

    tmp <- tempfile()
    saveObject(x, tmp, list.format="hdf5", list.character.vls=TRUE)
    reloaded <- readObject(tmp)
    expect_identical(x, reloaded)

    # Throw in some missing values.
    {
        copy <- x
        copy$w[3] <- NA
        tmp <- tempfile()
        saveObject(copy, tmp, list.format="hdf5", list.character.vls=TRUE)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
    }

    # Throw in some names.
    {
        copy <- x
        names(copy$w) <- seq_along(copy$w)
        tmp <- tempfile()
        saveObject(copy, tmp, list.format="hdf5", list.character.vls=TRUE)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
    }

    # Automatically dispatch to VLS if highly variable strings are detected.
    {
        copy <- x
        copy$w <- c(copy$w, strrep("XXXXX", 100))
        tmp <- tempfile()
        saveObject(copy, tmp, list.format="hdf5", list.character.vls=NULL)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
    }

    # Works with scalars and length-1 vectors.
    {
        copy <- x
        copy$w <- "ABCDEFGHIJK"
        tmp <- tempfile()
        saveObject(copy, tmp, list.format="hdf5", list.character.vls=TRUE)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
    }

    {
        copy <- x
        copy$w <- I("ABCDEFGHIJK")
        tmp <- tempfile()
        saveObject(copy, tmp, list.format="hdf5", list.character.vls=TRUE)
        reloaded <- readObject(tmp)
        expect_identical(copy, reloaded)
    }
})
