#' Create a HDF5 Group 
#'
#' Create a new HDF5 Group.
#'
#' @param handle External pointer to a HDF5 Group with write permissions. 
#' @param name String containing the name of the Group.
#'
#' @return External pointer to a HDF5 Group.
#'
#' @author Aaron Lun
#'
#' @examples
#' tmp <- tempfile(fileext = ".h5")
#' fhandle <- h5CreateFile(tmp)
#' ghandle <- h5CreateGroup(fhandle, "foo")
#' ghandle2 <- h5CreateGroup(ghandle, "bar")
#' h5CloseGroup(ghandle2)
#' h5CloseGroup(ghandle)
#' h5CloseGroup(fhandle)
#'
#' @export
h5CreateGroup <- function(handle, name) {
    stopifnot("group" %in% attr(handle, "type"))
    ptr <- h5_create_group(handle, name)
    attr(ptr, "type") <- "group"
    ptr
}
