#' Create a HDF5 DataSet
#'
#' Create a new DataSet in a HDF5 Group. 
#'
#' @param handle External pointer to a HDF5 Group with write permissions. 
#' @param name String containing the name of the DataSet.
#' @param type List specifying the HDF5 type of the new DataSet,
#' see \code{\link{h5CreateStringType}} and related functions.
#' @param dims Numeric vector of dimension extents.
#' An empty vector or \code{NULL} indicates that the new attribute is a scalar.
#' @param compress Integer specifying the DEFLATE compression level.
#' Larger values increase compression efficiency at the cost of extra compute.
#' If set to zero, no compression is performed.
#' @param chunk.dims Numeric vector of chunk dimension extents.
#' This should be of the same length as \code{dims}.
#' Ignored if \code{compress = 0} or any entry of \code{dims} is zero.
#'
#' @details
#' \code{dims} and \code{chunk.dims} are interpreted using HDF5's ordering of dimensions, i.e., the last dimension is the fastest-changing.
#' This differs from R's interpretation where the first dimension is the fastest-changing.
#' When saving an R array \code{value} with 2 or more dimensions, callers should either set \code{dims} to \code{rev(dims(value))} or transpose \code{value} in \code{\link{h5WriteDataSet}}.
#'
#' @return External pointer to a HDF5 DataSet.
#'
#' @author Aaron Lun
#'
#' @examples
#' tmp <- tempfile(fileext = ".h5")
#' fhandle <- h5CreateFile(tmp)
#' h5CreateDataSet(
#'     fhandle,
#'     "bar",
#'     type = h5CreateIntegerType(bits = 32, sign = TRUE),
#'     dims = c(10, 20, 5) 
#' )
#' h5CloseGroup(fhandle)
#'
#' @export
h5CreateDataSet <- function(handle, name, type, dims, compress = 6, chunk.dims = NULL) {
    stopifnot("group" %in% attr(handle, "type"))

    if (is.null(chunk.dims) && length(dims)) {
        chunk.dims <- default_chunk_dims(dims)
    }

    ptr <- h5_create_dataset(
        handle,
        name,
        raw_type = type,
        raw_dim = as.numeric(dims),
        compress = compress,
        raw_chunks = as.numeric(chunk.dims),
        is_vlen_str = (type[[1]] == "string" && type[[2]] == 0L)
    )

    attr(ptr, "type") <- "dataset"
    ptr
}

# Default to ~10000 elements in each chunk.
default_chunk_dims <- function(dims, chunk.size = 10000) {
    scale <- (10000 / prod(dims)) ^ (1 / length(dims))
    ceiling(dims * scale)
}
