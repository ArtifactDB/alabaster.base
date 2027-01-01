#' Save a base list to disk
#' 
#' Save a \link{list} or \link[S4Vectors]{List} to a JSON or HDF5 file, with extra files created for any of the more complex list elements (e.g., DataFrames, arrays). 
#' This uses the \href{https://github.com/ArtifactDB/uzuki2}{uzuki2} specification to ensure that appropriate types are declared.
#'
#' @param x An ordinary R list, named or unnamed.
#' Alternatively, a \link[S4Vectors]{List} to be coerced into a list.
#' @inheritParams saveObject
#' @param list.format String specifying the format in which to save the list.
#' @param list.character.vls Logical scalar indicating whether to save character vectors in the custom variable length string (VLS) array format.
#' If \code{NULL}, this is determined based on a comparison of the expected storage against a fixed length array.
#' Only used if \code{list.format="hdf5"}.
#' @param ... Further arguments, passed to \code{\link{altSaveObject}} for complex child objects.
#' 
#' @return
#' For the \code{saveObject} method, \code{x} is saved inside \code{dir}.
#' \code{NULL} is invisibly returned.
#'
#' For \code{saveBaseListFormat}; if \code{list.format} is missing, a string containing the current format is returned.
#' If \code{list.format} is supplied, it is used to define the current format, and the \emph{previous} format is returned.
#'
#' @section File formats:
#' If \code{list.format="json.gz"} (default), the list is saved to a Gzip-compressed JSON file (the default).
#' This is an easily parsed format with low storage overhead.
#'
#' If \code{list.format="hdf5"}, \code{x} is saved into a HDF5 file instead.
#' This format is most useful for random access and for preserving the precision of numerical data.
#'
#' @section Storing scalars:
#' The \pkg{uzuki2} specification (see \url{https://github.com/ArtifactDB/uzuki2}) allows length-1 vectors to be stored as-is or as a scalar.
#' If a list element is of length 1, \code{saveBaseList} will store it as a scalar on-disk, effectively \dQuote{unboxing} it for languages with a concept of scalars.
#' Users can override this behavior by adding the \link{AsIs} class to the affected list element, which will force storage as a length-1 vector.
#' This reflects the decisions made by \code{\link{readBaseList}} and mimics the behavior of packages like \pkg{jsonlite}.
#'
#' @author Aaron Lun
#'
#' @seealso
#' \url{https://github.com/ArtifactDB/uzuki2} for the specification.
#'
#' \code{\link{readBaseList}}, to read the list back into the R session.
#'
#' @examples
#' library(S4Vectors)
#' ll <- list(A=1, B=LETTERS, C=DataFrame(X=1:5))
#'
#' tmp <- tempfile()
#' saveObject(ll, tmp)
#' list.files(tmp, recursive=TRUE)
#' 
#' @export
#' @name saveBaseList
#' @aliases saveObject,list-method
#' @importFrom jsonlite toJSON
setMethod("saveObject", "list", function(x, path, list.format=saveBaseListFormat(), list.character.vls=NULL, ...) {
    dir.create(path, showWarnings=FALSE)
    dname <- "simple_list"

    env <- new.env()
    env$collected <- list()
    args <- list(list.format=list.format, ...)

    if (list.format == "hdf5") {
        fpath <- file.path(path, "list_contents.h5")
        fhandle <- h5CreateFile(fpath)
        on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)

        ghandle <- h5CreateGroup(fhandle, dname)
        on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

        local({
            uzuki.version <- "1.4"
            ahandle <- h5CreateAttribute(ghandle, "uzuki_version", h5CreateStringTypeFromVector(uzuki.version), NULL)
            on.exit(h5CloseAttribute(ahandle))
            h5WriteAttribute(ahandle, uzuki.version)
        })

        .transform_list_hdf5(x, ghandle, path=path, env=env, extra=args, list.character.vls=list.character.vls)

    } else {
        formatted <- .transform_list_json(x, path=path, env=env, extra=args)
        formatted$version <- "1.2"

        str <- toJSON(formatted, auto_unbox=TRUE, ident=4, null="null", na="null", digits=NA)
        fpath <- file.path(path, "list_contents.json.gz")
        con <- gzfile(fpath, open="wb")
        write(file=con, str)
        close(con)
    }

    saveObjectFile(path, dname, list(simple_list=list(version="1.0", format=list.format)))
    invisible(NULL)
})

