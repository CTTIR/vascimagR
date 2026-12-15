# V4: calibration and accuracy of ct_phase() on the multiphase liver CT of
# the IDC collection hcc_tace_seg (HCC-TACE-Seg; CC BY 4.0).
#
# Each patient has an expert segmentation ("Segmentation") with aorta and
# portal vein segments drawn on one series. Their voxel centres (eroded by
# one voxel) are looked up in every CT series and acquisition of the same
# study
# (nearest voxel in world coordinates) and the median attenuation is
# taken. Reference phase (a proxy, not a reading): series described as
# "PRE" are non-contrast; the contrast-enhanced series/acquisitions of a
# study are ordered by series number and acquisition number and called
# arterial, portal venous and delayed in that order. Recons of the same
# acquisition with identical attenuation are counted once.
#
# The thresholds (enhanced, arterial_gap, portal) are chosen by grid search
# for the highest balanced accuracy (mean recall over the phases); the accuracy is reported for
# the fitted thresholds and as leave-one-patient-out estimate. The fitted
# values are written to inst/extdata/reference/ct_phase_thresholds.csv.
#
#   VSC_HCC_DIR=/path/idc-hcc_tace_seg Rscript validation/v4-ct-phase.R

source(file.path("validation", "helpers.R"))
hcc <- need_env("VSC_HCC_DIR", "V4 contrast phase")
patients <- list.dirs(hcc, recursive = FALSE)

sample_hu <- function(img, xyz) {
  idx <- world_to_index(xyz, solve(img$affine))
  idx <- round(idx) + 1L
  d <- dim(img$data)
  ok <- idx[, 1] >= 1 & idx[, 1] <= d[1] & idx[, 2] >= 1 & idx[, 2] <= d[2] &
    idx[, 3] >= 1 & idx[, 3] <= d[3]
  if (mean(ok) < 0.5) return(NA_real_)
  stats::median(img$data[idx[ok, , drop = FALSE]])
}

one_patient <- function(p) {
  tb <- dicom_series_table(p)
  seg <- tb[tb$modality == "SEG" & tb$description == "Segmentation", ]
  if (!nrow(seg)) return(NULL)
  segfile <- list.files(seg$folder[1], full.names = TRUE)[1]
  # only the study the segmentation belongs to (patients have scans before
  # and after treatment; positions differ between studies)
  ct <- tb[tb$modality == "CT" & tb$study_uid == seg$study_uid[1], ]
  # the series the segmentation was drawn on
  ref_uid <- NULL
  out <- list()
  roi <- NULL
  for (i in seq_len(nrow(ct))) {
    acqs <- if (ct$n_acquisitions[i] > 1) {
      as.list(as.integer(strsplit(ct$acquisitions[i], ",")[[1]]))
    } else {
      list(NULL)
    }
    for (a in acqs) {
      img <- tryCatch(read_dicom_series(ct$folder[i], series_uid = ct$series_uid[i],
                                        acquisition = a),
                      error = function(e) NULL)
      if (is.null(img)) next
      if (is.null(roi)) {
        m <- tryCatch(suppressMessages(read_dicom_seg(segfile, img, match = "source",
                                                      outside = "drop")),
                      error = function(e) NULL)
        if (!is.null(m)) {
          s <- attr(m, "segments")
          ia <- s$label[grepl("aorta", tolower(s$name))]
          ip <- s$label[grepl("portal", tolower(s$name))]
          if (length(ia) && length(ip) && sum(m$data == ia[1]) > 50 && sum(m$data == ip[1]) > 20) {
            er <- function(l) {
              mm <- m$data == l
              e <- mmand::erode(mm * 1, mmand::shapeKernel(c(3, 3, 3), type = "box")) > 0
              if (sum(e) < 10) e <- mm
              voxel_to_world(m, which(e, arr.ind = TRUE))
            }
            roi <- list(aorta = er(ia[1]), portal = er(ip[1]))
          }
        }
      }
      out[[length(out) + 1L]] <- list(img = img, series_number = ct$series_number[i],
                                      description = ct$description[i],
                                      acquisition = if (is.null(a)) 1L else a)
    }
  }
  if (is.null(roi) || !length(out)) return(NULL)
  rows <- lapply(out, function(o) tibble::tibble(
    series_number = o$series_number, description = o$description,
    acquisition = o$acquisition,
    aorta_hu = sample_hu(o$img, roi$aorta), portal_hu = sample_hu(o$img, roi$portal)))
  r <- dplyr::bind_rows(rows)
  r <- r[is.finite(r$aorta_hu) & is.finite(r$portal_hu), ]
  if (!nrow(r)) return(NULL)
  r$pre <- grepl("PRE", toupper(r$description))
  # recons of the same acquisition: identical attenuation pair -> once
  r <- r[!duplicated(round(cbind(r$aorta_hu, r$portal_hu))), ]
  r <- r[order(!r$pre, r$series_number, r$acquisition), ]
  k <- cumsum(!r$pre)
  r$reference <- ifelse(r$pre, "non_contrast",
                        c("arterial", "portal_venous", "delayed", "delayed", "delayed")[pmax(k, 1)])
  r$patient <- basename(p)
  r
}

