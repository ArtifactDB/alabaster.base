#' Write a HDF5 DataSet 
#'
#' Write data to an existing HDF5 DataSet.
#'
#' @param handle External pointer to a HDF5 DataSet,
#' typically returned by \code{\link{h5OpenDataSet}} or \code{\link{h5CreateDataSet}}.
#' @param value Value of the HDF5 attribute as an atomic vector.
#'
#' @return \code{value} is written to \code{handle}, and \code{NULL} is invisibly returned.
#'
#' @details
#' See comments in \code{\link{h5CreateDataSet}} regarding the ordering of dimensions when \code{value} has two or more dimensions.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' fhandle <- h5CreateFile(tmp)
#' dhandle <- h5CreateDataSet(
#'     fhandle,
#'     "bar",
#'     type = h5CreateFloatType(64),
#'     dim = c(10, 20)
#' )
#' h5WriteDataSet(dhandle, 1:200)
#' h5CloseDataSet(dhandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5WriteDataSet <- function(handle, value) {
    stopifnot("dataset" %in% attr(handle, "type"))
    h5_write_dataset(handle, value, str_test_write_full = FALSE, str_mock_chunk_size = 10000L)
}
