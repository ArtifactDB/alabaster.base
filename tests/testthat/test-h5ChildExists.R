# library(testthat); library(alabaster.base); source("test-h5ChildExists.R")

test_that("h5ChildExists works correctly", {
    tmp <- tempfile(fileext = ".h5")

    {
        fhandle <- h5CreateFile(tmp)
        ghandle <- h5CreateGroup(fhandle, "foo")
        dhandle <- h5CreateDataSet(fhandle, "bar", type = h5CreateFloatType(64), dims = c(10, 5))

        expect_true(h5ChildExists(fhandle, "foo"))
        expect_true(h5ChildExists(fhandle, "bar"))
        expect_false(h5ChildExists(fhandle, "whee"))

        expect_identical(h5ChildExists(fhandle, "foo", report.type = TRUE), "group")
        expect_identical(h5ChildExists(fhandle, "bar", report.type = TRUE), "dataset")
        expect_null(h5ChildExists(fhandle, "whee", report.type = TRUE))

        h5CloseDataSet(dhandle)
        h5CloseGroup(ghandle)
        h5CloseGroup(fhandle)
    }

    {
        fhandle <- h5OpenFile(tmp)

        expect_true(h5ChildExists(fhandle, "foo"))
        expect_true(h5ChildExists(fhandle, "bar"))
        expect_false(h5ChildExists(fhandle, "whee"))

        expect_identical(h5ChildExists(fhandle, "foo", report.type = TRUE), "group")
        expect_identical(h5ChildExists(fhandle, "bar", report.type = TRUE), "dataset")
        expect_null(h5ChildExists(fhandle, "whee", report.type = TRUE))

        h5CloseGroup(fhandle)
    }
})
