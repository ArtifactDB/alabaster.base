#' Save R-level metadata to disk
#'
#' Save \code{\link[S4Vectors]{metadata}} and \code{\link[S4Vectors]{mcols}} for \link[S4Vectors]{Annotated} or \link[S4Vectors]{Vector} objects, respectively, to disk.
#' These are typically used inside \code{\link{saveObject}} methods for concrete subclasses.
#'
#' @param x A \link[S4Vectors]{Vector} or \link[S4Vectors]{Annotated} object.
#' @param metadata.path String containing the path in which to save the \code{metadata}.
#' If \code{NULL}, no \code{\link[S4Vectors]{metadata}} is saved.
#' @param mcols.path String containing the path in which to save the \code{mcols}.
#' If \code{NULL}, no \code{\link[S4Vectors]{mcols}} is saved.
#' @param ... Further arguments to be passed to \code{\link{altSaveObject}}.
#'
#' @author Aaron Lun
#'
#' @return 
#' The metadata for \code{x} is saved to \code{metadata.path}, and similarly for the \code{mcols}.
#'
#' @details
#' If \code{mcols(x)} has no columns, nothing is saved by \code{saveMcols}.
#' Similarly, if \code{metadata(x)} is an empty list, nothing is saved by \code{saveMetadata}.
#' This avoids creating unnecessary files with no meaningful content.
#'
#' If \code{mcols(x)} has non-\code{NULL} row names, these are removed prior to staging.
#' These names are usually redundant with the names associated with elements of \code{x} itself.
#'
#' @seealso
#' \code{\link{readMetadata}}, which restores metadata to the object.
#' 
#' @export
#' @importFrom S4Vectors metadata mcols
saveMetadata <- function(x, metadata.path, mcols.path, ...) {
    if (!is.null(metadata.path)) {
        mm <- metadata(x)
        if (!is.null(mm) && length(mm)) {
            tryCatch({
                altSaveObject(mm, metadata.path, ...)
            }, error=function(e) stop("failed to save 'metadata(<", class(x)[1], ">)'\n  - ", e$message))
        }
    }

    if (!is.null(mcols.path)) {
        mc <- mcols(x, use.names=FALSE)
        if (!is.null(mc) && ncol(mc)) {
            rownames(mc) <- NULL # stripping out unnecessary row names, just in case (though S4Vectors::mcols<- already strips them).
            output <- tryCatch({
                altSaveObject(mc, mcols.path, ...)
            }, error=function(e) stop("failed to save 'mcols(<", class(x)[1], ">)'\n  - ", e$message))
        }
    }
}
