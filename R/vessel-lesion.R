#' External Contour Abnormality Along a Vessel
#'
#' Flags sections of a vessel whose diameter bulges beyond what its own
#' course predicts: the CT sign of an external contour abnormality
#' (pseudoaneurysm, contained rupture) that separates minimal aortic injury
#' and intimal flaps from pseudoaneurysm in the blunt aortic injury grades
#' (Starnes et al. 2012; Gunn et al. 2014; see [grade_btai()]).
#'
#' The expected diameter at each section comes from
#'
#' - `reference = "taper"` (default): a robust polynomial fit (Tukey
#'   bisquare, `degree` 2 by default) of the equivalent diameter against
#'   arc length of the same branch. Arteries taper smoothly, so a focal
#'   bulge stands out from the fit while the bulge itself hardly moves it.
#'   The residual scale is the median absolute deviation of the residuals,
#'   at least `sd_floor_mm`.
#' - `reference = "aorta"`: the normal aortic diameter along the aorta
#'   from [vsc_aorta_reference()], scaled to the patient (by the median
#'   ratio of measured to reference diameter, when `scale = TRUE`), with
#'   the reference standard deviation. The branch must run along the whole
#'   aorta from the root to the bifurcation, as the TotalSegmentator
#'   `aorta` mask does.
#'
#' A section is abnormal when its diameter z-score exceeds `z_threshold`
#' or its ellipticity exceeds its robust baseline by `z_threshold`
#' residual scales (an eccentric bulge widens one diameter only). Runs of
#' abnormal sections at least `min_extent_mm` long form the segments.
#' Branch ends and bifurcations can also bulge (the mask flares at a
#' branch origin), so look at the flagged positions on a CPR before
#' calling them injuries.
#'
#' The z-threshold, the residual-scale floor and the minimum extent are
#' tuning constants of this method, not values from the clinical
#' literature, and should be reported with results.
#'
#' @param profile Tibble from [vessel_profile()].
#' @param branch Integer. Branch to analyse. Default 1.
#' @param reference Character. `"taper"` (default) or `"aorta"`.
#' @param z_threshold Numeric. Default 3.
#' @param degree Integer. Polynomial degree of the taper fit. Default 2.
#' @param sd_floor_mm Numeric. Smallest residual scale (mm). Default the
#'   sampling resolution of the profile, at least 0.25 mm.
#' @param min_extent_mm Numeric. Shortest abnormal segment. Default 2.
#' @param scale Logical. Scale the aortic reference to the patient.
#'   Default `TRUE`.
#' @return The rows of `profile` for the branch with added columns
#'   `expected_mm`, `z`, `ellipticity_z` and `abnormal`. Attributes:
#'   `segments` (tibble with `start_mm`, `end_mm`, `extent_mm`, `max_z`,
#'   `max_diameter_mm`) and `external_contour_abnormality` (logical: any
#'   segment).
#' @references Starnes BW, Lundgren RS, Gunn M, et al. (2012). A new
#'   classification scheme for treating blunt aortic injury. *Journal of
#'   Vascular Surgery* 55(1):47-54. \doi{10.1016/j.jvs.2011.07.073}
#'
#'   Gunn ML, Lehnert BE, Lungren RS, et al. (2014). Minimal aortic injury
#'   of the thoracic aorta: imaging appearances and outcome. *Emergency
#'   Radiology* 21(3):227-233. \doi{10.1007/s10140-013-1187-8}
#' @seealso [vsc_aorta_reference()], [detect_pseudoaneurysm()],
#'   [grade_btai()]
#' @export
#' @examples
#' ves <- vsc_example("aorta", "vessels")
#' cl <- vessel_centerline(ves, label = 1)
#' prof <- vessel_profile(ves, cl, label = 1, resolution_mm = 1)
#' ca <- contour_abnormality(prof)
#' attr(ca, "segments")
#' plot_vessel_profile(ca)
contour_abnormality <- function(profile, branch = 1,
                                reference = c("taper", "aorta"),
                                z_threshold = 3, degree = 2L,
                                sd_floor_mm = NULL, min_extent_mm = 2,
                                scale = TRUE) {
  check_profile(profile)
  reference <- rlang::arg_match(reference)
  check_number(z_threshold, lower = 0)
  check_number(degree, lower = 0, upper = 5)
  check_number(min_extent_mm, lower = 0)
  sd_floor_mm <- sd_floor_mm %||% max(0.25, attr(profile, "resolution_mm") %||% 0)
  check_number(sd_floor_mm, lower = 0)
  pr <- profile[profile$branch == branch, ]
  if (nrow(pr) < 5L) {
    cli::cli_abort("Branch {branch} has fewer than 5 sections.",
                   class = "vascimagR_error_input")
  }
  s <- pr$arc_mm
  d <- pr$eq_diameter_mm
  if (reference == "taper") {
    f <- robust_fit(s, d, degree = as.integer(degree))
    expected <- f$fit
    sdv <- rep(max(f$scale, sd_floor_mm, na.rm = TRUE), length(s))
  } else {
    ref <- vsc_aorta_reference()
    pos <- (s - min(s)) / max(diff(range(s)), 1e-9)
    mu <- stats::approx(ref$position, ref$mean_mm, xout = pos, rule = 2)$y
    sdr <- stats::approx(ref$position, ref$sd_mm, xout = pos, rule = 2)$y
    k <- if (isTRUE(scale)) stats::median(d / mu, na.rm = TRUE) else 1
    expected <- k * mu
    sdv <- pmax(k * sdr, sd_floor_mm)
  }
  z <- (d - expected) / sdv
  el <- pr$ellipticity
  fe <- robust_fit(s, el, degree = 0L)
  el_scale <- max(fe$scale, 0.02, na.rm = TRUE)
  ez <- (el - fe$fit) / el_scale
  abnormal <- (z > z_threshold) | (ez > z_threshold & z > 0)
  abnormal[is.na(abnormal)] <- FALSE
  runs <- true_runs(abnormal)
  seg <- tibble::tibble(
    start_mm = s[runs$start], end_mm = s[runs$end],
    extent_mm = s[runs$end] - s[runs$start],
    max_z = vapply(seq_len(nrow(runs)), function(r) max(z[runs$start[r]:runs$end[r]]), numeric(1)),
    max_diameter_mm = vapply(seq_len(nrow(runs)), function(r) max(pr$max_diameter_mm[runs$start[r]:runs$end[r]]), numeric(1))
  )
  seg <- seg[seg$extent_mm >= min_extent_mm, ]
  keep_ab <- rep(FALSE, length(abnormal))
  for (r in seq_len(nrow(runs))) {
    if ((s[runs$end[r]] - s[runs$start[r]]) >= min_extent_mm) {
      keep_ab[runs$start[r]:runs$end[r]] <- TRUE
    }
  }
  pr$expected_mm <- expected
  pr$z <- z
  pr$ellipticity_z <- ez
  pr$abnormal <- keep_ab
  attr(pr, "segments") <- seg
  attr(pr, "external_contour_abnormality") <- nrow(seg) > 0L
  pr
}

