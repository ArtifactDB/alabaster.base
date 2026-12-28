#' Create a HDF5 Attribute
#'
#' Create an Attribute on a HDF5 Group or DataSet.
#'
#' @param handle External pointer to a HDF5 Group or DataSet.
#' @param name String containing the name of the Attribute.
#' @param type List specifying the HDF5 type of the new Attribute,
#' see \code{\link{h5CreateStringType}} and related functions.
#' @param dims Numeric vector of dimension extents.
#' An empty vector or \code{NULL} indicates that the new Attribute is a scalar.
#'
#' @details
#' \code{dims} is interpreted using HDF5's ordering of dimensions, i.e., the last dimension is the fastest-changing.
#' This differs from R's interpretation where the first dimension is the fastest-changing.
#' When saving an R array \code{x} with 2 or more dimensions, callers should either set \code{dims} to \code{rev(dims(x))} or transpose \code{x} in \code{\link{h5WriteAttribute}}.
#'
#' @return External pointer to a HDF5 Attribute.
#'
#' @author Aaron Lun
#'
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
#'     dims = c(4, 3)
#' )
#'
#' h5ListAttributes(ghandle)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5CreateAttribute <- function(handle, name, type, dims) {
    handle_type <- attr(handle, "type")
    ptr <- NULL
    if ("group" %in% handle_type) {
        ptr <- h5_create_group_attribute(handle, name, type, as.numeric(dims))
    } else if ("dataset" %in% handle_type) {
        ptr <- h5_create_group_attribute(handle, name, type, as.numeric(dims))
    } else {
        stop("unsupported handle type")
    }
    attr(ptr, "type") <- "attribute"
    ptr
}
