# library(testthat); library(alabaster.base); source("test-h5CreateGroup.R")

test_that("h5CreateDataSet works correctly for all types", {
    tmp <- tempfile(fileext = ".h5")
    fhandle <- h5CreateFile(tmp)
    ghandle <- h5CreateGroup(fhandle, "foobar")
    expect_identical(h5ChildExists(fhandle, "foobar", report.type = TRUE), "group")
    h5CloseGroup(ghandle)
    h5CloseGroup(fhandle)

    fhandle <- h5OpenFile(tmp)
    expect_identical(h5ChildExists(fhandle, "foobar", report.type = TRUE), "group")
    h5CloseGroup(fhandle)
})
