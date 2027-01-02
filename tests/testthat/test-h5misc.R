# library(testthat); library(alabaster.base); source("test-h5misc.R")

test_that("dimension reporting works for very large dimensions", {
    expect_identical(alabaster.base:::test_report_dims(c(10L, 20L, 30L)), c(10L, 20L, 30L))
    expect_identical(alabaster.base:::test_report_dims(c(2^32)), 2^32)
    expect_identical(alabaster.base:::test_report_dims(c(10, 2^32)), c(10, 2^32))
})

test_that("Mock chunk sizes for contiguous datasets are chosen correctly", {
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100), 10), c(10L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100), 500L), c(100L))

    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 50), 10), c(1L, 10L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 50), 500L), c(10L, 50L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 50), 10000L), c(100L, 50L))

    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 10000), c(1L, 33L, 300L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 20000), c(1L, 66L, 300L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 50000), c(1L, 166L, 300L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 100000), c(1L, 200L, 300L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 200000), c(3L, 200L, 300L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 500000), c(8L, 200L, 300L))
    expect_identical(alabaster.base:::test_mock_chunk_dims(c(100, 200, 300), 100000000), c(100L, 200L, 300L))
})

test_that("Default chunk dims are chosen correctly", {
    expect_identical(alabaster.base:::default_chunk_dims(c(12345, 6789)), c(135, 75))
    expect_identical(alabaster.base:::default_chunk_dims(c(123, 45, 678)), c(18, 7, 94))
    expect_identical(alabaster.base:::default_chunk_dims(98765), 10000)
})
