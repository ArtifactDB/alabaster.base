#' List child objects
#'
#' List child objects of a HDF5 Group.
#'
#' @param handle External pointer to a HDF5 Group.
#' 
#' @return List of two character vectors \code{group} and \code{dataset},
#' containing the names of the child Groups and DataSets of the HDF5 Group referenced by \code{handle}.
#'
#' @author Aaron Lun
#'
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' fhandle <- h5CreateFile(tmp)
#' ghandle <- h5CreateGroup(fhandle, "foo")
#' dhandle <- h5CreateDataSet(
#'     fhandle,
#'     "bar",
#'     type = h5CreateFloatType(32),
#'     dims = NULL
#' )
#'
#' h5ListChildren(fhandle)
#' h5CloseGroup(ghandle)
#' h5CloseDataSet(dhandle)
#' h5CloseGroup(fhandle)
#' 
#' @export
h5ListChildren <- function(handle) {
    stopifnot("group" %in% attr(handle, "type"))
    h5_list_children(handle)
}
