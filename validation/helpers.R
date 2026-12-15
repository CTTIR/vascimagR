# Shared helpers of the validation scripts. Each script reads its data
# location from an environment variable and stops cleanly (exit status 0,
# with a message) when it is not set. Archives are unpacked into a fresh
# temporary folder (under $VSC_TMP, /data/tmp or tempdir()) that is deleted
# at the end. Only numbers are written to validation/results/.

`%||%` <- function(a, b) if (is.null(a)) b else a

find_root <- function() {
  d <- getwd()
  for (i in 1:5) {
    if (file.exists(file.path(d, "DESCRIPTION"))) return(d)
    d <- dirname(d)
  }
  stop("Run the validation scripts from the package root or validation/.")
}
root <- find_root()
suppressMessages(devtools::load_all(root, quiet = TRUE))
results_dir <- file.path(root, "validation", "results")
dir.create(results_dir, showWarnings = FALSE, recursive = TRUE)

need_env <- function(var, what) {
  v <- Sys.getenv(var)
  if (!nzchar(v) || !file.exists(v)) {
    message(sprintf("%s is not set or does not exist; skipping %s.", var, what))
    quit(save = "no", status = 0)
  }
  v
}

# Scratch folders are deleted when R exits (on.exit() does not work at
# the top level of a script).
.scratch <- new.env()
.scratch$dirs <- character()
reg.finalizer(.scratch, function(e) unlink(e$dirs, recursive = TRUE), onexit = TRUE)
scratch_dir <- function(prefix) {
  base <- Sys.getenv("VSC_TMP", if (dir.exists("/data/tmp")) "/data/tmp" else tempdir())
  d <- tempfile(paste0(prefix, "-"), tmpdir = base)
  dir.create(d, recursive = TRUE)
  .scratch$dirs <- c(.scratch$dirs, d)
  d
}

write_result <- function(x, name) {
  f <- file.path(results_dir, name)
  readr::write_csv(x, f)
  message("wrote ", f)
  invisible(f)
}

# Turn a vascimagR centerline around (for a root at the wrong end).
flip_centerline_root <- function(mask, cl, ...) {
  p <- cl$points[cl$points$branch == 1, ]
  vessel_centerline(mask, root = c(p$x[nrow(p)], p$y[nrow(p)], p$z[nrow(p)]), ...)
}