#' Normal Aortic Diameter Along the Aorta
#'
#' The reference curve used by [contour_abnormality()] with `reference =
#' "aorta"`: mean and standard deviation of the equivalent aortic diameter
#' at 39 positions along the aorta, from 2.5 % to 97.5 % of the way from
#' the aortic root (position 0) to the bifurcation (position 1); the end
#' sections are left out because the ends of a mask narrow the measured
#' sections, and [contour_abnormality()] carries the end values on to 0
#' and 1. The curve was measured by [vessel_centerline()] and
#' [vessel_profile()] on aorta masks of the TotalSegmentator dataset
#' (Wasserthal et al. 2023; CC BY 4.0). Only the fitted summary is shipped,
#' no image data. How it was made, on which cases, and how it compares
#' with other data is recorded in the package source
#' (`validation/v2-aorta-reference.R` and `validation/README.md`).
#'
#' The cases are adults scanned for many reasons and are not screened for
#' aortic disease; the curve describes typical aortas, not a healthy
#' population norm.
#'
#' @return Tibble with `position`, `mean_mm`, `sd_mm`, `n` and the
#'   attribute `provenance`.
#' @references Wasserthal J, Breit HC, Meyer MT, et al. (2023).
#'   TotalSegmentator: robust segmentation of 104 anatomic structures in CT
#'   images. *Radiology: Artificial Intelligence* 5(5):e230024.
#'   \doi{10.1148/ryai.230024}
#' @export
#' @examples
#' ref <- vsc_aorta_reference()
#' head(ref)
#' attr(ref, "provenance")
vsc_aorta_reference <- function() {
  file <- system.file("extdata", "reference", "aorta_diameter.csv",
                      package = "vascimagR", mustWork = TRUE)
  out <- readr::read_csv(file, show_col_types = FALSE, comment = "#")
  hdr <- readLines(file, warn = FALSE)
  attr(out, "provenance") <- sub("^#\\s*", "", hdr[startsWith(hdr, "#")])
  out
}

