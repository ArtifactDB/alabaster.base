# library(testthat); library(alabaster.base); source("test-h5ListAttributes.R")

test_that("h5ListAttributes works as expected for groups", {
    tmp <- tempfile(fileext = ".h5")

    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "blah")
    expect_identical(h5ListAttributes(ghandle), character(0))

    ahandle <- h5CreateAttribute(ghandle, "bar", type = h5CreateIntegerType(), dims = 2)
    h5CloseAttribute(ahandle)
    ahandle <- h5CreateAttribute(ghandle, "foo", type = h5CreateStringType(), dims = c(2, 3))
    h5CloseAttribute(ahandle)
    ahandle <- h5CreateAttribute(ghandle, "stuff", type = h5CreateFloatType(), dims = c(2, 3, 1))
    h5CloseAttribute(ahandle)

    expect_identical(sort(h5ListAttributes(ghandle)), c("bar", "foo", "stuff"))

    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)
})

test_that("h5ListAttributes works as expected for datasets", {
    tmp <- tempfile(fileext = ".h5")

    fhandle <- h5CreateFile(tmp)
    dhandle <- h5CreateDataSet(fhandle, "blah", type = h5CreateIntegerType(), dims = c(10, 20))
    expect_identical(h5ListAttributes(dhandle), character(0))

    ahandle <- h5CreateAttribute(dhandle, "bar", type = h5CreateStringType(), dims = NULL)
    h5CloseAttribute(ahandle)
    ahandle <- h5CreateAttribute(dhandle, "foo", type = h5CreateFloatType(), dims = NULL)
    h5CloseAttribute(ahandle)
    ahandle <- h5CreateAttribute(dhandle, "stuff", type = h5CreateIntegerType(), dims = NULL)
    h5CloseAttribute(ahandle)

    expect_identical(sort(h5ListAttributes(dhandle)), c("bar", "foo", "stuff"))

    h5CloseDataSet(dhandle)
    h5CloseGroup(fhandle)
})
