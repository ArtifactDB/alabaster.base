.prepare_vector_for_writing_number <- function(x) {
    contains.na.or.nan <- is.na(x)
    contains.nan <- is.nan(x)
    contains.na <- contains.na.or.nan & !contains.nan

    placeholder <- NULL
    if (any(contains.na)) {
        if (!any(contains.nan)) {
            placeholder <- NaN
        }  else {
            # Checking out some usual suspects.
            for (candidate in c(0, Inf, -Inf, -.Machine$double.xmin, .Machine$double.xmin, .Machine$double.xmax, -.Machine$double.xmin)) {
                if (!any(x == candidate, na.rm=TRUE)) {
                    placeholder <- candidate
                    break
                }
            }

            # Break glass in case of failure.
            if (is.null(placeholder)) {
                xsorted <- sort(x)
                for (i in seq_along(length(xsorted) - 1)) {
                    current <- xsorted[i]
                    future <- xsorted[i + 1]
                    candidate <- current + (future - current) / 2
                    if (candidate != current && candidate != future) {
                        placeholder <- candidate
                        break
                    }
                }

                # Well, we tried.
                if (is.null(placeholder)) {
                    stop("could not find a suitable placeholder for missing numbers")
                }
            }
        }

        x[contains.na] <- placeholder
    }

    list(x = x, placeholder = placeholder)
}

.prepare_vector_for_writing_integer <- function(x) {
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- NA_integer_
    }
    list(x = x, placeholder = placeholder)
}

.prepare_vector_for_writing_boolean <- function(x) {
    x <- as.integer(x)
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- -1L
        x[is.na(x)] <- placeholder
    }
    list(x = x, placeholder = placeholder)
}

######################################
######################################

.is_datetime <- function(x) {
    is(x, "POSIXct") || is(x, "POSIXlt")
}

.sanitize_date <- function(x) {
    format(x, "%Y-%m-%d")
}

.sanitize_datetime <- function(x) {
    sub("([0-9]{2})$", ":\\1", strftime(x, "%Y-%m-%dT%H:%M:%S%z"))
}

.prepare_vector_for_writing_string <- function(x) {
    x <- enc2utf8(x) # avoid weird encodings.
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- "NA"
        while (placeholder %in% x) {
            placeholder <- paste0("_", placeholder, "_")
        }
        x[is.na(x)] <- placeholder
    }
    list(x = x, placeholder = placeholder)
}

.prepare_vector_for_writing_version <- function(x) {
    san <- as.character(x)
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- "NA"
        san[is.na(x)] <- "NA"
    }
    list(x = san, placeholder = placeholder)
}

.prepare_vector_for_writing_date <- function(x) {
    san <- .sanitize_date(x)
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- "NA"
        san[is.na(x)] <- "NA"
    }
    list(x = san, placeholder = placeholder)
}

.prepare_vector_for_writing_datetime <- function(x) {
    san <- .sanitize_datetime(x)
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- "NA"
        san[is.na(x)] <- "NA"
    }
    list(x = san, placeholder = placeholder)
}

.prepare_vector_for_writing_rfc3339 <- function(x) {
    san <- as.character(x)
    placeholder <- NULL
    if (anyNA(x)) {
        placeholder <- "NA"
        san[is.na(x)] <- "NA"
    }
    list(x = san, placeholder = placeholder)
}

######################################
######################################

.cast_vector_to_boolean <- function(contents, missing.placeholder) {
    # 'contents' is expected to be integer, or a double-precision vector containing integer values only.
    # The latter may occur when reading HDF5 datasets with large integer types (i.e., beyond R's typical 32-bit signed integer).
    # 'missing.placeholder' should have the same type as 'contents'.

    if (is.integer(contents)) {
        if (!is.null(missing.placeholder)) {
            stopifnot(typeof(contents) == typeof(missing.placeholder))
            if (!is.na(missing.placeholder)) {
                forcibly.fix <- is.na(contents) # any existing NA values are non-0, and thus truthy.
                contents[which(contents == missing.placeholder)] <- NA
                contents[forcibly.fix] <- TRUE
            } else {
                forcibly.fix <- logical()
            }
        } else {
            forcibly.fix <- is.na(contents)
        }
        if (any(forcibly.fix)) {
            contents[forcibly.fix] <- TRUE
        }

    } else if (is.double(contents)) {
        # No need to worry about NA/NaN's here, as a double-precision vector should only have integer values.
        if (!is.null(missing.placeholder)) {
            stopifnot(typeof(contents) == typeof(missing.placeholder))
            contents[contents == missing.placeholder] <- NA
        }

    } else {
        stop("unsupported type '", typeof(contents), "' when casting HDF5 contents to a boolean vector")
    }

    as.logical(contents)
}

