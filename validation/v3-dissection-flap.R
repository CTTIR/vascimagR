# V3: sensitivity of flap_length() and contour_abnormality() for aortic
# dissection on the Graz type B aortic dissection CTA collection
# (figshare 22269091; true and false lumen segmentations).
#
# For each case the lumen is the union of true and false lumen (closed by
# 3 mm so that the flap between them is inside); vessel_centerline() runs on
# it, flap_length() looks for the flap in the CTA, and the arc-length range
# of the detected flap is compared with the range covered by the false
# lumen (2nd-98th percentile of the false-lumen voxels projected on the
# centerline). contour_abnormality() is run with the taper and with the
# aortic reference. Numbers only.
#
#   VSC_TBAD_DIR=/path/figshare-22269091 Rscript validation/v3-dissection-flap.R

source(file.path("validation", "helpers.R"))
tbad <- need_env("VSC_TBAD_DIR", "V3 dissection flap")
zip <- file.path(tbad, "ad segmentations.zip")
stopifnot(file.exists(zip))
tmp <- scratch_dir("vsc-v3")
ls <- utils::unzip(zip, list = TRUE)$Name
cases <- sort(unique(sub("/.*", "", ls[grepl("^cta[0-9]+s/", ls)])))

project_arc <- function(cl, xyz) {
  p <- cl$points[cl$points$branch == 1, ]
  if (nrow(xyz) > 5000) xyz <- xyz[sample(nrow(xyz), 5000), , drop = FALSE]
  vapply(seq_len(nrow(xyz)), function(i) {
    p$arc_mm[which.min((p$x - xyz[i, 1])^2 + (p$y - xyz[i, 2])^2 + (p$z - xyz[i, 3])^2)]
  }, numeric(1))
}

one_case <- function(cs) {
  ex <- file.path(tmp, cs)
  on.exit(unlink(ex, recursive = TRUE))
  files <- ls[startsWith(ls, paste0(cs, "/")) & grepl("\\.nrrd$", ls)]
  utils::unzip(zip, files = files, exdir = tmp)
  f_ct <- file.path(tmp, files[!grepl("lumen", files)][1])
  f_tl <- file.path(tmp, files[grepl("truelumen", files)][1])
  f_fl <- file.path(tmp, files[grepl("falselumen", files)][1])
  t0 <- Sys.time()
  ct <- read_nrrd(f_ct)
  tl <- read_nrrd(f_tl)
  fl <- read_nrrd(f_fl)
  lum <- tl
  lum$data <- (tl$data > 0 | fl$data > 0) * 1L
  lum$data <- close_mm(lum$data > 0, 3, lum$pixdim) * 1L
  cl <- vessel_centerline(lum, min_branch_mm = Inf)
  fla <- flap_length(ct, lum, cl, close_mm = 0)
  xyz <- voxel_to_world(fl, which(fl$data > 0, arr.ind = TRUE))
  fa <- stats::quantile(project_arc(cl, xyz), c(0.02, 0.98))
  detected <- nrow(fla) > 0 && max(fla$arc_extent_mm) >= 10
  if (detected) {
    big <- fla[fla$arc_extent_mm >= 10, ]
    covered <- sum(vapply(seq(fa[1], fa[2], by = 1), function(a)
      any(a >= big$arc_start_mm & a <= big$arc_end_mm), logical(1)))
    cover <- covered / length(seq(fa[1], fa[2], by = 1))
    outside <- sum(pmax(0, pmin(big$arc_end_mm, fa[1]) - big$arc_start_mm) +
                     pmax(0, big$arc_end_mm - pmax(big$arc_start_mm, fa[2])))
  } else {
    cover <- 0
    outside <- 0
  }
  pr <- vessel_profile(lum, cl)
  ca_t <- contour_abnormality(pr)
  ca_a <- contour_abnormality(pr, reference = "aorta")
  tibble::tibble(
    case = cs, aorta_length_mm = cl$branches$length_mm[1],
    false_lumen_extent_mm = unname(fa[2] - fa[1]),
    flap_detected = detected,
    flap_longest_mm = if (nrow(fla)) max(fla$length_mm) else 0,
    flap_coverage = cover, flap_outside_false_lumen_mm = outside,
    contour_taper = attr(ca_t, "external_contour_abnormality"),
    contour_aorta = attr(ca_a, "external_contour_abnormality"),
    max_diameter_mm = max(pr$eq_diameter_mm),
    seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")))
}

cores <- max(1L, min(8L, parallel::detectCores() - 4L))
res <- parallel::mclapply(cases, function(cs) tryCatch(one_case(cs), error = function(e)
  tibble::tibble(case = cs, error = conditionMessage(e))), mc.cores = cores,
  mc.preschedule = FALSE)
res <- dplyr::bind_rows(res)
if (!"error" %in% names(res)) res$error <- NA_character_
ok <- is.na(res$error)
r <- res[ok, ]
write_result(tibble::tibble(
  dataset = "Graz TBAD (figshare 22269091)", cases = nrow(res), failed = sum(!ok),
  flap_sensitivity = mean(r$flap_detected),
  flap_coverage_median = stats::median(r$flap_coverage),
  flap_coverage_iqr = stats::IQR(r$flap_coverage),
  flap_outside_false_lumen_median_mm = stats::median(r$flap_outside_false_lumen_mm),
  false_lumen_extent_median_mm = stats::median(r$false_lumen_extent_mm),
  contour_taper_rate = mean(r$contour_taper), contour_aorta_rate = mean(r$contour_aorta),
  max_diameter_median_mm = stats::median(r$max_diameter_mm),
  seconds_median = stats::median(r$seconds)), "v3-dissection-flap.csv")
if (any(!ok)) message("failed: ", paste(unique(res$error[!ok]), collapse = " | "))
