#' Save atomic vectors to disk
#'
#' Save vectors containing atomic elements (or values that can be cast as such, e.g., dates and times) to an on-disk representation.
#'
#' @param x Any of the atomic vector types, or \link{Date} objects, or time objects, e.g., \link{POSIXct}.
#' @inheritParams saveObject
#' @param character.vls Logical scalar indicating whether to save character vectors in the custom variable length string (VLS) array format.
#' If \code{NULL}, this is determined based on a comparison of the expected storage against a fixed length array.
#' @param ... Further arguments that are ignored.
#' 
#' @return
#' \code{x} is saved inside \code{path}.
#' \code{NULL} is invisibly returned.
#'
#' @author Aaron Lun
#' 
#' @seealso
#' \code{\link{readAtomicVector}}, to read the files back into the session.
#'
#' @examples
#' tmp <- tempfile()
#' dir.create(tmp)
#' saveObject(LETTERS, file.path(tmp, "foo"))
#' saveObject(setNames(runif(26), letters), file.path(tmp, "bar"))
#' list.files(tmp, recursive=TRUE)
#' 
#' @name saveAtomicVector
NULL

.save_numeric_vector <- function(x, path, type.name, dtype, placeholder, names) {
    dir.create(path)
    ofile <- file.path(path, "contents.h5")

    fhandle <- h5CreateFile(ofile)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
    ghandle <- h5CreateGroup(fhandle, "atomic_vector")
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    dhandle <- h5CreateDataSet(ghandle, "values", dtype, length(x))
    on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(dhandle, x)

    if (!is.null(placeholder)) {
        local({
            ahandle <- h5CreateAttribute(dhandle, "missing-value-placeholder", dtype, NULL)
            on.exit(h5CloseAttribute(ahandle), add=TRUE, after=FALSE)
            h5WriteAttribute(ahandle, placeholder)
        })
    }

    local({
        thandle <- h5CreateAttribute(ghandle, "type", h5CreateStringTypeFromVector(type.name), NULL)
        on.exit(h5CloseAttribute(thandle), add=TRUE, after=FALSE)
        h5WriteAttribute(thandle, type.name)
    })

    if (!is.null(names)) {
        local({
            nhandle <- h5CreateDataSet(ghandle, "names", h5CreateStringTypeFromVector(names), length(names))
            on.exit(h5CloseDataSet(nhandle), add=TRUE, after=FALSE)
            h5WriteDataSet(nhandle, names)
        })
    }

    saveObjectFile(path, "atomic_vector", list(atomic_vector=list(version="1.1")))
    invisible(NULL)
}

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "integer", function(x, path, ...) {
    transformed <- .prepare_vector_for_writing_integer(x)
    .save_numeric_vector(
        transformed$x,
        path,
        type.name = "integer", 
        dtype = h5CreateIntegerType(32, TRUE),
        placeholder = transformed$placeholder,
        names = names(x)
    )
})

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "logical", function(x, path, ...) {
    transformed <- .prepare_vector_for_writing_boolean(x)
    .save_numeric_vector(
        transformed$x,
        path,
        type.name = "boolean", 
        dtype = h5CreateIntegerType(8, TRUE),
        placeholder = transformed$placeholder,
        names = names(x)
    )
})

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "numeric", function(x, path, ...) {
    transformed <- .prepare_vector_for_writing_number(x)
    .save_numeric_vector(
        transformed$x,
        path,
        type.name = "number", 
        dtype = h5CreateFloatType(64),
        placeholder = transformed$placeholder,
        names = names(x)
    )
})

########################################

.save_string_vector <- function(x, path, format, placeholder, names, character.vls = FALSE) {
    dir.create(path)
    ofile <- file.path(path, "contents.h5")

    fhandle <- h5CreateFile(ofile)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
    ghandle <- h5CreateGroup(fhandle, "atomic_vector")
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    type.name <- "string"
    dhandle <- NULL
    if (is.null(format) && !isFALSE(character.vls)) {
        if (is.null(character.vls)) {
            character.vls <- h5UseVls(x)
        }
        if (character.vls) {
            handles <- h5WriteVlsArray(ghandle, "pointers", "heap", x, return.pointers = TRUE)
            on.exit(h5CloseDataSet(handles$pointers), add = TRUE, after = FALSE)
            type.name <- "vls"
            dhandle <- handles$pointers
        }
    }

    if (is.null(dhandle)) {
        dhandle <- h5CreateDataSet(ghandle, "values", h5CreateStringTypeFromVector(x), length(x))
        on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
        h5WriteDataSet(dhandle, x)
        missing.attr.handle <- dhandle
    }

    if (!is.null(placeholder)) {
        local({
            ahandle <- h5CreateAttribute(dhandle, "missing-value-placeholder", h5CreateStringTypeFromVector(placeholder), NULL)
            on.exit(h5CloseAttribute(ahandle), add=TRUE, after=FALSE)
            h5WriteAttribute(ahandle, placeholder)
        })
    }

    local({
        thandle <- h5CreateAttribute(ghandle, "type", h5CreateStringTypeFromVector(type.name), NULL)
        on.exit(h5CloseAttribute(thandle), add=TRUE, after=FALSE)
        h5WriteAttribute(thandle, type.name)
    })

    if (!is.null(format)) {
        local({
            fhandle <- h5CreateAttribute(ghandle, "format", h5CreateStringTypeFromVector(format), NULL)
            on.exit(h5CloseAttribute(fhandle), add=TRUE, after=FALSE)
            h5WriteAttribute(fhandle, format)
        })
    }

    if (!is.null(names)) {
        local({
            nhandle <- h5CreateDataSet(ghandle, "names", h5CreateStringTypeFromVector(names), length(names))
            on.exit(h5CloseDataSet(nhandle), add=TRUE, after=FALSE)
            h5WriteDataSet(nhandle, names)
        })
    }

    saveObjectFile(path, "atomic_vector", list(atomic_vector=list(version="1.1")))
    invisible(NULL)
}

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "character", function(x, path, character.vls = FALSE, ...) {
    transformed <- .prepare_vector_for_writing_string(x)
    .save_string_vector(
        transformed$x,
        path,
        format = NULL,
        placeholder = transformed$placeholder,
        names = names(x),
        character.vls = character.vls
    )
})

########################################

setOldClass(c("package_version", "numeric_version"))

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "numeric_version", function(x, path, character.vls = FALSE, ...) {
    transformed <- .prepare_vector_for_writing_version(x)
    .save_string_vector(
        transformed$x,
        path,
        format = NULL,
        placeholder = transformed$placeholder,
        names = names(x),
        character.vls = character.vls
    )
})

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "Date", function(x, path, character.vls = FALSE, ...) {
    transformed <- .prepare_vector_for_writing_date(x)
    .save_string_vector(
        transformed$x,
        path,
        format = "date",
        placeholder = transformed$placeholder,
        names = names(x),
        character.vls = character.vls
    )
})

.save_date_time_vector <- function(x, path, character.vls = FALSE, ...) {
    transformed <- .prepare_vector_for_writing_datetime(x)
    .save_string_vector(
        transformed$x,
        path,
        format = "date-time",
        placeholder = transformed$placeholder,
        names = names(x),
        character.vls = character.vls
    )
}

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "POSIXlt", .save_date_time_vector)

#' @export
#' @rdname saveAtomicVector
setMethod("saveObject", "POSIXct", .save_date_time_vector)
