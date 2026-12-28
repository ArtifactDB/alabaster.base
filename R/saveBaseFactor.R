#' Save a factor to disk
#'
#' Pretty much as it says, let's save a base R \link{factor} to an on-disk representation.
#'
#' @param x A factor.
#' @inheritParams saveObject
#' @param ... Further arguments that are ignored.
#'
#' @return
#' \code{x} is saved inside \code{path}.
#' \code{NULL} is invisibly returned.
#'
#' @seealso
#' \code{\link{readBaseFactor}}, to read the files back into the session.
#'
#' @author Aaron Lun
#' 
#' @examples
#' tmp <- tempfile()
#' saveObject(factor(1:10, 1:30), tmp)
#' list.files(tmp, recursive=TRUE)
#' 
#' @export
#' @aliases saveObject,factor-method
#' @name saveBaseFactor
setMethod("saveObject", "factor", function(x, path, ...) {
    dir.create(path, showWarnings=FALSE)
    ofile <- file.path(path, "contents.h5")

    fhandle <- h5CreateFile(ofile)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
    ghandle <- h5CreateGroup(fhandle, "string_factor")
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    if (is.ordered(x)) {
        local({
            ahandle <- h5CreateAttribute(ghandle, "ordered", h5CreateIntegerType(8, sign=TRUE), NULL)
            on.exit(h5CloseAttribute(ahandle), add=TRUE, after=FALSE)
            h5WriteAttribute(ahandle, 1L)
        })
    }

    .simple_save_codes(ghandle, x)

    levs <- levels(x)
    lhandle <- h5CreateDataSet(ghandle, "levels", h5CreateStringTypeFromVector(levs), length(levs))
    on.exit(h5CloseDataSet(lhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(lhandle, levs)

    saveObjectFile(path, "string_factor", list(string_factor=list(version="1.0")))
    invisible(NULL)
})

.simple_save_codes <- function(ghandle, x, save.names = TRUE) {
    nlev <- nlevels(x)
    codes <- as.integer(x) - 1L

    missing.placeholder <- NULL
    if (anyNA(codes)) {
        missing.placeholder <- nlev
        codes[is.na(codes)] <- missing.placeholder
    }

    if (nlev < 2^16) {
        dtype <- h5CreateIntegerType(16, sign=FALSE)
    } else if (nlev < 2^32) {
        dtype <- h5CreateIntegerType(32, sign=FALSE)
    } else {
        stop("too many levels to save for a 32-bit unsigned integer")
    }

    dhandle <- h5CreateDataSet(ghandle, "codes", dtype, length(codes))
    on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(dhandle, codes)

    if (!is.null(missing.placeholder)) {
        local({
            ahandle <- h5CreateAttribute(dhandle, "missing-value-placeholder", dtype, NULL)
            on.exit(h5CloseAttribute(ahandle), add=TRUE, after=FALSE)
            h5WriteAttribute(ahandle, missing.placeholder)
        })
    }

    if (save.names && !is.null(names(x))) {
        nms <- names(x)
        local({
            nhandle <- h5CreateDataSet(ghandle, "names", h5CreateStringTypeFromVector(nms), length(nms))
            on.exit(h5CloseDataSet(nhandle), add=TRUE, after=FALSE)
            h5WriteDataSet(nhandle, nms)
        })
    }
}
