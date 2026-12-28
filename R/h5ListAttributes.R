#' List attributes
#'
#' List attributes on a HDF5 Group or DataSet.
#'
#' @param handle External pointer to a HDF5 Group or DataSet.
#'
#' @return Character vector of attribute names.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' fhandle <- h5CreateFile(tmp)
#' ghandle <- h5CreateGroup(fhandle, "foo")
#'
#' h5CreateAttribute(
#'     ghandle,
#'     "bar",
#'     type = h5CreateIntegerType(bits=32, sign=TRUE),
#'     NULL
#' )
#'
#' h5CreateAttribute(
#'     ghandle,
#'     "whee",
#'     type = h5CreateStringType(length=10),
#'     c(5, 2)
#' )
#'
#' h5ListAttributes(ghandle)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5ListAttributes <- function(handle) {
    handle_type <- attr(handle, "type")
    if ("group" %in% handle_type) {
        h5_list_group_attributes(handle)
    } else if ("dataset" %in% handle_type) {
        h5_list_dataset_attributes(handle)
    } else {
        stop("unknown handle type")
    }
}
