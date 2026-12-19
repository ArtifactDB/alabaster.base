#' Save a DataFrame to disk
#'
#' Stage a DataFrame by saving it to a HDF5 file.
#'
#' @param x A \link[S4Vectors]{DataFrame} or data.frame.
#' @inheritParams saveObject
#' @param DataFrame.character.vls Logical scalar indicating whether to save character vectors in the custom variable length string (VLS) array format.
#' If \code{NULL}, this is determined based on a comparison of the expected storage against a fixed length array.
#'
#' @return
#' A named list containing the metadata for \code{x}.
#' \code{x} itself is written to a HDF5 file inside \code{path}.
#' Additional files may also be created inside \code{path} and referenced from the metadata.
#'
#' @details
#' This method creates a \code{basic_columns.h5} file that contains columns for atomic vectors, factors, dates and date-times.
#' Dates and date-times are converted to character vectors and saved as such inside the file.
#' Factors are saved as a HDF5 group with both the codes and the levels as separate datasets.
#'
#' Any non-atomic columns are saved to a \code{other_columns} subdirectory inside \code{path} via \code{\link{saveObject}},
#' named after its zero-based positional index within \code{x}.
#'
#' If \code{\link[S4Vectors]{metadata}} or \code{\link[S4Vectors]{mcols}} are present, 
#' they are saved to the \code{other_annotations} and \code{column_annotations} subdirectories, respectively, via \code{\link{saveObject}}.
#'
#' In the on-disk representation, no distinction is made between \link[S4Vectors]{DataFrame} and data.frame instances of \code{x}.
#' Calling \code{readDataFrame} will always produce a \link[S4Vectors]{DFrame} regardless of the class of \code{x}.
#'
#' @author Aaron Lun
#'
#' @examples
#' library(S4Vectors)
#' df <- DataFrame(A=1:10, B=LETTERS[1:10])
#'
#' tmp <- tempfile()
#' saveObject(df, tmp)
#' list.files(tmp, recursive=TRUE)
#' 
#' @export 
#' @importFrom S4Vectors DataFrame
#' @rdname saveDataFrame
setMethod("saveObject", "DataFrame", function(x, path, DataFrame.character.vls=NULL, ...) {
    dir.create(path, showWarnings=FALSE)
    .write_hdf5_new(
        x,
        path,
        row.names=rownames(x),
        DataFrame.character.vls=DataFrame.character.vls,
        ...
    )
    saveMetadata(
        x,
        metadata.path=file.path(path, "other_annotations"),
        mcols.path=file.path(path, "column_annotations"),
        ...
    )
    saveObjectFile(path, "data_frame", list(data_frame=list(version="1.1")))
})

