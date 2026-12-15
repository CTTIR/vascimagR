# Helpers shared by the score functions.

# Recycle the named arguments of a list to their common length (after
# check_lengths()).
recycle_args <- function(args) {
  check_lengths(args, call = rlang::caller_env())
  n <- common_length(args)
  lapply(args, rep_len, length.out = n)
}

# Abort unless whole numbers in `allowed` (NA allowed).
check_whole_in <- function(x, allowed, arg = rlang::caller_arg(x),
                           call = rlang::caller_env()) {
  if (!(is.numeric(x) || (is.logical(x) && all(is.na(x)))) ||
      any(!x[!is.na(x)] %in% allowed)) {
    cli::cli_abort("{.arg {arg}} must hold whole numbers from {min(allowed)} to {max(allowed)} or NA.",
                   class = "vascimagR_error_input", call = call)
  }
  as.integer(x)
}

# Points from either numbers (allowed values) or text levels mapped to
# points (named integer vector).
as_points_or_level <- function(x, points, arg = rlang::caller_arg(x),
                               call = rlang::caller_env()) {
  if (is.factor(x)) x <- as.character(x)
  if (is.character(x)) {
    lv <- as_level(x, names(points), arg = arg, call = call)
    return(unname(points[lv]))
  }
  check_whole_in(x, unique(points), arg = arg, call = call)
}

# NA-aware "any": TRUE if any TRUE, FALSE if all FALSE, else NA (row-wise
# over a logical matrix).
row_any_na <- function(m) {
  if (is.null(dim(m))) m <- matrix(m, ncol = 1L)
  hit <- rowSums(matrix(m %in% TRUE, nrow = nrow(m))) > 0
  unknown <- rowSums(matrix(is.na(m), nrow = nrow(m))) > 0
  ifelse(hit, TRUE, ifelse(unknown, NA, FALSE))
}
