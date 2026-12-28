#' Open and close a HDF5 file
#'
#' Open and close an existing HDF5 file.
#'
#' @param path String containing the path to an existing HDF5 file.
#' @param read.only Boolean indicating whether to open the file in read-only mode.
#' If \code{FALSE}, the file is opened in read-write mode.
#' @param handle External pointer to a HDF5 file, as returned by \code{h5OpenFile} or \code{\link{h5CreateFile}}.
#'
#' @return For \code{h5OpenFile}, an external pointer to a HDF5 group representing the file contents. 
#'
#' For \code{h5CloseFile}, the Group referenced by \code{handle} is closed.
#' \code{handle} itself should no longer be used.
#' \code{NULL} is invisibly returned.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile(fileext=".h5")
#' handle <- h5CreateFile(tmp)
#' h5CloseGroup(handle)
#'
#' new_handle <- h5OpenFile(tmp)
#' h5ListChildren(new_handle)
#' h5CloseGroup(new_handle)
#'
#' @export
h5OpenFile <- function(path, read.only = TRUE) {
    ptr <- h5_open_file(path, read_only = read.only)
    attr(ptr, "type") <- "group"
    ptr
}

#' @export
#' @rdname h5OpenFile
h5CloseFile <- function(handle) {
    h5CloseGroup(handle)
}