#' @export
#' @rdname saveBaseList
setMethod("saveObject", "List", function(x, path, list.format=saveBaseListFormat(), ...) {
    saveObject(as.list(x), path, list.format=list.format, ...)
})

#' @export
#' @rdname saveBaseList
saveBaseListFormat <- (function() {
   mode <- "json.gz"    
   function(list.format) {
       previous <- mode 
       if (missing(list.format)) {
           previous
       } else {
           if (is.null(list.format)) {
               list.format <- "json.gz"
           }
           assign("mode", match.arg(list.format, c("json.gz", "hdf5")), envir=parent.env(environment()))
           invisible(previous)
       }
   }
})()

###################################
######### HDF5 INTERNALS ##########
###################################

.h5_save_uzuki_object <- function(handle, object.name) {
    ahandle <- h5CreateAttribute(handle, "uzuki_object", h5CreateStringTypeFromVector(object.name), NULL)
    on.exit(h5CloseAttribute(ahandle))
    h5WriteAttribute(ahandle, object.name)
}

.h5_save_uzuki_type <- function(handle, type.name) {
    ahandle <- h5CreateAttribute(handle, "uzuki_type", h5CreateStringTypeFromVector(type.name), NULL)
    on.exit(h5CloseAttribute(ahandle))
    h5WriteAttribute(ahandle, type.name)
}

.h5_save_uzuki_list <- function(x, path, handle, env, extra, list.character.vls) {
    .h5_save_uzuki_object(handle, "list")
    dhandle <- h5CreateGroup(handle, "data")
    on.exit(h5CloseGroup(dhandle), add=TRUE, after=FALSE)

    nn <- names(x)
    if (!is.null(nn)) {
        .check_ok_list_names(nn)
        local({
            nhandle <- h5CreateDataSet(handle, "names", h5CreateStringTypeFromVector(nn), length(nn))
            on.exit(h5CloseDataSet(nhandle))
            h5WriteDataSet(nhandle, nn)
        })
    }

    for (i in seq_along(x)) {
        newname <- as.character(i - 1L)
        local({
            gdhandle <- h5CreateGroup(dhandle, newname)
            on.exit(h5CloseGroup(gdhandle))
            tryCatch({
                .transform_list_hdf5(
                    x[[i]],
                    path=path,
                    handle=gdhandle,
                    env=env,
                    extra=extra,
                    list.character.vls=list.character.vls
                )
            }, error=function(e) {
                s <- if (is.null(nn)) i else paste0("'", nn[i], "'")
                stop("failed to save list element ", s, "\n  - ", e$message)
            })
        })
    }
}

.h5_save_uzuki_factor <- function(x, handle) {
    .h5_save_uzuki_object(handle, "vector")
    .h5_save_uzuki_type(handle, "factor")

    codes <- as.integer(x) - 1L
    placeholder <- NULL
    if (anyNA(codes)) {
        placeholder <- -1L
        codes[is.na(codes)] <- placeholder
    }

    dtype <- h5CreateIntegerType(32, TRUE)
    dhandle <- h5CreateDataSet(handle, "data", dtype, length(codes))
    on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(dhandle, codes)

    if (!is.null(placeholder)) {
        local({
            ahandle <- h5CreateAttribute(dhandle, "missing-value-placeholder", dtype, NULL)
            on.exit(h5CloseAttribute(ahandle))
            h5WriteAttribute(ahandle, placeholder)
        })
    }

    local({
        levs <- levels(x)
        lhandle <- h5CreateDataSet(handle, "levels", h5CreateStringTypeFromVector(levs), length(levs))
        on.exit(h5CloseDataSet(lhandle))
        h5WriteDataSet(lhandle, levs)
    })

    if (is.ordered(x)) {
        local({
            ohandle <- h5CreateDataSet(handle, "ordered", h5CreateIntegerType(8), NULL)
            on.exit(h5CloseDataSet(ohandle))
            h5WriteDataSet(ohandle, 1L)
        })
    }

    nn <- names(x)
    if (!is.null(nn)) {
        local({
            nhandle <- h5CreateDataSet(handle, "names", h5CreateStringTypeFromVector(nn), length(nn))
            on.exit(h5CloseDataSet(nhandle))
            h5WriteDataSet(nhandle, nn)
        })
    }
}

