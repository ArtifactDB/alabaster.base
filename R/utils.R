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
    }

    if (!is.null(placeholder)) {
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
    if (!is.null(missing.placeholder)) {
        if (!is.na(missing.placeholder)) {
            forcibly.fix <- is.na(contents) # any existing 'NA/NaN' values are non-0, and thus truthy.
            contents[which(contents == missing.placeholder)] <- NA
            contents[forcibly.fix] <- TRUE
        }
    } else {
        contents[is.na(contents)] <- TRUE
    }
    as.logical(contents)
}

.cast_vector_to_integer <- function(contents, missing.placeholder) {
    if (!is.null(missing.placeholder)) {
        if (!is.na(missing.placeholder)) {
            forcibly.fix <- is.na(contents)
            contents[which(contents == missing.placeholder)] <- NA
            if (any(forcibly.fix)) {
                contents <- as.double(contents)
                contents[forcibly.fix] <- -2^31
            }
        } else if (is.double(contents)) {
            contents[is.na(contents)] <- NA_real_ # just making sure it's NA and not NaN.
        }

        if (is.double(contents)) {
            # Exclude equality to 2^31 as R reserves that for NA_integer_.
            if (all(contents > -2^31, na.rm=TRUE) && all(contents < 2^31, na.rm=TRUE)) {
                contents <- as.integer(contents)
            }
        } else {
            contents <- as.integer(contents)
        }

    } else {
        forcibly.fix <- is.na(contents)
        if (any(forcibly.fix)) {
            contents <- as.double(contents)
            contents[forcibly.fix] <- -2^31
        } else if (is.double(contents)) {
            if (all(contents > -2^31, na.rm=TRUE) && all(contents < 2^31, na.rm=TRUE)) {
                contents <- as.integer(contents)
            }
        } else {
            contents <- as.integer(contents)
        }
    }

    contents
}

.cast_vector_to_number <- function(contents, missing.placeholder) {
    if (!is.null(missing.placeholder)) {
        if (!is.na(missing.placeholder)) {
            contents[which(contents == missing.placeholder)] <- NA
        } else {
            contents[is.na(contents)] <- NA # just making sure it's NA and not NaN.
        }
    }
    as.double(contents)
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