#' Intimal Flap or Intraluminal Filling Defect
#'
#' Finds low-attenuation structures inside an opacified vessel lumen, the
#' CT appearance of an intimal flap, a dissection membrane or an
#' intraluminal thrombus, and measures their length. The length
#' separates an intimal tear (< 10 mm) from a large intimal flap
#' (>= 10 mm) in the Harborview grades and grade I from grade II in the
#' Vancouver grades (> 1 cm), see [grade_btai()].
#'
#' Voxels of the lumen mask are candidates when their attenuation is more
#' than `k` robust standard deviations (scaled median absolute deviation)
#' below the median attenuation of the lumen. Voxels within `rim_mm` of
#' the lumen edge are ignored, because partial volume with the vessel wall
#' darkens them everywhere. Candidate voxels are grouped into connected
#' parts (26-neighbourhood); parts with fewer than `min_voxels` voxels are
#' noise. Segmentations often leave the flap out of the lumen mask; then
#' close the mask first with `close_mm` (a ball of that radius), which
#' fills thin gaps such as the membrane between true and false lumen.
#'
#' Each part is measured by its largest dimension (`length_mm`: the extent
#' along its first principal axis plus one voxel) and by its extent along
#' the centerline (`arc_extent_mm`, when a centerline is given). The
#' Harborview definition reads "length or width", so `length_mm` is the
#' value to grade with.
#'
#' The constants `k`, `rim_mm` and `min_voxels` are tuning values of this
#' detector, not clinical thresholds; report them with results.
#'
#' @param image CT angiogram (`vsc_image`, NIfTI path or array).
#' @param lumen Lumen mask on the grid of `image`.
#' @param centerline Optional `vsc_centerline` of the lumen.
#' @param label Integer or `NULL`. Label(s) of the lumen in a label map.
#' @param k Numeric. Default 3.
#' @param rim_mm Numeric. Default the largest voxel dimension.
#' @param min_voxels Integer. Default 5.
#' @param close_mm Numeric. Closing radius for the lumen mask. Default 0.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per candidate, largest first: `component`,
#'   `n_voxels`, `volume_mm3`, `length_mm`, `arc_extent_mm`, `arc_start_mm`,
#'   `arc_end_mm`, `branch`, `mean_hu`, `x`, `y`, `z` (centroid). Attributes
#'   `lumen_hu` (median) and `lumen_sd` (robust SD), and `mask`, a
#'   `vsc_image` with the candidates numbered as in `component`.
#' @references Starnes BW, Lundgren RS, Gunn M, et al. (2012). A new
#'   classification scheme for treating blunt aortic injury. *Journal of
#'   Vascular Surgery* 55(1):47-54. \doi{10.1016/j.jvs.2011.07.073}
#'
#'   Lamarche Y, Berger FH, Nicolaou S, et al. (2012). Vancouver simplified
#'   grading system with computed tomographic angiography for blunt aortic
#'   injury. *Journal of Thoracic and Cardiovascular Surgery*
#'   144(2):347-354. \doi{10.1016/j.jtcvs.2011.10.011}
#' @export
#' @examples
#' ct <- vsc_example("aorta")
#' ves <- vsc_example("aorta", "vessels")
#' cl <- vessel_centerline(ves, label = 1)
#' fl <- flap_length(ct, ves, cl, label = 1)
#' fl
#' vsc_example_truth("geometry")
flap_length <- function(image, lumen, centerline = NULL, label = NULL, k = 3,
                        rim_mm = NULL, min_voxels = 5L, close_mm = 0,
                        pixdim = NULL) {
  img <- resolve_image(image, pixdim)
  lum <- resolve_paired_image(lumen, img, arg = "lumen")
  sel <- mask_select(lum$data, label)
  if (!any(sel)) {
    cli::cli_abort("{.arg lumen} has no foreground voxels.",
                   class = "vascimagR_error_input")
  }
  pd <- img$pixdim
  rim_mm <- rim_mm %||% max(pd)
  check_number(k, lower = 0)
  check_number(rim_mm, lower = 0)
  check_number(close_mm, lower = 0)
  check_number(min_voxels, lower = 1)
  if (!is.null(centerline)) {
    check_centerline(centerline)
    assert_centerline_grid(centerline, img)
  }
  if (close_mm > 0) sel <- close_mm(sel, close_mm, pd)
  dt <- inside_distance(sel, pd)
  core <- sel & dt > rim_mm
  if (!any(core)) core <- sel
  hu <- img$data
  lumen_hu <- stats::median(hu[core], na.rm = TRUE)
  lumen_sd <- stats::mad(hu[core], na.rm = TRUE)
  cand <- core & !is.na(hu) & hu < lumen_hu - k * lumen_sd
  dim(cand) <- dim(sel)
  comp <- label_components(cand, connectivity = 26L)
  sizes <- tabulate(comp[comp > 0])
  keep <- which(sizes >= min_voxels)
  empty <- tibble::tibble(component = integer(), n_voxels = integer(),
                          volume_mm3 = numeric(), length_mm = numeric(),
                          arc_extent_mm = numeric(), arc_start_mm = numeric(),
                          arc_end_mm = numeric(), branch = integer(),
                          mean_hu = numeric(), x = numeric(), y = numeric(),
                          z = numeric())
  out_mask <- array(0L, dim(sel))
  if (!length(keep)) {
    res <- empty
  } else {
    keep <- keep[order(-sizes[keep])]
    vox <- voxel_volume_mm3(img)
    clp <- if (!is.null(centerline)) as.matrix(centerline$points[, c("x", "y", "z")])
    rows <- lapply(seq_along(keep), function(r) {
      idx <- which(comp == keep[r])
      out_mask[idx] <<- r
      ijk <- arrayInd(idx, dim(sel))
      w <- t(img$affine[1:3, 1:3] %*% (t(ijk) - 1) + img$affine[1:3, 4])
      len <- principal_extent(w) + max(pd)
      arc <- c(NA_real_, NA_real_)
      br <- NA_integer_
      if (!is.null(clp)) {
        nn <- RANN::nn2(clp, w, k = 1)$nn.idx[, 1]
        brs <- centerline$points$branch[nn]
        br <- as.integer(names(which.max(table(brs))))
        a <- centerline$points$arc_mm[nn][brs == br]
        arc <- range(a)
      }
      tibble::tibble(component = r, n_voxels = length(idx),
                     volume_mm3 = length(idx) * vox, length_mm = len,
                     arc_extent_mm = arc[2] - arc[1] +
                       if (!is.na(arc[1])) centerline$settings$spacing_mm else 0,
                     arc_start_mm = arc[1], arc_end_mm = arc[2], branch = br,
                     mean_hu = mean(hu[idx]), x = mean(w[, 1]),
                     y = mean(w[, 2]), z = mean(w[, 3]))
    })
    res <- dplyr::bind_rows(rows)
  }
  attr(res, "lumen_hu") <- lumen_hu
  attr(res, "lumen_sd") <- lumen_sd
  attr(res, "mask") <- new_vsc_image(out_mask, img$pixdim, img$affine, NA_character_)
  res
}