.h5_save_uzuki_stringlike_vector <- function(x, handle, scalarize, placeholder, names, format = NULL, list.character.vls = NULL) {
    .h5_save_uzuki_object(handle, "vector")

    dhandle <- NULL
    if (is.null(format)) {
        if (!isFALSE(list.character.vls)) {
            if (is.null(list.character.vls)) {
                list.character.vls <- h5UseVls(x)
            }
            if (list.character.vls) {
                .h5_save_uzuki_type(handle, "vls")
                dhandle <- h5WriteVlsArray(handle, "data", "heap", x, scalar=scalarize, return.pointers = TRUE)$pointers
                on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
            }
        }
    } else {
        local({
            fhandle <- h5CreateDataSet(handle, "format", h5CreateStringTypeFromVector(format), NULL)
            on.exit(h5CloseDataSet(fhandle))
            h5WriteDataSet(fhandle, format)
        })
    }

    if (is.null(dhandle)) {
        .h5_save_uzuki_type(handle, "string")
        xlen <- if (scalarize) NULL else length(x)
        dhandle <- h5CreateDataSet(handle, "data", h5CreateStringTypeFromVector(x), xlen)
        on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
        h5WriteDataSet(dhandle, x)
    }

    if (!is.null(placeholder)) {
        local({
            ahandle <- h5CreateAttribute(dhandle, "missing-value-placeholder", h5CreateStringTypeFromVector(placeholder), NULL)
            on.exit(h5CloseAttribute(ahandle))
            h5WriteAttribute(ahandle, placeholder)
        })
    }

    if (!is.null(names)) {
        local({
            nhandle <- h5CreateDataSet(handle, "names", h5CreateStringTypeFromVector(names), length(names))
            on.exit(h5CloseDataSet(nhandle))
            h5WriteDataSet(nhandle, names)
        })
    }
}

