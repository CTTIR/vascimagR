# V5: how often does stenosis_percent() report a narrowing in arteries that
# are presumably free of injury? A specificity proxy for Biffl grade II
# (>= 25 % narrowing) and for >= 50 % narrowing.
#
# Data (masks only; no image intensities are used):
#   VSC_TOPCOW_DIR    TopCoW 2024 (Zenodo 15692630; open use, commercial
#                     use needs permission): CTA Circle-of-Willis labels,
#                     segments R-ICA (4), L-ICA (6) and BA (1)
#   VSC_TOTALSEG_ZIP  TotalSegmentator v2.0.1 small subset (CC BY 4.0):
#                     common_carotid_artery_left/right masks (1.5 mm)
# Segments shorter than 20 mm are skipped. Numbers only.
#
#   Rscript validation/v5-stenosis-specificity.R

source(file.path("validation", "helpers.R"))
topcow <- Sys.getenv("VSC_TOPCOW_DIR")
tszip <- Sys.getenv("VSC_TOTALSEG_ZIP")
if (!(nzchar(topcow) && dir.exists(topcow)) && !(nzchar(tszip) && file.exists(tszip))) {
  message("Neither VSC_TOPCOW_DIR nor VSC_TOTALSEG_ZIP is set; skipping V5.")
  quit(save = "no", status = 0)
}
tmp <- scratch_dir("vsc-v5")

measure_segment <- function(mask, label, source, segment) {
  sel <- mask
  sel$data <- (mask$data == label) * 1L
  if (sum(sel$data) < 50) return(NULL)
  comp <- label_components(sel$data > 0, 26L)
  big <- which.max(tabulate(comp[comp > 0]))
  sel$data <- (comp == big) * 1L
  cl <- tryCatch(vessel_centerline(sel, min_branch_mm = Inf), error = function(e) NULL)
  if (is.null(cl) || cl$branches$length_mm[1] < 20) return(NULL)
  pr <- vessel_profile(sel, cl)
  pr <- pr[!pr$truncated, ]
  if (nrow(pr) < 10) return(NULL)
  st <- suppressWarnings(stenosis_percent(pr))
  sl <- suppressWarnings(stenosis_percent(pr, method = "local_reference"))
  tibble::tibble(source = source, segment = segment, length_mm = cl$branches$length_mm[1],
                 median_diameter_mm = stats::median(pr$eq_diameter_mm),
                 nascet_like = st$percent, local_reference = sl$percent)
}

rows <- list()
if (nzchar(topcow) && dir.exists(topcow)) {
  z <- list.files(topcow, pattern = "\\.zip$", full.names = TRUE)[1]
  ls <- utils::unzip(z, list = TRUE)$Name
  want <- ls[grepl("cow_seg_labelsTr/topcow_ct_[0-9]+\\.nii\\.gz$", ls)]
  utils::unzip(z, files = want, exdir = tmp)
  for (f in file.path(tmp, want)) {
    m <- read_image(f)
    for (s in list(c(4, "R-ICA"), c(6, "L-ICA"), c(1, "BA"))) {
      r <- tryCatch(measure_segment(m, as.integer(s[1]), "TopCoW CTA", s[2]),
                    error = function(e) NULL)
      if (!is.null(r)) rows[[length(rows) + 1L]] <- r
    }
    unlink(f)
  }
}
if (nzchar(tszip) && file.exists(tszip)) {
  ls <- utils::unzip(tszip, list = TRUE)$Name
  want <- ls[grepl("/segmentations/common_carotid_artery_(left|right)\\.nii\\.gz$", ls)]
  utils::unzip(tszip, files = want, exdir = tmp)
  for (f in file.path(tmp, want)) {
    m <- read_image(f)
    side <- if (grepl("left", f)) "L-CCA" else "R-CCA"
    r <- tryCatch(measure_segment(m, 1L, "TotalSegmentator CT", side), error = function(e) NULL)
    if (!is.null(r)) rows[[length(rows) + 1L]] <- r
    unlink(f)
  }
}
res <- dplyr::bind_rows(rows)
summ <- res |>
  dplyr::mutate(group = ifelse(grepl("ICA", .data$segment), "ICA",
                               ifelse(grepl("CCA", .data$segment), "CCA", .data$segment))) |>
  dplyr::group_by(.data$source, .data$group) |>
  dplyr::summarise(
    segments = dplyr::n(),
    length_median_mm = stats::median(.data$length_mm),
    diameter_median_mm = stats::median(.data$median_diameter_mm),
    nascet_like_median = stats::median(.data$nascet_like),
    nascet_like_p90 = stats::quantile(.data$nascet_like, 0.9),
    fp_rate_25 = mean(.data$nascet_like >= 25),
    fp_rate_50 = mean(.data$nascet_like >= 50),
    local_reference_median = stats::median(.data$local_reference),
    local_fp_rate_25 = mean(.data$local_reference >= 25),
    local_fp_rate_50 = mean(.data$local_reference >= 50), .groups = "drop")
write_result(summ, "v5-stenosis-specificity.csv")
print(summ)