.cast_vector_to_integer <- function(contents, missing.placeholder) {
    # 'contents' is expected to be integer, or a double-precision vector containing integer values only.
    # The latter may occur when reading HDF5 datasets with large integer types (i.e., beyond R's typical 32-bit signed integer).
    # 'missing.placeholder' should have the same type as 'contents'.

    if (is.integer(contents)) {
        if (!is.null(missing.placeholder)) {
            stopifnot(typeof(contents) == typeof(missing.placeholder))
            if (!is.na(missing.placeholder)) {
                forcibly.fix <- is.na(contents)
                contents[which(contents == missing.placeholder)] <- NA_integer_
            } else {
                forcibly.fix <- logical() 
            }
        } else {
            forcibly.fix <- is.na(contents)
        }
        if (any(forcibly.fix)) {
            contents <- as.double(contents)
            contents[forcibly.fix] <- report_na_integer_as_double()
        }

    } else if (is.double(contents)) {
        # No need to worry about NA/NaN's here, as this double-precision vector should only have integer values.
        if (!is.null(missing.placeholder)) {
            stopifnot(typeof(contents) == typeof(missing.placeholder))
            contents[contents == missing.placeholder] <- NA_real_
        }

        # Seeing if we can coerce it to an R's integer, in case HDF5's large integer type was overkill.
        # We assume that there are no further integers below NA_INTEGER.
        if (all(contents > report_na_integer_as_double(), na.rm=TRUE) && all(contents <= .Machine$integer.max, na.rm=TRUE)) { 
            contents <- as.integer(contents)
        }

    } else {
        stop("unsupported type '", typeof(contents), "' when casting HDF5 contents to an integer vector")
    }

    contents
}

.cast_vector_to_number <- function(contents, missing.placeholder) {
    # 'contents' is expected to be integer or double.
    # The former may occur when a floating-point dataset contains only integers and the writer decided to use a HDF5 integer type.
    # 'missing.placeholder' should have the same type as 'contents'.

    if (is.integer(contents)) {
        if (!is.null(missing.placeholder)) {
            stopifnot(typeof(contents) == typeof(missing.placeholder))
            if (!is.na(missing.placeholder)) {
                forcibly.fix <- is.na(contents)
                contents[which(contents == missing.placeholder)] <- NA_integer_
            } else {
                forcibly.fix <- FALSE
            }
        } else {
            forcibly.fix <- is.na(contents)
        }
        contents <- as.double(contents)
        if (any(forcibly.fix)) {
            contents[forcibly.fix] <- report_na_integer_as_double()
        }

    } else if (is.double(contents)) {
        if (!is.null(missing.placeholder)) {
            stopifnot(typeof(contents) == typeof(missing.placeholder))
            if (!is.na(missing.placeholder)) {
                contents[which(contents == missing.placeholder)] <- NA_real_
            } else {
                contents[is.na(contents)] <- NA_real_ # just making sure it's NA and not NaN.
            }
        }

    } else {
        stop("unsupported type '", typeof(contents), "' when casting HDF5 contents to an number vector")
    }

    contents
}

.cast_vector_to_string <- function(contents, missing.placeholder, format) {
    if (!is.null(missing.placeholder)) {
        contents[contents == missing.placeholder] <- NA
    }
    if (!is.null(format)) {
        contents <- switch(format,
            date = as.Date(contents),
            `date-time` = as.Rfc3339(contents),
            none = contents,
            stop("unknown format '", format , "'")
        )
    }
    contents
}
