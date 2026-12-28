#' Read a DataFrame from disk
#'
#' Read a \link[S4Vectors]{DFrame} from its on-disk representation.
#' This is usually not directly called by users, but is instead called by dispatch in \code{\link{readObject}}.
#'
#' @param path String containing a path to the directory, itself created with \code{\link{saveObject}} method for \link[S4Vectors]{DFrame}s.
#' @param metadata Named list containing metadata for the object, see \code{\link{readObjectFile}} for details.
#' @param ... Further arguments, passed to \code{\link{altLoadObject}} for complex nested columns.
#'
#' @return The \link[S4Vectors]{DFrame} represented by \code{path}.
#'
#' @seealso
#' \code{"\link{saveObject,DataFrame-method}"}, for the staging method.
#'
#' @author Aaron Lun
#'
#' @examples
#' library(S4Vectors)
#' df <- DataFrame(A=1:10, B=LETTERS[1:10])
#'
#' tmp <- tempfile()
#' saveObject(df, tmp)
#' readObject(tmp)
#'
#' @export
#' @importFrom S4Vectors DataFrame make_zero_col_DFrame
readDataFrame <- function(path, metadata, ...) {
    fpath <- file.path(path, "basic_columns.h5")
    fhandle <- h5OpenFile(fpath)
    on.exit(h5CloseFile(fhandle), add=TRUE, after=FALSE)

    host <- "data_frame"
    ghandle <- h5OpenGroup(fhandle, host)
    on.exit(h5CloseGroup(ghandle), add=TRUE, after=FALSE)

    nrows <- local({
        ahandle <- h5OpenAttribute(ghandle, "row-count")
        on.exit(h5CloseAttribute(ahandle))
        h5ReadAttribute(ahandle)$value
    })

    colnames <- local({
        cnhandle <- h5OpenDataSet(ghandle, "column_names")
        on.exit(h5CloseDataSet(cnhandle))
        h5ReadDataSet(cnhandle)$value
    })

    rownames <- NULL
    if (h5ChildExists(ghandle, "row_names")) {
        rownames <- local({
            rnhandle <- h5OpenDataSet(ghandle, "row_names")
            on.exit(h5CloseDataSet(rnhandle))
            h5ReadDataSet(rnhandle)$value
        })
    }

    gdhandle <- h5OpenGroup(ghandle, "data")
    on.exit(h5CloseGroup(gdhandle), add=TRUE, after=FALSE)

    columns <- vector("list", length(colnames))
    for (col in seq_along(colnames)) {
        expected <- as.character(col - 1L)
        status <- h5ChildExists(gdhandle, expected, report.type = TRUE)
        if (is.null(status)) {
            columns[[col]] <- S4Vectors::I(altReadObject(file.path(path, "other_columns", expected), ...))
        } else if (status == "group") {
            columns[[col]] <- .load_df_column_from_group(gdhandle, expected)
        } else if (status == "dataset") {
            columns[[col]] <- .load_df_column_from_dataset(gdhandle, expected)
        } else {
            stop("unknown HDF5 object type for column ", expected)
        }
    }

    names(columns) <- colnames
    if (length(columns) || !is.null(rownames)) {
        output <- DataFrame(columns, check.names=FALSE, row.names=rownames)
    } else {
        output <- make_zero_col_DFrame(nrow=nrows)
    }

    readMetadata(
        output,
        metadata.path=file.path(path, "other_annotations"),
        mcols.path=file.path(path, "column_annotations"),
        ...
    )
}

.load_df_column_from_group <- function(gdhandle, expected) {
    colhandle <- h5OpenGroup(gdhandle, expected)
    on.exit(h5CloseGroup(colhandle), add=TRUE, after=FALSE)

    type <- local({
        thandle <- h5OpenAttribute(colhandle, "type")
        on.exit(h5CloseAttribute(thandle))
        h5ReadAttribute(thandle)$value
    })

    if (type == "factor") {
        lhandle <- h5OpenDataSet(colhandle, "levels")
        on.exit(h5CloseDataSet(lhandle), add=TRUE, after=FALSE)
        levels <- h5ReadDataSet(lhandle)$value

        is.ordered <- FALSE
        if (h5AttributeExists(colhandle, "ordered")) {
            is.ordered <- local({
                ohandle <- h5OpenAttribute(colhandle, "ordered")
                on.exit(h5CloseAttribute(ohandle))
                h5ReadAttribute(ohandle)$value != 0
            })
        }

        codes <- .simple_read_codes(colhandle)
        factor(levels[codes], levels=levels, ordered=is.ordered)

    } else if (type == "vls") {
        phandle <- h5OpenDataSet(colhandle, "pointers")
        on.exit(h5CloseDataSet(phandle), add=TRUE, after=FALSE)
        hhandle <- h5OpenDataSet(colhandle, "heap")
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

        contents

    } else {
        stop("unsupported type '", type, "' for a HDF5 group in column ", expected)
    }
}

.load_df_column_from_dataset <- function(gdhandle, expected) {
    colhandle <- h5OpenDataSet(gdhandle, expected)
    on.exit(h5CloseDataSet(colhandle), add=TRUE, after=FALSE)
    contents <- h5ReadDataSet(colhandle)$value

    missing.placeholder <- NULL
    if (h5AttributeExists(colhandle, "missing-value-placeholder")) {
        missing.placeholder <- local({
            mhandle <- h5OpenAttribute(colhandle, "missing-value-placeholder")
            on.exit(h5CloseAttribute(mhandle))
            h5ReadAttribute(mhandle)$value
        })
    }

    type <- local({
        thandle <- h5OpenAttribute(colhandle, "type")
        on.exit(h5CloseAttribute(thandle))
        h5ReadAttribute(thandle)$value
    })

    if (type == "integer") {
        .cast_vector_to_integer(contents, missing.placeholder)
    } else if (type == "boolean") {
        .cast_vector_to_boolean(contents, missing.placeholder)
    } else if (type == "number") {
        .cast_vector_to_number(contents, missing.placeholder)
    } else if (type == "string") {
        format <- NULL
        if (h5AttributeExists(colhandle, "format")) {
            format <- local({
                ahandle <- h5OpenAttribute(colhandle, "format")
                on.exit(h5CloseAttribute(ahandle))
                h5ReadAttribute(ahandle)$value
            })
        }
        .cast_vector_to_string(contents, missing.placeholder, format)
    }
}
