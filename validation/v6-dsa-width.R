# V6: smoke test of the geometry module on 2D digital subtraction
# angiography (DIAS, Zenodo 11637181, CC BY 4.0): vessel masks of the
# labelled sequences are treated as one-slice volumes (pixel units).
# vessel_centerline() must run on every mask; its mean vessel width
# (2 x the distance-transform radius, averaged along the centerline) is
# compared with an independent estimate, mask area / centerline length.
# Needs the png package. Numbers only.
#
#   VSC_DIAS_DIR=/path/zenodo-11637181 Rscript validation/v6-dsa-width.R

source(file.path("validation", "helpers.R"))
dias <- need_env("VSC_DIAS_DIR", "V6 DSA width")
if (!requireNamespace("png", quietly = TRUE)) {
  message("The png package is needed for V6; skipping.")
  quit(save = "no", status = 0)
}
zip <- list.files(dias, pattern = "\\.zip$", full.names = TRUE)[1]
tmp <- scratch_dir("vsc-v6")
ls <- utils::unzip(zip, list = TRUE)$Name
want <- ls[grepl("/labels/label_.*\\.png$", ls)]
utils::unzip(zip, files = want, exdir = tmp)

one <- function(f) {
  x <- png::readPNG(f)
  if (length(dim(x)) == 3L) x <- x[, , 1]
  m <- array(x > 0.5, c(dim(x), 1L))
  comp <- label_components(m, 26L)
  big <- which.max(tabulate(comp[comp > 0]))
  m <- array(comp == big, dim(m))
  t0 <- Sys.time()
  cl <- vessel_centerline(m, pixdim = c(1, 1, 1), min_branch_mm = 15,
                          spacing_mm = 1, smooth_mm = 2)
  len <- sum(cl$branches$length_mm)
  tibble::tibble(split = basename(dirname(dirname(f))), pixels = sum(m),
                 branches = nrow(cl$branches), length_px = len,
                 width_dt_px = 2 * mean(cl$points$radius_mm),
                 width_area_px = sum(m) / len,
                 seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")))
}
cores <- max(1L, min(8L, parallel::detectCores() - 4L))
res <- parallel::mclapply(file.path(tmp, want), function(f) tryCatch(one(f), error = function(e)
  tibble::tibble(split = basename(dirname(dirname(f))), error = conditionMessage(e))),
  mc.cores = cores, mc.preschedule = FALSE)
res <- dplyr::bind_rows(res)
if (!"error" %in% names(res)) res$error <- NA_character_
ok <- is.na(res$error)
r <- res[ok, ]
write_result(tibble::tibble(
  dataset = "DIAS (Zenodo 11637181)", masks = nrow(res), failed = sum(!ok),
  branches_median = stats::median(r$branches),
  width_dt_median_px = stats::median(r$width_dt_px),
  width_area_median_px = stats::median(r$width_area_px),
  width_ratio_median = stats::median(r$width_dt_px / r$width_area_px),
  width_ratio_iqr = stats::IQR(r$width_dt_px / r$width_area_px),
  width_correlation = stats::cor(r$width_dt_px, r$width_area_px),
  seconds_median = stats::median(r$seconds)), "v6-dsa-width.csv")
if (any(!ok)) message("failed: ", paste(unique(res$error[!ok]), collapse = " | "))
