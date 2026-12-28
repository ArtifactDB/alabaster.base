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
    .write_df_hdf5(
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

#' @export
#' @rdname saveDataFrame
setMethod("saveObject", "data.frame", function(x, path, DataFrame.character.vls=NULL, ...) {
    dir.create(path, showWarnings=FALSE)
    rn <- attr(x, "row.names")
    if (is.integer(rn)) {
        rn <- NULL
    }
    .write_df_hdf5(
        x,
        path,
        row.names=rn,
        DataFrame.character.vls=DataFrame.character.vls,
        ...
    )
    saveObjectFile(path, "data_frame", list(data_frame=list(version="1.0")))
})

#' @importFrom rhdf5 h5write h5createGroup h5createFile H5Gopen H5Gclose H5Acreate H5Aclose H5Awrite H5Fopen H5Fclose H5Dopen H5Dclose
.write_df_hdf5 <- function(x, path, row.names, DataFrame.character.vls, ...) {
    subpath <- "basic_columns.h5"
    ofile <- paste0(path, "/", subpath)

    fhandle <- h5CreateFile(ofile)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)
    ghandle <- h5CreateGroup(fhandle, "data_frame")
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    local({
        cn <- colnames(x)
        cnhandle <- h5CreateDataSet(ghandle, "column_names", h5CreateStringTypeFromVector(cn), length(cn))
        on.exit(h5CloseDataSet(cnhandle), add=TRUE, after=FALSE)
        h5WriteDataSet(cnhandle, cn)
    })

    local({
        ahandle <- h5CreateAttribute(ghandle, "row-count", h5CreateIntegerType(32, sign=FALSE), NULL)
        on.exit(h5CloseAttribute(ahandle))
        h5WriteAttribute(ahandle, nrow(x))
    })

    if (!is.null(row.names)) {
        local({
            rnhandle <- h5CreateDataSet(ghandle, "row_names", h5CreateStringTypeFromVector(row.names), length(row.names))
            on.exit(h5CloseDataSet(rnhandle), add=TRUE, after=FALSE)
            h5WriteDataSet(rnhandle, row.names)
        })
    }

    gdhandle <- h5CreateGroup(ghandle, "data")
    on.exit(h5CloseGroup(gdhandle), add=TRUE, after=FALSE)

    collected <- list()
    for (z in seq_len(ncol(x))) {
        col <- x[[z]]
        data.name <- as.character(z - 1L)

        if (is.factor(col)) {
            .write_df_column_factor(gdhandle, data.name, col)

        } else if (.is_datetime(col)) {
            transformed <- .prepare_vector_for_writing_datetime(col)
            .write_df_column_stringlike(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder, format = "date-time")

        } else if (is.Rfc3339(col)) {
            transformed <- .prepare_vector_for_writing_rfc3339(col)
            .write_df_column_stringlike(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder, format = "date-time")

        } else if (is(col, "Date")) {
            transformed <- .prepare_vector_for_writing_date(col)
            .write_df_column_stringlike(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder, format = "date")

        } else if (is.numeric_version(col)) {
            transformed <- .prepare_vector_for_writing_version(col)
            .write_df_column_stringlike(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder)

        } else if (is.atomic(col) && is.null(dim(col))) {
            if (is.character(col)) {
                transformed <- .prepare_vector_for_writing_string(col)
                use.vls <- DataFrame.character.vls
                if (is.null(use.vls)) {
                    use.vls <- h5UseVls(col)
                }
                if (use.vls) {
                    .write_df_column_vls(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder)
                } else {
                    .write_df_column_stringlike(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder)
                }

            } else if (is.logical(col)) {
                transformed <- .prepare_vector_for_writing_boolean(col)
                .write_df_column_numeric(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder, type.name = "boolean", h5type = h5CreateIntegerType(8, TRUE))

            } else if (is.integer(col)) {
                transformed <- .prepare_vector_for_writing_integer(col)
                .write_df_column_numeric(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder, type.name = "integer", h5type = h5CreateIntegerType(32, TRUE))

            } else if (is.double(col)) {
                transformed <- .prepare_vector_for_writing_number(col)
                .write_df_column_numeric(gdhandle, data.name, transformed$x, placeholder = transformed$placeholder, type.name = "number", h5type = h5CreateFloatType(64))

            } else {
                stop("unsupported type '", typeof(col), "' of data frame column")
            }

        } else {
            other.dir <- file.path(path, "other_columns")
            dir.create(other.dir, showWarnings=FALSE)
            tryCatch({
                altSaveObject(
                    x[[z]],
                    file.path(other.dir, data.name),
                    DataFrame.character.vls=DataFrame.character.vls,
                    ...
                )
            }, error = function(e) stop("failed to save column '", colnames(x)[z], "'\n  - ", e$message))
        } 
    }
}