#' @importFrom rhdf5 h5write h5createGroup h5createFile H5Gopen H5Gclose H5Acreate H5Aclose H5Awrite H5Fopen H5Fclose H5Dopen H5Dclose
.write_hdf5_new <- function(x, path, row.names, DataFrame.character.vls, ...) {
    subpath <- "basic_columns.h5"
    ofile <- paste0(path, "/", subpath)

    fhandle <- H5Fcreate(ofile, "H5F_ACC_TRUNC")
    on.exit(.H5Fclose_null(fhandle), add=TRUE, after=FALSE)
    ghandle <- H5Gcreate(fhandle, "data_frame")
    on.exit(.H5Gclose_null(ghandle), add=TRUE, after=FALSE)
    h5_write_attribute(ghandle, "row-count", nrow(x), scalar=TRUE, type="H5T_NATIVE_UINT32")

    gdhandle <- H5Gcreate(ghandle, "data")
    on.exit(.H5Gclose_null(gdhandle), add=TRUE, after=FALSE)

    collected <- list()
    for (z in seq_len(ncol(x))) {
        col <- x[[z]]
        data.name <- as.character(z - 1L)
        is.other <- FALSE
        sanitized <- NULL
        coltype <- NULL
        colformat <- NULL

        if (is.factor(col)) {
            # Wrapping in a function to get the on.exits to fire.
            (function() {
                colhandle <- H5Gcreate(gdhandle, data.name)
                on.exit(H5Gclose(colhandle), add=TRUE, after=FALSE)
                h5_write_attribute(colhandle, "type", "factor", scalar=TRUE)
                if (is.ordered(col)) {
                    h5_write_attribute(colhandle, "ordered", 1L, scalar=TRUE)
                }
                .simple_save_codes(colhandle, col, save.names=FALSE)
                h5_write_vector(colhandle, "levels", levels(col))
            })()

        } else if (.is_datetime(col)) {
            coltype <- "string"
            colformat <- "date-time"
            sanitized <- as.character(as.Rfc3339(col))

        } else if (is.numeric_version(col)) {
            coltype <- "string"
            colformat <- NULL
            sanitized <- as.character(col)

        } else if (is(col, "Date")) {
            coltype <- "string"
            colformat <- "date"
            sanitized <- .sanitize_date(col)

        } else if (is.atomic(col)) {
            if (!is.null(dim(col))) {
                is.other <- TRUE
            } else {
                coerced <- .remap_atomic_type(col)
                coltype <- coerced$type
                sanitized <- coerced$values
            }

        } else {
            is.other <- TRUE
        }

        if (is.other) {
            other.dir <- file.path(path, "other_columns")
            dir.create(other.dir, showWarnings=FALSE)
            tryCatch({
                altSaveObject(x[[z]], file.path(other.dir, data.name), DataFrame.character.vls=DataFrame.character.vls, ...)
            }, error = function(e) stop("failed to save column '", colnames(x)[z], "'\n  - ", e$message))

        } else if (!is.null(sanitized)) {
            transformed <- transformVectorForHdf5(sanitized)
            current <- transformed$transformed
            missing.placeholder <- transformed$placeholder

            saved.vls <- FALSE
            if (coltype == "string" && is.null(colformat) && !isFALSE(DataFrame.character.vls)) {
                use.vls <- DataFrame.character.vls
                if (is.null(use.vls)) {
                    use.vls <- h5_use_vls(current)
                }
                if (use.vls) {
                    vhandle <- H5Gcreate(gdhandle, data.name)
                    H5Gclose(vhandle)

                    # Need to do this tedious song and dance to get an exclusive file handle.
                    gdhandle <- .H5Gclose_null(gdhandle)
                    ghandle <- .H5Gclose_null(ghandle)
                    fhandle <- .H5Fclose_null(fhandle)

                    h5_write_vls_array(ofile, paste0("data_frame/data/", data.name), "pointers", "heap", current)
                    saved.vls <- TRUE

                    # Reopening this for downstream operations.
                    fhandle <- H5Fopen(ofile, "H5F_ACC_RDWR")
                    ghandle <- H5Gopen(fhandle, "data_frame")
                    gdhandle <- H5Gopen(ghandle, "data")

                    # Wrapping in a function to get the on.exits to fire.
                    (function() {
                        vhandle <- H5Gopen(gdhandle, data.name)
                        on.exit(H5Gclose(vhandle), add=TRUE, after=FALSE)
                        h5_write_attribute(vhandle, "type", "vls", scalar=TRUE)
                        dhandle <- H5Dopen(vhandle, "pointers")
                        on.exit(H5Dclose(dhandle), add=TRUE, after=FALSE)
                        if (!is.null(missing.placeholder)) {
                            h5_write_attribute(dhandle, missingPlaceholderName, missing.placeholder, scalar=TRUE)
                        }
                    })()
                }
            }

            if (!saved.vls) {
                # Wrapping in a function to get the on.exits to fire.
                (function() {
                    dhandle <- h5_write_vector(gdhandle, data.name, current, emit=TRUE)
                    on.exit(H5Dclose(dhandle), add=TRUE, after=FALSE)
                    if (!is.null(missing.placeholder)) {
                        h5_write_attribute(dhandle, missingPlaceholderName, missing.placeholder, scalar=TRUE)
                    }
                    h5_write_attribute(dhandle, "type", coltype, scalar=TRUE)
                    if (!is.null(colformat)) {
                        h5_write_attribute(dhandle, "format", colformat, scalar=TRUE)
                    }
                })()
            }
        }
    }

    h5_write_vector(ghandle, "column_names", colnames(x))
    if (!is.null(row.names)) {
        h5_write_vector(ghandle, "row_names", row.names)
    }
}

#' @export
#' @rdname saveDataFrame
setMethod("saveObject", "data.frame", function(x, path, DataFrame.character.vls=NULL, ...) {
    dir.create(path, showWarnings=FALSE)
    rn <- attr(x, "row.names")
    if (is.integer(rn)) {
        rn <- NULL
    }
    .write_hdf5_new(x, path, row.names=rn, DataFrame.character.vls=DataFrame.character.vls, ...)
    saveObjectFile(path, "data_frame", list(data_frame=list(version="1.0")))
})
