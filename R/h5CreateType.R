#' Specify a HDF5 data type
#'
#' Create a specification for a HDF5 data type,
#' to be used in functions like \code{\link{h5CreateDataSet}} and \code{\link{h5CreateAttribute}}.
#'
#' @param length Positive integer specifying the maximum length of a fixed-length string.
#' Alternatively zero or \code{NULL}, in which case a variable-length string type is created.
#' @param encoding String specifying the encoding of the string.
#' @param bits Integer specifying the number of bits in the integer or floating-point number.
#' For \code{h5CreateIntegerType}, this should be one of 8, 16, 32 or 64.
#' For \code{h5CreateFloatType}, this should be one of 32 or 64.
#' @param sign Boolean specifying whether the integer is signed.
#'
#' @return List containing information about the HDF5 data type.
#'
#' @author Aaron Lun
#' @examples
#' h5CreateStringType(10)
#' h5CreateIntegerType(8, TRUE)
#' h5CreateFloatType(64)
#' 
#' @name createType
#' @export
h5CreateStringType <- function(length = NULL, encoding = c("UTF-8", "ASCII")) {
    if (is.null(length)) {
        length <- 0L
    }
    list(type = "string", length = as.integer(length), encoding = match.arg(encoding))
}

#' @export
#' @rdname createType
h5CreateIntegerType <- function(bits = 32L, sign = TRUE) {
    stopifnot(bits %in% c(8L, 16L, 32L, 64L))
    list(type = "integer", bits = as.integer(bits), sign = as.logical(sign))
}

#' @export
#' @rdname createType
h5CreateFloatType <- function(bits = 64L) {
    stopifnot(bits %in% c(32L, 64L))
    list(type = "float", bits = as.integer(bits))
}
