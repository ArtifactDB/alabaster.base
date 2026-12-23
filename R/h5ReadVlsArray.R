#' Reading compressed VLS 
#'
#' Read a character vector/array from a compressed variable length string array in a HDF5 file.
#'
#' @param pointers Handle to the pointers dataset, typically created by \code{\link{h5OpenDataSet}}.
#' @param heap Handle to the heap dataset, typically created by \code{\link{h5OpenDataSet}}.
#' @param missing.placeholder String specifying the placeholder for missing values.
#' If \code{NULL}, no missing values are assumed to be present.
#'
#' @return List containing:
#' \itemize{
#' \item \code{value}, a character vector with the contents of the compressed VLS array.
#' \item \code{dims}, numeric vector containing the dimensions of the compressed VLS array.
#' This is length zero for scalars.
#' }
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile()
#' fhandle <- h5CreateFile(tmp)
#' x <- c("a slightly long string", LETTERS, "a much longer string blah blah")
#' ghandle <- h5CreateGroup(fhandle, "some_vls")
#' h5WriteVlsArray(ghandle, "pointers", "heap", x)
#'
#' phandle <- h5OpenDataSet(ghandle, "pointers")
#' hhandle <- h5OpenDataSet(ghandle, "heap")
#' h5ReadVlsArray(phandle, hhandle)
#'
#' h5CloseDataSet(phandle)
#' h5CloseDataSet(hhandle)
#' h5CloseGroup(ghandle)
#' h5CloseFile(fhandle)
#' @export
h5ReadVlsArray <- function(pointers, heap, missing.placeholder = NULL) {
    h5_read_vls_array(pointers, heap, buffer_size=1e6, placeholder=missing.placeholder)
}