.h5_save_uzuki_nonstring_vector <- function(x, handle, scalarize, names) {
    .h5_save_uzuki_object(handle, "vector")

    if (is.integer(x)) {
        transformed <- .prepare_vector_for_writing_integer(x)
        x <- transformed$x
        placeholder <- transformed$placeholder
        type <- "integer"
        dtype <- h5CreateIntegerType(32, TRUE)

    } else if (is.logical(x)) {
        transformed <- .prepare_vector_for_writing_boolean(x)
        x <- transformed$x
        placeholder <- transformed$placeholder
        type <- "boolean"
        dtype <- h5CreateIntegerType(8, TRUE)

    } else if (is.double(x)) {
        transformed <- .prepare_vector_for_writing_number(x)
        x <- transformed$x
        placeholder <- transformed$placeholder
        type <- "number"
        dtype <- h5CreateFloatType(64)

    } else {
        stop("unsupported type of atomic vector in a list")
    }

    .h5_save_uzuki_type(handle, type)

    xlen <- if (scalarize) NULL else length(x)
    dhandle <- h5CreateDataSet(handle, "data", dtype, xlen)
    on.exit(h5CloseDataSet(dhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(dhandle, x)

    if (!is.null(placeholder)) {
        local({
            ahandle <- h5CreateAttribute(dhandle, "missing-value-placeholder", dtype, NULL)
            on.exit(h5CloseAttribute(ahandle))
            h5WriteAttribute(ahandle, placeholder)
        })
    }

    if (!is.null(names)) {
        local({
            nhandle <- h5CreateDataSet(handle, "names", h5CreateStringTypeFromVector(names), length(names))
            on.exit(h5CloseDataSet(nhandle))
            h5WriteDataSet(nhandle, names)
        })
    }
}

.is_actually_list <- function(x) {
    is.list(x) && !is.data.frame(x) && !is.numeric_version(x) && !is(x, "POSIXlt")
}

.check_if_scalar <- function(x) {
    scalarize <- FALSE
    if (is(x, "AsIs")) {
        leftovers <- setdiff(class(x), "AsIs")
        attr(leftovers, "package") <- attr(class(x), "package")
        class(x) <- leftovers
    } else {
        scalarize <- length(x) == 1L
    }
    list(x = x, scalarize = scalarize)
}

#' @importFrom S4Vectors DataFrame
.transform_list_hdf5 <- function(x, path, handle, env, extra, list.character.vls) {
    if (is.null(x)) {
        .h5_save_uzuki_object(handle, "nothing")
        return(NULL)
    }

    if (.is_actually_list(x)) {
        .h5_save_uzuki_list(x, path, handle, env, extra, list.character.vls)
        return(NULL)
    }

    if (is.null(dim(x))) {
        if (is.factor(x)) {
            .h5_save_uzuki_factor(x, handle)
            return(NULL)

        } else if (is(x, "Date")) {
            check <- .check_if_scalar(x)
            transformed <- .prepare_vector_for_writing_date(check$x)
            .h5_save_uzuki_stringlike_vector(transformed$x, handle, check$scalarize, transformed$placeholder, format = "date", names = names(x))
            return(NULL)

        } else if (.is_datetime(x)) {
            check <- .check_if_scalar(x)
            transformed <- .prepare_vector_for_writing_datetime(check$x)
            .h5_save_uzuki_stringlike_vector(transformed$x, handle, check$scalarize, transformed$placeholder, format = "date-time", names = names(x))
            return(NULL)

        } else if (is.Rfc3339(x)) {
            check <- .check_if_scalar(x)
            transformed <- .prepare_vector_for_writing_rfc3339(check$x)
            .h5_save_uzuki_stringlike_vector(transformed$x, handle, check$scalarize, transformed$placeholder, format = "date-time", names = names(x))
            return(NULL)

        } else if (is.character(x)) {
            check <- .check_if_scalar(x)
            transformed <- .prepare_vector_for_writing_string(check$x)
            .h5_save_uzuki_stringlike_vector(transformed$x, handle, check$scalarize, transformed$placeholder, list.character.vls = list.character.vls, names = names(x)) 
            return(NULL)

        } else if (is.numeric_version(x)) {
            check <- .check_if_scalar(x)
            transformed <- .prepare_vector_for_writing_version(check$x)
            .h5_save_uzuki_stringlike_vector(transformed$x, handle, check$scalarize, transformed$placeholder, list.character.vls = list.character.vls, names = names(x)) 
            return(NULL)

        } else if (is.atomic(x)) {
            check <- .check_if_scalar(x)
            .h5_save_uzuki_nonstring_vector(check$x, handle, check$scalarize, names = names(x))
            return(NULL)
        }
    }

    # External object fallback.
    .h5_save_uzuki_object(handle, "external")
    ihandle <- h5CreateDataSet(handle, "index", h5CreateIntegerType(32, TRUE), NULL)
    on.exit(h5CloseDataSet(ihandle), add=TRUE, after=FALSE)
    n <- length(env$collected)
    h5WriteDataSet(ihandle, n)

    if (is.data.frame(x)) {
        x <- DataFrame(x, check.names=FALSE)
    }
    tryCatch({
        other.dir <- file.path(path, "other_contents")
        dir.create(other.dir, showWarnings=FALSE)
        do.call(altSaveObject, c(list(x, file.path(other.dir, n)), extra))
        env$collected[[n + 1L]] <- TRUE
    }, error=function(e) {
        stop("failed to save '", class(x)[1], "' entry inside a list\n  - ", e$message)
    }) 
}

.check_ok_list_names <- function(nn) {
    empty <- nn == ""
    if (any(empty)) {
        stop("names of named lists must be non-empty (see element ", which(empty)[1], ")")
    } else if (fail <- anyDuplicated(nn)) {
        stop("names of named lists must be unique (multiple instances of '", nn[fail], "')")
    }
}

###################################
######### JSON INTERNALS ##########
###################################

.add_json_names <- function(formatted, names) {
    if (!is.null(names)) {
        formatted$names <- I(names)
    }
    formatted
}

.transform_stringlike_vector_json <- function(x, scalarize, format = NULL, names = NULL) {
    formatted <- list(type="string", values = x)
    if (!scalarize) {
        formatted$values <- I(formatted$values)
    }
    if (!is.null(format)) {
        formatted$format <- format
    }
    .add_json_names(formatted, names)
}

.transform_list_json <- function(x, path, env, extra) {
    if (is.null(x)) {
        return(list(type="nothing"))
    }

    if (.is_actually_list(x)) {
        formatted <- list(type="list")

        nn <- names(x)
        if (!is.null(nn)) {
            .check_ok_list_names(nn)
            formatted$names <- I(nn)
        }

        values <- vector("list", length(x))
        for (i in seq_along(x)) {
            values[[i]] <- tryCatch({
                .transform_list_json(x[[i]], path=path, env=env, extra=extra)
            }, error=function(e) {
                s <- if (is.null(nn)) i else paste0("'", nn[i], "'")
                stop("failed to save list element ", s, "\n  - ", e$message)
            })
        }

        formatted$values <- values
        return(formatted)
    }

    if (is.null(dim(x))) {
        if (is.factor(x)) {
            formatted <- list(
                type="factor",
                levels=I(levels(x)),
                values=I(as.integer(x) - 1L)
            )
            if (is.ordered(x)) {
                formatted$ordered <- TRUE
            }
            formatted <- .add_json_names(formatted, names(x))
            return(formatted)

        } else if (is(x, "Date")) {
            check <- .check_if_scalar(x)
            return(.transform_stringlike_vector_json(.sanitize_date(check$x), check$scalarize, format = "date", names = names(x)))

        } else if (.is_datetime(x)) {
            check <- .check_if_scalar(x)
            return(.transform_stringlike_vector_json(.sanitize_datetime(check$x), check$scalarize, format = "date-time", names = names(x)))

        } else if (is.Rfc3339(x)) {
            check <- .check_if_scalar(x)
            return(.transform_stringlike_vector_json(as.character(check$x), check$scalarize, format = "date-time", names = names(x)))

        } else if (is.numeric_version(x)) {
            check <- .check_if_scalar(x)
            return(.transform_stringlike_vector_json(as.character(check$x), check$scalarize, names = names(x)))

        } else if (is.character(x)) {
            check <- .check_if_scalar(x)
            return(.transform_stringlike_vector_json(check$x, check$scalarize, names = names(x)))

        } else if (is.double(x)) {
            # Any AsIs wrapper on x is automatically propagated, unless we have to inject special values.
            formatted <- list(type = "number", values = x)
            if (!all(is.finite(x))) {
                nan <- is.nan(x)
                inf <- is.infinite(x)
                pos <- x > 0

                alt <- as.list(x)
                if (any(nan)) {
                    alt[nan] <- list("NaN")
                }
                if (any(inf)) {
                    alt[inf & pos] <- list("Inf")
                    alt[inf & !pos] <- list("-Inf")
                }
                if (length(x) == 1L) {
                    alt <- alt[[1]] # use [[1]] to unlist any potential list.
                    if (is(x, "AsIs")) {
                        alt <- I(alt)
                    }
                }
                formatted$values <- alt
            }
            return(.add_json_names(formatted, names(x)))

       } else if (is.integer(x)) {
            # Any AsIs wrapper on x is automatically propagated.
            formatted <- list(type = "integer", values = x)
            return(.add_json_names(formatted, names(x)))

       } else if (is.logical(x)) {
            # Any AsIs wrapper on x is automatically propagated.
            formatted <- list(type = "boolean", values = x)
            return(.add_json_names(formatted, names(x)))
       }
    }

    # External object fallback.
    n <- length(env$collected)
    formatted <- list(
        type="external",
        index=n
    )

    if (is.data.frame(x)) {
        x <- DataFrame(x, check.names=FALSE)
    }
    tryCatch({
        other.dir <- file.path(path, "other_contents")
        dir.create(other.dir, showWarnings=FALSE)
        do.call(altSaveObject, c(list(x, file.path(other.dir, n)), extra))
        env$collected[[n + 1L]] <- TRUE
    }, error=function(e) {
        stop("failed to save '", class(x)[1], "' entry inside a list\n  - ", e$message)
    }) 

    return(formatted)
}
