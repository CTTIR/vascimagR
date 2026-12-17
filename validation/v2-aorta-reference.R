# V2: aortic centerline and diameter profile on open aorta masks, and the
# fit of the normal aortic diameter along the aorta used by
# contour_abnormality(reference = "aorta").
#
# Data:
#   VSC_TOTALSEG_ZIP  TotalSegmentator v2.0.1 small subset (CC BY 4.0) zip:
#                     aorta masks of complete aortas (root to bifurcation)
#                     -> fitted reference, shipped as
#                     inst/extdata/reference/aorta_diameter.csv
#   VSC_AVT_DIR       optional, AVT (figshare 14806362; NC licences of the
#                     source collections): aortic vessel trees -> numbers
#                     only (agreement with the reference, flag rates)
#
#   Rscript validation/v2-aorta-reference.R

source(file.path("validation", "helpers.R"))
zip <- need_env("VSC_TOTALSEG_ZIP", "V2 aortic reference")
tmp <- scratch_dir("vsc-v2")
positions <- seq(0, 1, by = 0.025)

listing <- utils::unzip(zip, list = TRUE)$Name
cls <- c("aorta", "heart", "iliac_artery_left", "iliac_artery_right")
want <- listing[grepl(paste0("/segmentations/(", paste(cls, collapse = "|"), ")\\.nii\\.gz$"), listing)]
utils::unzip(zip, files = c("meta.csv", want), exdir = tmp)
cases <- sort(unique(sub("/.*", "", want)))

profile_aorta <- function(aorta, heart_xyz = NULL, distal_xyz = NULL, bifurcation = FALSE) {
  cl <- vessel_centerline(aorta, min_branch_mm = if (bifurcation) 20 else Inf)
  p <- cl$points[cl$points$branch == 1, ]
  if (!is.null(heart_xyz)) {
    d1 <- sum((c(p$x[1], p$y[1], p$z[1]) - heart_xyz)^2)
    d2 <- sum((c(p$x[nrow(p)], p$y[nrow(p)], p$z[nrow(p)]) - heart_xyz)^2)
    if (d2 < d1) {
      cl <- flip_centerline_root(aorta, cl, min_branch_mm = if (bifurcation) 20 else Inf)
    }
  }
  pr <- vessel_profile(aorta, cl, branch = 1)
  end_mm <- max(pr$arc_mm)
  if (bifurcation && nrow(cl$branches) > 1L) {
    side <- cl$branches[cl$branches$parent %in% 1L & cl$branches$length_mm >= 20, ]
    if (nrow(side)) end_mm <- max(side$parent_arc_mm)
  }
  pr <- pr[pr$arc_mm <= end_mm, ]
  list(cl = cl, profile = pr, length_mm = end_mm)
}

cores <- max(1L, min(12L, parallel::detectCores() - 4L))
one_case <- function(cs) {
  f <- file.path(tmp, cs, "segmentations", paste0(cls, ".nii.gz"))
  if (!all(file.exists(f))) return(NULL)
  ao <- read_image(f[1])
  if (sum(ao$data > 0) * prod(ao$pixdim) / 1000 < 30) return(NULL)
  d <- dim(ao$data)
  w <- which(ao$data > 0, arr.ind = TRUE)
  touches <- min(w[, 3]) <= 1 || max(w[, 3]) >= d[3]
  heart <- read_image(f[2])
  il <- read_image(f[3])
  ir <- read_image(f[4])
  complete <- !touches && any(heart$data > 0) && any(il$data > 0) && any(ir$data > 0)
  if (!complete) return(list(row = tibble::tibble(case = cs, complete = FALSE)))
  hx <- colMeans(voxel_to_world(heart, which(heart$data > 0, arr.ind = TRUE)))
  res <- tryCatch(profile_aorta(ao, heart_xyz = hx), error = function(e) NULL)
  if (is.null(res)) {
    return(list(row = tibble::tibble(case = cs, complete = TRUE, failed = TRUE)))
  }
  pr <- res$profile
  pos <- pr$arc_mm / max(pr$arc_mm)
  dia <- stats::approx(pos, pr$eq_diameter_mm, xout = positions, rule = 2)$y
  list(curve = dia, row = tibble::tibble(
    case = cs, complete = TRUE, failed = FALSE, length_mm = res$length_mm,
    n_branches = nrow(res$cl$branches), max_diameter_mm = max(pr$eq_diameter_mm),
    median_diameter_mm = stats::median(pr$eq_diameter_mm)))
}
out <- parallel::mclapply(cases, one_case, mc.cores = cores, mc.preschedule = FALSE)
out <- out[!vapply(out, function(o) is.null(o) || inherits(o, "try-error"), logical(1))]
rows <- lapply(out, `[[`, "row")
has_curve <- vapply(out, function(o) !is.null(o$curve), logical(1))
curves <- lapply(out[has_curve], `[[`, "curve")
names(curves) <- vapply(out[has_curve], function(o) o$row$case, "")
summary_ts <- dplyr::bind_rows(rows)
mat <- do.call(rbind, curves)
ok <- rowSums(!is.finite(mat)) == 0
# exclude implausible profiles (centerline into a side structure): length
# outside 250-650 mm or diameter outside 10-60 mm
lens <- summary_ts$length_mm[match(rownames(mat), summary_ts$case)]
ok <- ok & lens >= 250 & lens <= 650 & apply(mat, 1, max) <= 60 & apply(mat, 1, min) >= 5
mat <- mat[ok, , drop = FALSE]
# the first and last sections are narrowed by the ends of the mask (end
# caps); the shipped curve keeps 2.5 % to 97.5 % and contour_abnormality()
# carries the end values on
inner <- positions > 0 & positions < 1
ref <- tibble::tibble(position = round(positions[inner], 3),
                      mean_mm = round(colMeans(mat)[inner], 2),
                      sd_mm = round(apply(mat, 2, stats::sd)[inner], 2),
                      n = nrow(mat))
