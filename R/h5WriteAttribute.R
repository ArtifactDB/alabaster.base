#' Write a HDF5 Attribute
#'
#' Write data to an existing HDF5 Attribute.
#'
#' @param handle External pointer to a HDF5 Attribute,
#' typically returned by \code{\link{h5OpenAttribute}} or \code{\link{h5CreateAttribute}}.
#' @param value Value of the HDF5 attribute as an atomic vector.
#'
#' @return \code{value} is written to \code{handle}, and \code{NULL} is invisibly returned.
#'
#' @details
#' See comments in \code{\link{h5CreateAttribute}} regarding the ordering of dimensions when \code{value} has two or more dimensions.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' fhandle <- h5CreateFile(tmp)
#' ghandle <- h5CreateGroup(fhandle, "foo")
#' ahandle <- h5CreateAttribute(
#'     ghandle,
#'     "bar",
#'     type = h5CreateFloatType(64),
#'     dim = NULL
#' )
#' h5WriteAttribute(ahandle, 123.0)
#' h5CloseAttribute(ahandle)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5WriteAttribute <- function(handle, value) {
    stopifnot("attribute" %in% attr(handle, "type"))
    h5_write_attribute(handle, value)
}
