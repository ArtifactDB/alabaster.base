#' Stage a DataFrameFactor object
#'
#' Stage a \link[S4Vectors]{DataFrameFactor} object, a generalization of the base factor where each level is a row of a \link[S4Vectors]{DataFrame}.
#'
#' @param x A \link[S4Vectors]{DataFrameFactor} object.
#' @inheritParams saveObject 
#' @param ... Further arguments, to pass to internal \code{\link{altSaveObject}} calls.
#'
#' @return 
#' \code{x} is saved to an on-disk representation inside \code{path}.
#' 
#' @author Aaron Lun
#' @examples
#' library(S4Vectors)
#' df <- DataFrame(X=LETTERS[1:5], Y=1:5)
#' out <- DataFrameFactor(df[sample(5, 100, replace=TRUE),,drop=FALSE])
#' 
#' tmp <- tempfile()
#' saveObject(out, tmp)
#' list.files(tmp, recursive=TRUE)
#'
#' @export
#' @rdname saveDataFrameFactor
setMethod("saveObject", "DataFrameFactor", function(x, path, ...) {
    dir.create(path)
    ofile <- file.path(path, "contents.h5")

    fhandle <- H5Fcreate(ofile, "H5F_ACC_TRUNC")
    on.exit(H5Fclose(fhandle), add=TRUE, after=FALSE)
    ghandle <- H5Gcreate(fhandle, "data_frame_factor")
    on.exit(H5Gclose(ghandle), add=TRUE, after=FALSE)

    .simple_save_codes(ghandle, x)
    stuff <- levels(x)
    altSaveObject(stuff, file.path(path, "levels"), ...)

    saveMetadata(x, 
        mcols.path=file.path(path, "element_annotations"),
        metadata.path=file.path(path, "other_annotations"),
        ...
    )

    saveObjectFile(path, "data_frame_factor", list(data_frame_factor=list(version="1.0")))
})

.anyDuplicated_fallback <- function(path, ...) {
    anyDuplicated(readObject(path, ...))
}