ref_dir <- file.path(root, "inst", "extdata", "reference")
dir.create(ref_dir, showWarnings = FALSE, recursive = TRUE)
ref_file <- file.path(ref_dir, "aorta_diameter.csv")
writeLines(c(
  "# Equivalent aortic diameter (mm) along the aorta, root (0) to bifurcation (1).",
  sprintf("# Fitted by validation/v2-aorta-reference.R on %d complete aorta masks of the", nrow(mat)),
  "# TotalSegmentator v2.0.1 small subset (Wasserthal et al. 2023; Zenodo 10.5281/zenodo.10047263; CC BY 4.0)",
  sprintf("# with vascimagR %s vessel_centerline() and vessel_profile(); %s.",
          as.character(utils::packageVersion("vascimagR")), format(Sys.Date())),
  "# Adults scanned for many reasons; not screened for aortic disease; end sections (0, 1) left out."
), ref_file)
suppressWarnings(readr::write_csv(ref, ref_file, append = TRUE, col_names = TRUE))
write_result(tibble::tibble(
  dataset = "TotalSegmentator v2.0.1 small", cases = length(cases),
  complete_aortas = sum(summary_ts$complete %in% TRUE),
  used_for_reference = nrow(mat),
  length_mean_mm = mean(lens[ok]), length_sd_mm = stats::sd(lens[ok]),
  diameter_root_mm = ref$mean_mm[1], diameter_arch_mm = ref$mean_mm[ref$position == 0.2],
  diameter_bifurcation_mm = ref$mean_mm[nrow(ref)]
), "v2-totalseg-summary.csv")

# leave-one-out: how often does contour_abnormality(reference = "aorta")
# flag a section in an aorta that was not part of the fit?
mat <- mat[, inner, drop = FALSE]
loo <- vapply(seq_len(nrow(mat)), function(i) {
  m <- colMeans(mat[-i, , drop = FALSE])
  s <- apply(mat[-i, , drop = FALSE], 2, stats::sd)
  k <- stats::median(mat[i, ] / m)
  mean(abs(mat[i, ] - k * m) / pmax(k * s, 0.25) > 3)
}, numeric(1))
write_result(tibble::tibble(
  check = "leave-one-out sections with |z| > 3 (TotalSegmentator)",
  cases = length(loo), mean_fraction = mean(loo),
  cases_with_any = sum(loo > 0)), "v2-totalseg-loo.csv")

# AVT, numbers only -------------------------------------------------------
avt <- Sys.getenv("VSC_AVT_DIR")
if (nzchar(avt) && dir.exists(avt)) {
  jobs <- list()
  for (z in list.files(avt, pattern = "\\.zip$", full.names = TRUE)) {
    files <- utils::unzip(z, list = TRUE)$Name
    for (sg in files[grepl("\\.seg\\.nrrd$", files)]) jobs[[length(jobs) + 1L]] <- c(z, sg)
  }
  avt_case <- function(job) {
    z <- job[1]
    sg <- job[2]
    sub <- sub("\\.zip$", "", basename(z))
    ex <- tempfile("avt-", tmpdir = tmp)
    on.exit(unlink(ex, recursive = TRUE))
    utils::unzip(z, files = sg, exdir = ex)
    fp <- file.path(ex, sg)
    tryCatch({
      m <- read_nrrd(fp)
      m$data <- (m$data > 0) * 1L
      p <- profile_aorta(m, bifurcation = TRUE)
      prf <- p$profile
      ca <- contour_abnormality(prf, reference = "aorta")
      pos <- prf$arc_mm / max(prf$arc_mm)
      refc <- vsc_aorta_reference()
      expd <- stats::approx(refc$position, refc$mean_mm, xout = pos, rule = 2)$y
      tibble::tibble(collection = sub, length_mm = p$length_mm,
                     median_diameter_mm = stats::median(prf$eq_diameter_mm),
                     ratio_to_reference = stats::median(prf$eq_diameter_mm / expd),
                     sections = nrow(prf),
                     flagged_fraction = mean(ca$abnormal),
                     any_segment = attr(ca, "external_contour_abnormality"))
    }, error = function(e) tibble::tibble(collection = sub, error = conditionMessage(e)))
  }
  out <- parallel::mclapply(jobs, avt_case, mc.cores = cores, mc.preschedule = FALSE)
  out <- out[!vapply(out, inherits, logical(1), "try-error")]
  avt_res <- dplyr::bind_rows(out)
  if (!"error" %in% names(avt_res)) avt_res$error <- NA_character_
  ok_avt <- is.na(avt_res$error)
  summ <- avt_res[ok_avt, ] |>
    dplyr::group_by(.data$collection) |>
    dplyr::summarise(cases = dplyr::n(),
                     length_median_mm = stats::median(.data$length_mm),
                     diameter_median_mm = stats::median(.data$median_diameter_mm),
                     ratio_to_reference_median = stats::median(.data$ratio_to_reference),
                     flagged_fraction_mean = mean(.data$flagged_fraction),
                     cases_with_segment = sum(.data$any_segment), .groups = "drop")
  summ$failed <- vapply(summ$collection, function(cn) sum(!ok_avt & avt_res$collection == cn), integer(1))
  write_result(summ, "v2-avt-summary.csv")
}
