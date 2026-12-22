#' Open and close a HDF5 Group 
#'
#' Open and close an existing HDF5 Group.
#'
#' @param handle External pointer to a HDF5 Group.
#' This can returned by \code{openGroup} or other functions like \code{\link{h5OpenFile}} or \code{\link{h5CreateFile}}.
#' @param name String containing the name of the child Group to open.
#'
#' @return
#' For \code{h5OpenGroup}, an external pointer to the HDF5 Group. 
#'
#' For \code{h5CloseGroup}, the Group referenced by \code{handle} is closed.
#' \code{handle} itself should no longer be used.
#' \code{NULL} is invisibly returned.
#'
#' @details
#' It is not strictly necessary to call \code{h5CloseGroup} as the Group will be automatically closed upon garbage collection of the relevant pointers.
#' Nonetheless, it can be helpful to explicitly close the group to release system resources (e.g., memory, file handles) in a predictable manner.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' fhandle <- h5CreateFile(tmp)
#' h5CreateGroup(fhandle, "foo")
#' h5CloseFile(fhandle)
#'
#' fhandle <- h5OpenFile(tmp)
#' ghandle <- h5OpenGroup(fhandle, "foo")
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5OpenGroup <- function(handle, name) {
    stopifnot("group" %in% attr(handle, "type"))
    ptr <- h5_open_group(handle, name)
    attr(ptr, "type") <- "group"
    ptr
}

#' @export
#' @rdname h5OpenGroup
h5CloseGroup <- function(handle) {
    stopifnot("group" %in% attr(handle, "type"))
    h5_close_group(handle)
    invisible(NULL)
}
