#' Read an atomic vector from disk
#'
#' Read a vector consisting of atomic elements from its on-disk representation.
#' This is usually not directly called by users, but is instead called by dispatch in \code{\link{readObject}}.
#'
#' @param path Path to a directory created with any of the vector methods for \code{\link{saveObject}}.
#' @param metadata Named list containing metadata for the object, see \code{\link{readObjectFile}} for details.
#' @param ... Further arguments, ignored.
#'
#' @return 
#' The vector described by \code{info}.
#'
#' @seealso
#' \code{"\link{saveObject,integer-method}"}, for one of the staging methods.
#'
#' @author Aaron Lun
#' 
#' @examples
#' tmp <- tempfile()
#' saveObject(setNames(runif(26), letters), tmp)
#' readObject(tmp)
#' 
#' @export
readAtomicVector <- function(path, metadata, ...) {
    fpath <- file.path(path, "contents.h5")
    fhandle <- h5OpenFile(fpath)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)

    host <- "atomic_vector"
    ghandle <- h5OpenGroup(fhandle, host)
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    expected.type <- local({
        ahandle <- h5OpenAttribute(ghandle, "type")
        on.exit(h5CloseAttribute(ahandle))
        h5ReadAttribute(ahandle)$value
    })

    if (expected.type == "vls") {
        phandle <- h5OpenDataSet(ghandle, "pointers")
        on.exit(h5CloseDataSet(phandle), add=TRUE, after=FALSE)
        hhandle <- h5OpenDataSet(ghandle, "heap")
        on.exit(h5CloseDataSet(hhandle), add=TRUE, after=FALSE)
        contents <- h5ReadVlsArray(phandle, hhandle)$value

        if (h5AttributeExists(phandle, "missing-value-placeholder")) {
            placeholder <- local({
                mhandle <- h5OpenAttribute(phandle, "missing-value-placeholder")
                on.exit(h5CloseAttribute(mhandle))
                h5ReadAttribute(mhandle)$value
            })
            contents[contents == placeholder] <- NA_character_
        }

    } else {
        vhandle <- h5OpenDataSet(ghandle, "values")
        on.exit(h5CloseDataSet(vhandle), add=TRUE, after=FALSE)
        contents <- h5ReadDataSet(vhandle)$value

        missing.placeholder <- NULL
        if (h5AttributeExists(vhandle, "missing-value-placeholder")) {
            missing.placeholder <- local({
                mhandle <- h5OpenAttribute(ghandle, "missing-value-placeholder")
                on.exit(h5CloseAttribute(mhandle))
                h5ReadAttribute(mhandle)$value
            })
        }

        if (expected.type == "string") {
            format <- NULL
            if (h5AttributeExists(ghandle, "format")) {
                format <- local({
                    ahandle <- h5OpenAttribute(ghandle, "format")
                    on.exit(h5CloseAttribute(ahandle))
                    h5ReadAttribute(ahandle)$value
                })
            }
            contents <- .cast_vector_to_string(contents, missing.placeholder=missing.placeholder, format=format)
        } else if (expected.type == "integer") {
            contents <- .cast_vector_to_integer(contents, missing.placeholder=missing.placeholder)
        } else if (expected.type == "boolean") {
            contents <- .cast_vector_to_boolean(contents, missing.placeholder=missing.placeholder)
        } else if (expected.type == "number") {
            contents <- .cast_vector_to_number(contents, missing.placeholder=missing.placeholder)
        } else {
            stop("unsupported type '", expected.type, "'")
        }
    }

    if (h5ChildExists(ghandle, "names")) {
        nhandle <- h5OpenDataSet(ghandle, "names")
        on.exit(h5CloseDataSet(nhandle), add=TRUE, after=FALSE)
        names(contents) <- h5ReadDataSet(nhandle)$value
    }

    contents
}