.write_df_column_factor <- function(gdhandle, colname, x) {
    colhandle <- h5CreateGroup(gdhandle, colname)
    on.exit(h5CloseGroup(colhandle), add=TRUE, after=FALSE)

    type.name <- "factor"
    ahandle <- h5CreateAttribute(colhandle, "type", h5CreateStringTypeFromVector(type.name), NULL)
    on.exit(h5CloseAttribute(ahandle), add=TRUE, after=FALSE)
    h5WriteAttribute(ahandle, type.name)

    if (is.ordered(x)) {
        ohandle <- h5CreateAttribute(colhandle, "ordered", h5CreateIntegerType(8, sign=TRUE), NULL)
        on.exit(h5CloseAttribute(ohandle), add=TRUE, after=FALSE)
        h5WriteAttribute(ohandle, 1L)
    }

    .simple_save_codes(colhandle, x, save.names=FALSE)

    levs <- levels(x)
    lhandle <- h5CreateDataSet(colhandle, "levels", h5CreateStringTypeFromVector(levs), length(levs))
    on.exit(h5CloseDataSet(lhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(lhandle, levs)
}

.write_df_column_stringlike <- function(gdhandle, colname, x, placeholder, format = NULL) {
    colhandle <- h5CreateDataSet(gdhandle, colname, h5CreateStringTypeFromVector(x), length(x))
    on.exit(h5CloseDataSet(colhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(colhandle, x)

    type.name <- "string"
    thandle <- h5CreateAttribute(colhandle, "type", h5CreateStringTypeFromVector(type.name), NULL)
    on.exit(h5CloseAttribute(thandle), add=TRUE, after=FALSE)
    h5WriteAttribute(thandle, type.name)

    if (!is.null(format)) {
        fhandle <- h5CreateAttribute(colhandle, "format", h5CreateStringTypeFromVector(format), NULL)
        on.exit(h5CloseAttribute(fhandle), add=TRUE, after=FALSE)
        h5WriteAttribute(fhandle, format)
    }

    if (!is.null(placeholder)) {
        mhandle <- h5CreateAttribute(colhandle, "missing-value-placeholder", h5CreateStringTypeFromVector(placeholder), NULL)
        on.exit(h5CloseAttribute(mhandle), add=TRUE, after=FALSE)
        h5WriteAttribute(mhandle, placeholder)
    }
}

.write_df_column_vls <- function(gdhandle, colname, x, placeholder) {
    colhandle <- h5CreateGroup(gdhandle, colname)
    on.exit(h5CloseGroup(colhandle), add=TRUE, after=FALSE)

    phandle <- h5WriteVlsArray(colhandle, "pointers", "heap", x, return.pointers = TRUE)$pointers
    on.exit(h5CloseDataSet(phandle), add=TRUE, after=FALSE)

    type.name <- "vls"
    thandle <- h5CreateAttribute(colhandle, "type", h5CreateStringTypeFromVector(type.name), NULL)
    on.exit(h5CloseAttribute(thandle), add=TRUE, after=FALSE)
    h5WriteAttribute(thandle, type.name)

    if (!is.null(placeholder)) {
        mhandle <- h5CreateAttribute(phandle, "missing-value-placeholder", h5CreateStringTypeFromVector(placeholder), NULL)
        on.exit(h5CloseAttribute(mhandle), add=TRUE, after=FALSE)
        h5WriteAttribute(mhandle, placeholder)
    }
}

.write_df_column_numeric <- function(gdhandle, colname, x, placeholder, h5type, type.name) {
    colhandle <- h5CreateDataSet(gdhandle, colname, h5type, length(x))
    on.exit(h5CloseDataSet(colhandle), add=TRUE, after=FALSE)
    h5WriteDataSet(colhandle, x)

    thandle <- h5CreateAttribute(colhandle, "type", h5CreateStringTypeFromVector(type.name), NULL)
    on.exit(h5CloseAttribute(thandle), add=TRUE, after=FALSE)
    h5WriteAttribute(thandle, type.name)

    if (!is.null(placeholder)) {
        mhandle <- h5CreateAttribute(colhandle, "missing-value-placeholder", h5type, NULL)
        on.exit(h5CloseAttribute(mhandle), add=TRUE, after=FALSE)
        h5WriteAttribute(mhandle, placeholder)
    }
}
