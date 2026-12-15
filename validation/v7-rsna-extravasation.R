# V7 (prepared, not yet run): detect_extravasation() on the RSNA 2023
# Abdominal Trauma Detection training set (Kaggle competition data; use
# under the competition rules, validation only, never redistributed).
#
# Expected layout of VSC_RSNA_DIR (as downloaded from Kaggle):
#   train.csv                  patient-level labels (extravasation_injury)
#   train_series_meta.csv      patient_id, series_id, aortic_hu, ...
#   image_level_labels.csv     patient_id, series_id, instance_number,
#                              injury_name (Active_Extravasation, Bowel)
#   train_images/<patient>/<series>/<instance>.dcm
#   segmentations/<series>.nii organ masks for a subset of series
#                              (1 liver, 2 spleen, 3 left kidney,
#                              4 right kidney, 5 bowel)
#
# For every series: DICOM -> NIfTI with dcm2niix (the files are
# JPEG 2000 / RLE compressed; the pure-R reader handles RLE only), then
# detect_extravasation() with the series' aortic attenuation
# (train_series_meta.csv) as aorta_hu and relative = 0.5, organs = the
# organ mask where available. Outputs (numbers only):
#   v7-rsna-series.csv  AUC of the largest candidate volume against the
#                       patient label extravasation_injury, sensitivity and
#                       specificity at several volume cut-offs
#   v7-rsna-slice.csv   slice-level AUC against image_level_labels
#                       (Active_Extravasation) on positive series
# Set VSC_RSNA_MAX_SERIES to limit the number of series (default all).
#
#   VSC_RSNA_DIR=/path/rsna-2023-abdominal-trauma-detection \
#     Rscript validation/v7-rsna-extravasation.R

source(file.path("validation", "helpers.R"))
rsna <- need_env("VSC_RSNA_DIR", "V7 RSNA extravasation")
if (!check_dcm2niix(verbose = FALSE)$available) {
  message("dcm2niix is not available; skipping V7.")
  quit(save = "no", status = 0)
}
tmp <- scratch_dir("vsc-v7")
lab <- readr::read_csv(file.path(rsna, "train.csv"), show_col_types = FALSE)
meta <- readr::read_csv(file.path(rsna, "train_series_meta.csv"), show_col_types = FALSE)
img_lab <- readr::read_csv(file.path(rsna, "image_level_labels.csv"), show_col_types = FALSE)
meta <- dplyr::left_join(meta, lab[, c("patient_id", "extravasation_injury")], by = "patient_id")
nmax <- as.integer(Sys.getenv("VSC_RSNA_MAX_SERIES", nrow(meta)))
set.seed(20261214)
meta <- meta[sample(nrow(meta), min(nmax, nrow(meta))), ]

auc <- function(score, y) {
  ok <- is.finite(score) & !is.na(y)
  score <- score[ok]
  y <- as.logical(y[ok])
  if (!any(y) || all(y)) return(NA_real_)
  r <- rank(score)
  (sum(r[y]) - sum(y) * (sum(y) + 1) / 2) / (sum(y) * sum(!y))
}

one_series <- function(i) {
  m <- meta[i, ]
  src <- file.path(rsna, "train_images", m$patient_id, m$series_id)
  out <- file.path(tmp, paste0("s", m$series_id))
  on.exit(unlink(out, recursive = TRUE))
  nii <- suppressMessages(convert_dcm2niix(src, out, verbose = FALSE))
  f <- list.files(out, pattern = "\\.nii(\\.gz)?$", full.names = TRUE)[1]
  ct <- read_image(f)
  segf <- file.path(rsna, "segmentations", paste0(m$series_id, ".nii"))
  organs <- if (file.exists(segf)) {
    s <- read_image(segf)
    if (identical(dim(s$data), dim(ct$data))) s else NULL
  } else {
    NULL
  }
  ae <- detect_extravasation(ct, organs = organs, aorta_hu = m$aortic_hu, relative = 0.5)
  cand <- attr(ae, "mask")
  # candidate volume per axial slice, keyed by the DICOM instance number:
  # each instance is matched to the slice at its table position
  # (ImagePositionPatient z; DICOM z equals RAS z)
  per_slice <- apply(cand$data > 0, 3, sum) * prod(ct$pixdim[1:2]) / 1000
  d <- dim(ct$data)
  slice_z <- voxel_to_world(ct, cbind(d[1] %/% 2, d[2] %/% 2, seq_len(d[3])))[, 3]
  dcm <- list.files(src, pattern = "\\.dcm$", full.names = TRUE)
  inst <- as.integer(sub("\\.dcm$", "", basename(dcm)))
  zpos <- vapply(dcm, function(fl) {
    h <- dicom_parse_head(fl)
    dicom_num(dicom_get(h, "(0020,0032)"), 3)[3]
  }, numeric(1))
  slice_of <- vapply(zpos, function(z) which.min(abs(slice_z - z)), integer(1))
  per_instance <- tibble::tibble(instance_number = inst, volume_ml = per_slice[slice_of])
  tibble::tibble(series_id = m$series_id, patient_id = m$patient_id,
                 label = m$extravasation_injury,
                 max_volume_ml = if (nrow(ae)) max(ae$volume_ml) else 0,
                 n_candidates = nrow(ae), per_instance = list(per_instance))
}

cores <- max(1L, min(8L, parallel::detectCores() - 4L))
res <- parallel::mclapply(seq_len(nrow(meta)), function(i)
  tryCatch(one_series(i), error = function(e) NULL), mc.cores = cores,
  mc.preschedule = FALSE)
res <- dplyr::bind_rows(res[!vapply(res, is.null, logical(1))])
pt <- res |>
  dplyr::group_by(.data$patient_id) |>
  dplyr::summarise(label = max(.data$label), score = max(.data$max_volume_ml))
cut <- c(0.05, 0.1, 0.5, 1, 5)
write_result(tibble::tibble(
  level = c("series", "patient"), n = c(nrow(res), nrow(pt)),
  positives = c(sum(res$label == 1), sum(pt$label == 1)),
  auc = c(auc(res$max_volume_ml, res$label == 1), auc(pt$score, pt$label == 1))),
  "v7-rsna-series.csv")
write_result(tibble::tibble(
  cutoff_ml = cut,
  sensitivity = vapply(cut, function(k) mean(pt$score[pt$label == 1] >= k), numeric(1)),
  specificity = vapply(cut, function(k) mean(pt$score[pt$label == 0] < k), numeric(1))),
  "v7-rsna-cutoffs.csv")
# slice level on the series with image-level annotations
ext <- img_lab[img_lab$injury_name == "Active_Extravasation", ]
pos <- res[res$series_id %in% ext$series_id, ]
sl <- lapply(seq_len(nrow(pos)), function(k) {
  v <- pos$per_instance[[k]]
  inst <- ext$instance_number[ext$series_id == pos$series_id[k]]
  tibble::tibble(score = v$volume_ml, label = v$instance_number %in% inst)
})
sl <- dplyr::bind_rows(sl)
write_result(tibble::tibble(series = nrow(pos), slices = nrow(sl),
                            positive_slices = sum(sl$label),
                            auc = auc(sl$score, sl$label)), "v7-rsna-slice.csv")