res <- dplyr::bind_rows(parallel::mclapply(patients, function(p)
  tryCatch(one_patient(p), error = function(e) NULL),
  mc.cores = max(1L, min(8L, parallel::detectCores() - 2L))))
stopifnot(nrow(res) > 0)

accuracy <- function(d, th) mean(ct_phase(d$aorta_hu, d$portal_hu, thresholds = th)$phase == d$reference)
# balanced accuracy (mean recall over the phases present): the delayed
# phase is rare in this collection and would otherwise be ignored
balanced <- function(d, th) {
  ok <- ct_phase(d$aorta_hu, d$portal_hu, thresholds = th)$phase == d$reference
  mean(tapply(ok, d$reference, mean))
}
grid <- expand.grid(enhanced = seq(60, 140, 10), arterial_gap = seq(20, 120, 10),
                    portal = seq(100, 200, 10))
fit <- function(d) {
  acc <- apply(grid, 1, function(g) balanced(d, g))
  best <- grid[acc == max(acc), , drop = FALSE]
  # among ties, the median of each threshold
  c(enhanced = stats::median(best$enhanced), arterial_gap = stats::median(best$arterial_gap),
    portal = stats::median(best$portal))
}
th <- fit(res)
acc_fit <- accuracy(res, th)
loo <- vapply(unique(res$patient), function(pt) {
  t <- fit(res[res$patient != pt, ])
  d <- res[res$patient == pt, ]
  sum(ct_phase(d$aorta_hu, d$portal_hu, thresholds = t)$phase == d$reference)
}, numeric(1))
pred <- ct_phase(res$aorta_hu, res$portal_hu, thresholds = th)$phase
conf <- as.data.frame(table(reference = res$reference, predicted = pred))
write_result(tibble::as_tibble(conf), "v4-ct-phase-confusion.csv")
summ_hu <- res |>
  dplyr::group_by(.data$reference) |>
  dplyr::summarise(n = dplyr::n(), aorta_median = stats::median(.data$aorta_hu),
                   aorta_iqr = stats::IQR(.data$aorta_hu),
                   portal_median = stats::median(.data$portal_hu),
                   portal_iqr = stats::IQR(.data$portal_hu), .groups = "drop")
write_result(summ_hu, "v4-ct-phase-attenuation.csv")
write_result(tibble::tibble(
  dataset = "IDC hcc_tace_seg", patients = length(unique(res$patient)),
  series = nrow(res), enhanced = th[["enhanced"]], arterial_gap = th[["arterial_gap"]],
  portal = th[["portal"]], accuracy_fitted = acc_fit,
  balanced_accuracy_fitted = balanced(res, th),
  accuracy_leave_one_patient_out = sum(loo) / nrow(res)), "v4-ct-phase-summary.csv")

ref_dir <- file.path(root, "inst", "extdata", "reference")
dir.create(ref_dir, showWarnings = FALSE, recursive = TRUE)
f <- file.path(ref_dir, "ct_phase_thresholds.csv")
writeLines(c(
  "# Thresholds of ct_phase() (HU), fitted by validation/v4-ct-phase.R by grid search (balanced accuracy)",
  sprintf("# on %d CT series/acquisitions of %d patients of the IDC collection hcc_tace_seg",
          nrow(res), length(unique(res$patient))),
  "# (HCC-TACE-Seg, CC BY 4.0); reference = series description and acquisition order.",
  sprintf("# Accuracy %.3f (fitted), %.3f (leave one patient out); %d delayed-phase series only; %s.",
          acc_fit, sum(loo) / nrow(res), sum(res$reference == "delayed"), format(Sys.Date())),
  "threshold,value",
  sprintf("%s,%g", names(th), th)), f)
message("thresholds: ", paste(names(th), th, collapse = ", "))