#' Detect Pseudoaneurysms and Other Outpouchings of a Vessel
#'
#' Finds saccular pseudoaneurysms, contained ruptures and other
#' outpouchings of a vessel lumen and estimates their volume.
#'
#' Outpouchings are the segments flagged by [contour_abnormality()] (taper
#' reference): sections whose equivalent diameter or ellipticity is well
#' above the robust fit of the vessel's own course. Each segment is
#' widened on both sides as long as the section area stays above the
#' expected area, and its volume is the integral of the excess
#' cross-sectional area (measured minus expected area) over the arc
#' length. This volume does not depend on where exactly the centerline
#' runs through the sac (a large sac pulls the centerline towards it).
#' It tends to underestimate: on the bundled phantoms it was 11 % (aortic
#' sac) and 23 % (small carotid sac) below the voxel count of the sac,
#' because sections are cut orthogonal to the centerline and the expected
#' area is fitted through the slightly widened sections next to the sac.
#'
#' The `mask` attribute marks, for visual checks, the lumen voxels within
#' each segment that lie beyond the expected radius from the centerline;
#' near a large sac it is approximate for the reason above. Side branches
#' that are not part of the centerline (pruned stubs) and branch origins
#' are also outpouchings by this definition: compare the candidates with
#' the image.
#'
#' @param mask Vessel lumen mask (`vsc_image`, NIfTI path or array)
#'   including the pseudoaneurysm sac.
#' @param centerline A `vsc_centerline` of the vessel.
#' @param profile Optional profile from [vessel_profile()]; computed when
#'   `NULL`.
#' @param label Integer or `NULL`. Label(s) of the vessel in a label map.
#' @param branch Integer vector or `NULL` (all branches).
#' @param z_threshold,min_extent_mm Passed to [contour_abnormality()].
#'   Defaults 3 and 2 mm.
#' @param min_volume_mm3 Numeric. Smallest outpouching reported. Default
#'   0.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per candidate, largest first: `component`,
#'   `branch`, `start_mm`, `end_mm`, `arc_mm` (section with the largest
#'   excess), `volume_mm3`, `volume_ml`, `max_z`, `max_diameter_mm`,
#'   `expected_diameter_mm` (at `arc_mm`), `x`, `y`, `z` (centerline point
#'   at `arc_mm`). Attribute `mask`, a `vsc_image` with the candidate
#'   voxels numbered as in `component`.
#' @seealso [contour_abnormality()], [extravasation_dynamics()] for
#'   pseudoaneurysms of solid organs on multiphase CT
#' @export
#' @examples
#' ves <- vsc_example("carotid", "vessels")
#' cl <- vessel_centerline(ves, label = 2)
#' detect_pseudoaneurysm(ves, cl, label = 2)
#' vsc_example_truth("geometry")
detect_pseudoaneurysm <- function(mask, centerline, profile = NULL,
                                  label = NULL, branch = NULL,
                                  z_threshold = 3, min_extent_mm = 2,
                                  min_volume_mm3 = 0, pixdim = NULL) {
  check_centerline(centerline)
  img <- resolve_mask(mask, pixdim, label)
  assert_centerline_grid(centerline, img)
  check_number(min_volume_mm3, lower = 0)
  if (is.null(profile)) {
    profile <- vessel_profile(img, centerline, branch = branch)
  }
  check_profile(profile)
  branches <- branch %||% unique(profile$branch)
  pts <- centerline$points
  found <- list()
  for (b in branches) {
    pr <- profile[profile$branch == b, ]
    if (nrow(pr) < 5L) next
    ca <- contour_abnormality(profile, branch = b, z_threshold = z_threshold,
                              min_extent_mm = min_extent_mm)
    seg <- attr(ca, "segments")
    if (!nrow(seg)) next
    a_exp <- pi * (ca$expected_mm / 2)^2
    excess <- ca$area_mm2 - a_exp
    s <- ca$arc_mm
    for (r in seq_len(nrow(seg))) {
      i0 <- which(s == seg$start_mm[r])[1]
      i1 <- which(s == seg$end_mm[r])[1]
      while (i0 > 1L && excess[i0 - 1L] > 0) i0 <- i0 - 1L
      while (i1 < length(s) && excess[i1 + 1L] > 0) i1 <- i1 + 1L
      ii <- i0:i1
      ex <- pmax(excess[ii], 0)
      vol <- if (length(ii) > 1L) sum(diff(s[ii]) * (utils::head(ex, -1) + ex[-1]) / 2) else
        ex * (centerline$settings$spacing_mm)
      pk <- ii[which.max(ex)]
      found[[length(found) + 1L]] <- tibble::tibble(
        branch = as.integer(b), start_mm = s[i0], end_mm = s[i1],
        arc_mm = s[pk], volume_mm3 = vol, volume_ml = vol / 1000,
        max_z = max(ca$z[ii]), max_diameter_mm = max(ca$max_diameter_mm[ii]),
        expected_diameter_mm = ca$expected_mm[pk],
        x = ca$x[pk], y = ca$y[pk], z = ca$z[pk],
        .exp = list(stats::setNames(ca$expected_mm / 2, s)))
    }
  }
  out_mask <- array(0L, dim(img$data))
  if (!length(found)) {
    res <- tibble::tibble(component = integer(), branch = integer(),
                          start_mm = numeric(), end_mm = numeric(),
                          arc_mm = numeric(), volume_mm3 = numeric(),
                          volume_ml = numeric(), max_z = numeric(),
                          max_diameter_mm = numeric(),
                          expected_diameter_mm = numeric(), x = numeric(),
                          y = numeric(), z = numeric())
    attr(res, "mask") <- new_vsc_image(out_mask, img$pixdim, img$affine, NA_character_)
    return(res)
  }
  res <- dplyr::bind_rows(found)
  res <- res[res$volume_mm3 >= min_volume_mm3, ]
  res <- res[order(-res$volume_mm3), ]
  # voxel mask for display
  lin <- which(img$data)
  w <- t(img$affine[1:3, 1:3] %*% (t(arrayInd(lin, dim(img$data))) - 1) +
           img$affine[1:3, 4])
  clp <- as.matrix(pts[, c("x", "y", "z")])
  nn <- RANN::nn2(clp, w, k = 1)$nn.idx[, 1]
  dv <- w - clp[nn, , drop = FALSE]
  tg <- as.matrix(pts[nn, c("tx", "ty", "tz")])
  along <- rowSums(dv * tg)
  radial <- sqrt(pmax(rowSums(dv^2) - along^2, 0))
  for (r in seq_len(nrow(res))) {
    in_seg <- pts$branch[nn] == res$branch[r] &
      pts$arc_mm[nn] >= res$start_mm[r] & pts$arc_mm[nn] <= res$end_mm[r]
    rexp <- res$.exp[[r]]
    r_here <- rexp[match(as.character(pts$arc_mm[nn]), names(rexp))]
    sel <- in_seg & !is.na(r_here) & radial > r_here & out_mask[lin] == 0L
    out_mask[lin[sel]] <- r
  }
  res$.exp <- NULL
  res <- tibble::tibble(component = seq_len(nrow(res)), res)
  attr(res, "mask") <- new_vsc_image(out_mask, img$pixdim, img$affine, NA_character_)
  res
}

# Extent of a point cloud along its first principal axis.
principal_extent <- function(w) {
  if (nrow(w) < 2L) return(0)
  cw <- sweep(w, 2, colMeans(w))
  ev <- eigen(crossprod(cw), symmetric = TRUE)$vectors[, 1]
  diff(range(cw %*% ev))
}
