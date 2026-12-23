#' Saving compressed VLS 
#'
#' Save a character vector/array as a compressed variable length string array in a HDF5 file.
#'
#' @param x Character vector or array.
#' This should not contain any missing values.
#' @param handle External pointer to a HDF5 Group with write permissions.
#' @param pointers.name String containing the name of the pointer dataset to be created inside the \code{handle} group.
#' @param pointers.name String containing the name of the heap dataset to be created inside the \code{handle} group.
#' @param compress Integer specifying the DEFLATE compression level for the pointer dataset.
#' Larger values increase compression efficiency at the cost of extra compute.
#' If set to zero, no compression is performed.
#' @param chunk.dims Numeric vector of chunk dimension extents.
#' This should be of the same length as \code{dims}.
#' Ignored if \code{compress = 0} or any entry of \code{dims} is zero.
#' @param scalar Boolean indicating whether the pointers for a length-1 \code{x} should be saved as a scalar dataset.
#' @param return.pointers Boolean indicating whether to return a handle to the newly created pointers dataset.
#' @param return.heap Boolean indicating whether to return a handle to the newly created pointers dataset.
#'
#' @return For \code{h5WriteVlsArray}, \code{x} is written to multiple datasets inside \code{handle}.
#' A list is returned containing:
#' \itemize{
#' \item \code{"pointers"}, an external pointer to a HDF5 dataset containing the pointers.
#' Only returned if \code{return.pointers = TRUE}.
#' \item \code{"heap"}, an external pointer to a HDF5 dataset containing the heap.
#' Only returned if \code{return.heap = TRUE}.
#' }
#'
#' For \code{h5UseVls}, a boolean is returned indicating whether it is more economical to store \code{x} as a compressed VLS array,
#' instead of using HDF5's fixed-length string datatype.
#'
#' @author Aaron Lun
#' @examples
#' tmp <- tempfile()
#' fhandle <- h5CreateFile(tmp)
#' x <- c("a slightly long string", LETTERS, "a much longer string blah blah")
#' h5UseVls(x)
#'
#' ghandle <- h5CreateGroup(fhandle, "some_vls")
#' h5WriteVlsArray(ghandle, "pointers", "data", x)
#' h5ListChildren(ghandle)
#'
#' h5CloseGroup(ghandle)
#' h5CloseFile(fhandle)
#' @export
h5WriteVlsArray <- function(
    handle,
    pointers.name,
    heap.name,
    x,
    compress = 6,
    chunk.dims = NULL,
    scalar = FALSE,
    return.pointers = FALSE,
    return.heap = FALSE
) {
    dims <- dim(x)
    if (is.null(dims)) {
        if (scalar && length(x) == 1) {
            dims <- integer()
        } else {
            dims <- length(x)
        }
    }
    if (is.null(chunk.dims) && length(dims)) {
        chunk.dims <- default_chunk_dims(dims)
    }

    out <- h5_write_vls_array(
        handle,
        pointers.name,
        heap.name,
        x,
        raw_dim = dims,
        raw_chunks = chunk.dims,
        compress = compress,
        buffer_size = 1e6
    )

    attr(out$pointers, "type") <- "dataset"
    if (!return.pointers) {
        h5CloseDataSet(out$pointers)
        out$pointers <- NULL
    }

    attr(out$heap, "type") <- "dataset"
    if (!return.heap) {
        h5CloseDataSet(out$heap)
        out$heap <- NULL
    }

    out
}

#' @export
#' @rdname h5WriteVlsArray
h5UseVls <- function(x) {
    h5_use_vls(x)
}
