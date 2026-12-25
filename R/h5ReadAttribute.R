#' Read a HDF5 Attribute
#'
#' Read the contents of a HDF5 Attribute.
#'
#' @param handle External pointer to a HDF5 Attribute, typically returned by \code{\link{h5OpenAttribute}}.
#'
#' @return List containing:
#' \itemize{
#' \item \code{value}, the contents of the Attribute as an atomic vector.
#' \item \code{dims}, numeric vector containing the dimensions of the Attribute.
#' This is length zero for scalars.
#' }
#'
#' @details
#' Integer data may be promoted to double-precision \code{value},
#' if the range of values of the integer type is not a subset of the range of values of a signed 32-bit integer.
#' This conversion will throw an error if any precision is lost.
#'
#' The reported \code{dims} uses HDF5's ordering of dimensions, i.e., the last dimension is the fastest-changing.
#' This differs from R's ordering where the first dimension is the fastest-changing.
#' Thus, \code{dims} should be reversed using it to set \code{dims(value)}.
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
#' h5CloseAttribute(ahandle)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' fhandle <- h5OpenFile(handle)
#' ghandle <- h5OpenGroup(fhandle, "foo")
#' ahandle <- h5OpenAttribute(ghandle, "bar")
#' h5ReadAttribute(ahandle)
#' h5CloseAttribute(ahandle)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5ReadAttribute <- function(handle) {
    stopifnot("attribute" %in% attr(handle, "type"))
    h5_read_attribute(handle)
}
