# library(testthat); library(alabaster.base); source("test-h5AttributeExists.R")

test_that("h5AttributeExists works correctly for groups", {
    tmp <- tempfile(fileext = ".h5")

    {
        fhandle <- h5CreateFile(tmp)
        ghandle <- h5CreateGroup(fhandle, "blah")
        ahandle <- h5CreateAttribute(ghandle, "bar", type = h5CreateIntegerType(32, sign = TRUE), dims = NULL)
        h5CloseAttribute(ahandle)
        expect_true(h5AttributeExists(ghandle, "bar"))
        expect_false(h5AttributeExists(ghandle, "foo"))
        h5CloseGroup(ghandle)
        h5CloseGroup(fhandle)
    }

    # Same result if we just open the file.
    {
        fhandle <- h5OpenFile(tmp)
        ghandle <- h5OpenGroup(fhandle, "blah")
        expect_true(h5AttributeExists(ghandle, "bar"))
        expect_false(h5AttributeExists(ghandle, "foo"))
        h5CloseGroup(ghandle)
        h5CloseGroup(fhandle)
    }
})

test_that("h5AttributeExists works correctly for datasets", {
    tmp <- tempfile(fileext = ".h5")

    {
        fhandle <- h5CreateFile(tmp)
        dhandle <- h5CreateDataSet(fhandle, "stuff", type = h5CreateIntegerType(16, sign = FALSE), dims = c(10, 15))
        ahandle <- h5CreateAttribute(dhandle, "whee", type = h5CreateIntegerType(32, sign = TRUE), dims = NULL)
        h5CloseAttribute(ahandle)
        expect_true(h5AttributeExists(dhandle, "whee"))
        expect_false(h5AttributeExists(dhandle, "foo"))
        h5CloseDataSet(dhandle)
        h5CloseGroup(fhandle)
    }

    # Same result if we just open the file.
    {
        fhandle <- h5OpenFile(tmp)
        dhandle <- h5OpenDataSet(fhandle, "stuff")
        expect_true(h5AttributeExists(dhandle, "whee"))
        expect_false(h5AttributeExists(dhandle, "foo"))
        h5CloseDataSet(dhandle)
        h5CloseGroup(fhandle)
    }
})
