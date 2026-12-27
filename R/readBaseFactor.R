#' Read a factor from disk
#'
#' Read a base R \link{factor} from its on-disk representation.
#' This is usually not directly called by users, but is instead called by dispatch in \code{\link{readObject}}.
#'
#' @param path String containing a path to a directory, itself created with the \code{\link{saveObject}} method for factors.
#' @param metadata Named list containing metadata for the object, see \code{\link{readObjectFile}} for details.
#' @param ... Further arguments, ignored.
#'
#' @return 
#' The vector described by \code{info}. 
#'
#' @seealso
#' \code{"\link{saveObject,factor-method}"}, for the staging method.
#'
#' @author Aaron Lun
#' 
#' @examples
#' tmp <- tempfile()
#' saveObject(factor(letters[1:10], letters), tmp)
#' readObject(tmp)
#' 
#' @export
readBaseFactor <- function(path, metadata, ...) {
    fpath <- file.path(path, "contents.h5")
    fhandle <- h5OpenFile(fpath)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)

    host <- "string_factor"
    ghandle <- h5OpenGroup(fhandle, host)
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    codes <- .simple_read_codes(ghandle)

    lhandle <- h5OpenDataSet(ghandle, "levels")
    on.exit(h5CloseDataSet(lhandle), add=TRUE, after=FALSE)
    levels <- h5ReadDataSet(lhandle)$value

    ordered <- FALSE
    if (h5AttributeExists(ghandle, "ordered")) {
        ordered <- local({
            ahandle <- h5OpenAttribute(ghandle, "ordered")
            on.exit(h5CloseAttribute(ahandle))
            h5ReadAttribute(ahandle)$values != 0L
        })
    }

    output <- factor(levels[codes], levels=levels, ordered=ordered)

    if (h5ChildExists(ghandle, "names")) {
        local({
            nhandle <- h5OpenDataSet(ghandle, "names")
            on.exit(h5CloseDataSet(nhandle))
            names(output) <- h5ReadDataSet(nhandle)$value
        })
    }
    output 
}

.simple_read_codes <- function(handle, name="codes") {
    chandle <- h5OpenDataSet(handle, name)
    on.exit(h5CloseDataSet(chandle), add=TRUE, after=FALSE)
    codes <- h5ReadDataSet(chandle)$value

    missing.placeholder <- NULL
    if (h5AttributeExists(chandle, "missing-value-placeholder")) {
        missing.placeholder <- local({
            mhandle <- h5OpenAttribute(chandle, "missing-value-placeholder")
            on.exit(h5CloseAttribute(mhandle))
            h5ReadAttribute(mhandle)$value
        })
    }

    codes <- .cast_vector_to_integer(codes, missing.placeholder)
    codes + 1L
}
