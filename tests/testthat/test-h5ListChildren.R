# library(testthat); library(alabaster.base); source("test-h5ListChildren.R")

test_that("h5ListChildren works correctly", {
    tmp <- tempfile(fileext = ".h5")

    {
        fhandle <- h5CreateFile(tmp)
        expect_identical(h5ListChildren(fhandle), list(dataset=character(), group=character()))

        ghandle <- h5CreateGroup(fhandle, "foo")
        h5CloseGroup(ghandle)
        ghandle <- h5CreateGroup(fhandle, "bar")
        h5CloseGroup(ghandle)
        dhandle <- h5CreateDataSet(fhandle, "whee", type = h5CreateFloatType(64), dims = c(10, 5))
        h5CloseDataSet(dhandle)
        dhandle <- h5CreateDataSet(fhandle, "stuff", type = h5CreateIntegerType(), dims = NULL)
        h5CloseDataSet(dhandle)

        info <- h5ListChildren(fhandle)
        expect_identical(sort(info$group), c("bar", "foo"))
        expect_identical(sort(info$dataset), c("stuff", "whee"))

        h5CloseGroup(fhandle)
    }

    {
        fhandle <- h5OpenFile(tmp)
        info <- h5ListChildren(fhandle)
        expect_identical(sort(info$group), c("bar", "foo"))
        expect_identical(sort(info$dataset), c("stuff", "whee"))
        h5CloseGroup(fhandle)
    }
})
