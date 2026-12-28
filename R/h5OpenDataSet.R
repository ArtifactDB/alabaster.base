#' Open and close a HDF5 DataSet.
#'
#' Open and close an existing HDF5 DataSet.
#'
#' @param handle 
#' For \code{h5OpenDataSet}, an external pointer to a HDF5 Group. 
#' This can returned by \code{\link{h5OpenGroup}} or other functions like \code{\link{h5CreateGroup}}.
#'
#' For \code{h5CloseDataSet}, an external pointer to a HDF5 DataSet.
#' This can returned by \code{\link{h5OpenDataSet}} or other functions like \code{\link{h5CreateDataSet}}.
#' @param name String containing the name of the child DataSet to open.
#'
#' @return
#' For \code{h5OpenDataSet}, an external pointer to the HDF5 DataSet. 
#'
#' For \code{h5CloseDataSet}, the DataSet referenced by \code{handle} is closed.
#' \code{handle} itself should no longer be used.
#' \code{NULL} is invisibly returned.
#'
#' @details
#' It is not strictly necessary to call \code{h5CloseDataSet} as the DataSet will be automatically closed upon garbage collection of the relevant pointers.
#' Nonetheless, it can be helpful to explicitly close the group to release system resources (e.g., memory, file handles) in a predictable manner.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' fhandle <- h5CreateFile(tmp)
#' dhandle <- h5CreateDataSet(
#'     fhandle,
#'     "bar",
#'     type = h5CreateFloatType(32),
#'     dim = c(10, 20) 
#' )
#' h5CloseDataSet(dhandle)
#' h5CloseGroup(fhandle)
#'
#' fhandle <- h5OpenFile(tmp)
#' dhandle <- h5OpenDataSet(fhandle, "bar")
#' h5CloseDataSet(dhandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5OpenDataSet <- function(handle, name) {
    stopifnot("group" %in% attr(handle, "type"))
    ptr <- h5_open_dataset(handle, name)
    attr(ptr, "type") <- "dataset"
    ptr
}

#' @export
#' @rdname h5OpenDataSet
h5CloseDataSet <- function(handle) {
    stopifnot("dataset" %in% attr(handle, "type"))
    h5_close_dataset(handle)
    invisible(NULL)
}
