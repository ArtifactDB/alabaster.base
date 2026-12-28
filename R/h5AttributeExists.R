#' Check if an Attribute exists
#'
#' Check if an Attribute exists on a HDF5 Group or DataSet.
#'
#' @param handle External pointer to a HDF5 Group or DataSet.
#' @param name String containing the name of the Attribute. 
#'
#' @return Boolean indicating whether the named Attribute exists.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext = ".h5")
#' fhandle <- h5CreateFile(tmp)
#' ghandle <- h5CreateGroup(fhandle, "foo")
#'
#' h5CreateAttribute(
#'     ghandle,
#'     "bar",
#'     type = h5CreateIntegerType(bits = 32, sign = TRUE),
#'     dims = NULL
#' )
#'
#' h5CreateAttribute(
#'     ghandle,
#'     "whee",
#'     type = h5CreateStringType(length = 10),
#'     dims = NULL
#' )
#'
#' h5AttributeExists(ghandle, "bar")
#' h5AttributeExists(ghandle, "whee")
#' h5AttributeExists(ghandle, "stuff")
#'
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5AttributeExists <- function(handle, name) {
    handle_type <- attr(handle, "type")
    if ("group" %in% handle_type) {
        h5_group_attribute_exists(handle, name)
    } else if ("dataset" %in% handle_type) {
        h5_dataset_attribute_exists(handle, name)
    } else {
        stop("unknown handle type")
    }
}
