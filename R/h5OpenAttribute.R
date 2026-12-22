#' Open and close a HDF5 Attribute
#'
#' Open and close an existing HDF5 Attribute.
#'
#' @param handle 
#' For \code{h5OpenAttribute}, an external pointer to a HDF5 Group or DataSet.
#' This can returned by \code{\link{h5OpenGroup}} or other functions like \code{\link{h5CreateDataSet}}.
#'
#' For \code{h5CloseAttribute}, an external pointer to a HDF5 Attribute.
#' This can returned by \code{\link{h5OpenAttribute}} or other functions like \code{\link{h5CreateAttribute}}.
#' @param name String containing the name of the child Attribute to open.
#'
#' @return
#' For \code{h5OpenAttribute}, an external pointer to the HDF5 Attribute. 
#'
#' For \code{h5CloseGroup}, the Attribute referenced by \code{handle} is closed.
#' \code{handle} itself should no longer be used.
#' \code{NULL} is invisibly returned.
#'
#' @details
#' It is not strictly necessary to call \code{h5CloseAttribute} as the Attribute will be automatically closed upon garbage collection of the relevant pointers.
#' Nonetheless, it can be helpful to explicitly close the group to release system resources (e.g., memory, file handles) in a predictable manner.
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
#' h5CloseAttribute(ahandle)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5OpenAttribute <- function(handle, name) {
    handle_type <- attr(handle, "type")
    ptr <- NULL
    if ("group" %in% handle_type) {
        ptr <- h5_open_group_attribute(handle, name)
    } else if ("dataset" %in% handle_type) {
        ptr <- h5_open_dataset_attribute(handle, name)
    } else {
        stop("unsupported handle type")
    }
    attr(ptr, "type") <- "attribute"
    ptr
}

#' @export
#' @rdname h5OpenAttribute
h5CloseAttribute <- function(handle) {
    stopifnot("attribute" %in% attr(handle, "type"))
    h5_close_attribute(handle)
    invisible(NULL)
}
