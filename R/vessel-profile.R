#' Diameter and Area Profile Along a Vessel
#'
#' Measures the vessel lumen on planes orthogonal to the centerline at
#' every centerline point: cross-sectional area, the diameter of the
#' circle with the same area, the minimum and maximum diameter (minimum
#' and maximum caliper width over 36 directions) and the ellipticity
#' (maximum over minimum diameter). With a CT image it also gives the mean
#' attenuation of the cross-section.
#'
#' Each plane is a square grid of `plane_mm` x `plane_mm` sampled every
#' `resolution_mm`; the mask is interpolated trilinearly and thresholded
#' at 0.5, which places the boundary between voxel centres as in the voxel
#' mask itself. Only the connected part of the section that contains the
#' centerline point (or the part nearest to it) is measured, so a
#' neighbouring vessel cut by the same plane does not count. A section
#' with no lumen at all has area 0 (an occlusion); a section that touches
#' the edge of the plane is flagged in `truncated` (enlarge `plane_mm`).
#' Sections near a bifurcation are oblique to the side branch and are
#' best ignored there.
#'
#' @param mask Vessel lumen mask (`vsc_image`, NIfTI path or array), on the
#'   grid the centerline was computed from.
#' @param centerline A `vsc_centerline` from [vessel_centerline()].
#' @param image Optional CT image on the same grid, for `mean_hu`.
#' @param label Integer or `NULL`. Label(s) of the vessel in a label map.
#' @param branch Integer vector or `NULL` (all branches).
#' @param plane_mm Numeric. Side length of the sampling plane. Default
#'   four times the largest centerline radius plus 4 voxels.
#' @param resolution_mm Numeric. Sampling step in the plane. Default half
#'   the smallest voxel dimension.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per centerline point: `branch`, `index`,
#'   `arc_mm`, `x`, `y`, `z`, `area_mm2`, `eq_diameter_mm`,
#'   `min_diameter_mm`, `max_diameter_mm`, `ellipticity`, `mean_hu`
#'   (`NA` without image) and `truncated`. Attribute `resolution_mm`.
#' @seealso [stenosis_percent()], [contour_abnormality()],
#'   [plot_vessel_profile()]
#' @export
#' @examples
#' car <- vsc_example("carotid", "vessels")
#' cl <- vessel_centerline(car, label = 2)
#' prof <- vessel_profile(car, cl, label = 2)
#' prof[, c("arc_mm", "eq_diameter_mm", "ellipticity")]
#' plot_vessel_profile(prof)
vessel_profile <- function(mask, centerline, image = NULL, label = NULL,
                           branch = NULL, plane_mm = NULL,
                           resolution_mm = NULL, pixdim = NULL) {
  check_centerline(centerline)
  img <- resolve_mask(mask, pixdim, label)
  assert_centerline_grid(centerline, img)
  ct <- NULL
  if (!is.null(image)) {
    ct <- resolve_paired_image(image, img, arg = "image")
  }
  pd <- img$pixdim
  resolution_mm <- resolution_mm %||% (min(pd) / 2)
  plane_mm <- plane_mm %||% (4 * max(centerline$points$radius_mm, 1) + 4 * max(pd))
  check_number(resolution_mm, lower = 1e-6)
  check_number(plane_mm, lower = resolution_mm)
  pts <- centerline$points
  if (!is.null(branch)) {
    if (!all(branch %in% centerline$branches$branch)) {
      cli::cli_abort("{.arg branch} must be among {centerline$branches$branch}.",
                     class = "vascimagR_error_input")
    }
    pts <- pts[pts$branch %in% branch, ]
  }
  m <- array(as.numeric(img$data), dim(img$data))
  inv <- solve(img$affine)
  half <- floor(plane_mm / (2 * resolution_mm))
  g <- seq(-half, half) * resolution_mm
  ng <- length(g)
  gu <- rep(g, times = ng)
  gv <- rep(g, each = ng)
  theta <- seq(0, pi, length.out = 37)[-37]
  centre <- (ng * ng + 1) / 2
  t_ <- as.matrix(pts[, c("tx", "ty", "tz")])
  u_ <- as.matrix(pts[, c("nx", "ny", "nz")])
  v_ <- cross3(t_, u_)
  res <- matrix(NA_real_, nrow(pts), 6)
  for (i in seq_len(nrow(pts))) {
    p <- c(pts$x[i], pts$y[i], pts$z[i])
    w <- cbind(p[1] + gu * u_[i, 1] + gv * v_[i, 1],
               p[2] + gu * u_[i, 2] + gv * v_[i, 2],
               p[3] + gu * u_[i, 3] + gv * v_[i, 3])
    ix <- world_to_index(w, inv)
    val <- interp_trilinear(m, ix, outside = 0)
    fg <- val >= 0.5
    if (!any(fg)) {
      res[i, ] <- c(0, 0, 0, 0, NA, 0)
      next
    }
    comp <- label_components(array(fg, c(ng, ng, 1L)), connectivity = 6L)
    cv <- as.vector(comp)
    keep <- cv[centre]
    if (keep == 0L) {
      cand <- which(cv > 0)
      keep <- cv[cand[which.min(gu[cand]^2 + gv[cand]^2)]]
    }
    sel <- cv == keep
    area <- sum(sel) * resolution_mm^2
    su <- gu[sel]
    sv <- gv[sel]
    widths <- vapply(theta, function(a) {
      pr <- su * cos(a) + sv * sin(a)
      diff(range(pr)) + resolution_mm
    }, numeric(1))
    trunc <- any(abs(su) >= half * resolution_mm - 1e-9 |
                   abs(sv) >= half * resolution_mm - 1e-9)
    hu <- NA_real_
    if (!is.null(ct)) {
      hu <- mean(interp_trilinear(ct$data, ix[sel, , drop = FALSE]), na.rm = TRUE)
    }
    res[i, ] <- c(area, min(widths), max(widths), hu, NA, trunc)
  }
  out <- tibble::tibble(
    branch = pts$branch, index = pts$index, arc_mm = pts$arc_mm,
    x = pts$x, y = pts$y, z = pts$z,
    area_mm2 = res[, 1],
    eq_diameter_mm = 2 * sqrt(res[, 1] / pi),
    min_diameter_mm = res[, 2],
    max_diameter_mm = res[, 3],
    ellipticity = ifelse(res[, 2] > 0, res[, 3] / res[, 2], NA_real_),
    mean_hu = res[, 4],
    truncated = res[, 6] == 1
  )
  attr(out, "resolution_mm") <- resolution_mm
  out
}

#' Percent Luminal Narrowing
#'
#' Finds the narrowest cross-section of a vessel in a profile from
#' [vessel_profile()] and expresses its narrowing relative to a reference.
#' The definition of the reference matters, and the Denver (Biffl) grading
#' scale does not state one, so three are offered:
#'
#' - `"nascet_like"`: \eqn{(1 - d_{min} / d_{distal}) \times 100}, with the
#'   reference diameter the median diameter of a segment of normal vessel
#'   distal to the narrowing (from `ref_offset_mm` to `ref_offset_mm +
#'   ref_length_mm` beyond it), as in the NASCET method for the carotid
#'   artery (North American Symptomatic Carotid Endarterectomy Trial
#'   Collaborators 1991; on CTA see Bartlett et al. 2006).
#' - `"local_reference"`: the reference is the median diameter of the
#'   segments on both sides (proximal and distal) at the same distance.
#' - `"area"`: \eqn{(1 - A_{min} / A_{ref}) \times 100} with cross-sectional
#'   areas and the two-sided reference.
#'
#' Diameters are equivalent-circle diameters by default; `diameter =
#' "min"` uses the minimum caliper width, closer to a minimal lumen
#' diameter on an angiographic projection but noisier. The first and last
#' `trim_mm` of the branch are not searched (sections at the ends of a
#' mask are unreliable). Give `at_mm` to measure at a chosen position
#' instead of the narrowest one.
#'
#' @param profile Tibble from [vessel_profile()].
#' @param branch Integer. Branch to analyse. Default 1.
#' @param method Character. `"nascet_like"` (default), `"local_reference"`
#'   or `"area"`.
#' @param diameter Character. `"equivalent"` (default) or `"min"`.
#' @param ref_offset_mm,ref_length_mm Numeric. Start (distance from the
#'   narrowest point) and length of the reference segment(s). Defaults 10
#'   and 10 mm.
#' @param distal Character. Direction of blood flow along the arc length:
#'   `"increasing"` (default; the centerline starts proximally) or
#'   `"decreasing"`.
#' @param trim_mm Numeric. Length excluded at both ends. Default 5.
#' @param at_mm Numeric or `NULL`. Arc length to measure at.
#' @return One-row tibble: `branch`, `method`, `at_mm`, `x`, `y`, `z`,
#'   `minimum` (diameter in mm or area in mm^2), `reference`, `percent`
#'   (negative values mean the section is wider than the reference) and
#'   `n_reference` (sections in the reference).
#' @references North American Symptomatic Carotid Endarterectomy Trial
#'   Collaborators (1991). Beneficial effect of carotid endarterectomy in
#'   symptomatic patients with high-grade carotid stenosis. *New England
#'   Journal of Medicine* 325(7):445-453.
#'   \doi{10.1056/NEJM199108153250701}
#'
#'   Bartlett ES, Walters TD, Symons SP, Fox AJ (2006). Quantification of
#'   carotid stenosis on CT angiography. *American Journal of
#'   Neuroradiology* 27(1):13-19.
#'
#'   Biffl WL, Moore EE, Offner PJ, et al. (1999). Blunt carotid arterial
#'   injuries: implications of a new grading scale. *Journal of Trauma*
#'   47(5):845-853. \doi{10.1097/00005373-199911000-00004}
#' @seealso [grade_biffl()]
#' @export
#' @examples
#' car <- vsc_example("carotid", "vessels")
#' cl <- vessel_centerline(car, label = 2)
#' prof <- vessel_profile(car, cl, label = 2)
#' stenosis_percent(prof)
#' stenosis_percent(prof, method = "area")
#' vsc_example_truth("geometry")
stenosis_percent <- function(profile, branch = 1,
                             method = c("nascet_like", "local_reference", "area"),
                             diameter = c("equivalent", "min"),
                             ref_offset_mm = 10, ref_length_mm = 10,
                             distal = c("increasing", "decreasing"),
                             trim_mm = 5, at_mm = NULL) {
  check_profile(profile)
  method <- rlang::arg_match(method)
  diameter <- rlang::arg_match(diameter)
  distal <- rlang::arg_match(distal)
  check_number(ref_offset_mm, lower = 0)
  check_number(ref_length_mm, lower = 1e-6)
  check_number(trim_mm, lower = 0)
  check_number(at_mm, allow_null = TRUE)
  pr <- profile[profile$branch == branch, ]
  if (nrow(pr) < 3L) {
    cli::cli_abort("Branch {branch} has fewer than 3 sections.",
                   class = "vascimagR_error_input")
  }
  val <- if (method == "area") pr$area_mm2 else if (diameter == "min")
    pr$min_diameter_mm else pr$eq_diameter_mm
  s <- pr$arc_mm
  if (is.null(at_mm)) {
    ok <- s >= min(s) + trim_mm & s <= max(s) - trim_mm & is.finite(val)
    if (!any(ok)) {
      cli::cli_abort("No section left after trimming {trim_mm} mm at both ends.",
                     class = "vascimagR_error_input")
    }
    i <- which(ok)[which.min(val[ok])]
  } else {
    i <- which.min(abs(s - at_mm))
  }
  sgn <- if (distal == "increasing") 1 else -1
  dist <- (s - s[i]) * sgn
  win_d <- dist >= ref_offset_mm & dist <= ref_offset_mm + ref_length_mm
  win_p <- -dist >= ref_offset_mm & -dist <= ref_offset_mm + ref_length_mm
  ref_sel <- if (method == "nascet_like") win_d else (win_d | win_p)
  ref_sel <- ref_sel & is.finite(val)
  ref <- if (any(ref_sel)) stats::median(val[ref_sel]) else NA_real_
  if (!any(ref_sel)) {
    cli::cli_warn("No reference sections {ref_offset_mm}-{ref_offset_mm + ref_length_mm} mm from the narrowest point; percent is NA.",
                  class = "vascimagR_warning_reference")
  }
  tibble::tibble(
    branch = as.integer(branch), method = method, at_mm = s[i],
    x = pr$x[i], y = pr$y[i], z = pr$z[i],
    minimum = val[i], reference = ref,
    percent = (1 - val[i] / ref) * 100,
    n_reference = sum(ref_sel)
  )
}

#' Plot a Vessel Diameter Profile
#'
#' Draws the equivalent, minimum and maximum diameters along the arc
#' length of one branch, optionally with the expected diameter and the
#' abnormal sections from [contour_abnormality()].
#'
#' @param profile Tibble from [vessel_profile()] or
#'   [contour_abnormality()].
#' @param branch Integer. Branch to draw. Default 1.
#' @param mark_mm Numeric or `NULL`. Arc lengths to mark with a vertical
#'   line (e.g. the narrowest point from [stenosis_percent()]).
#' @return A ggplot.
#' @export
#' @examples
#' car <- vsc_example("carotid", "vessels")
#' cl <- vessel_centerline(car, label = 2)
#' prof <- vessel_profile(car, cl, label = 2)
#' plot_vessel_profile(prof, mark_mm = stenosis_percent(prof)$at_mm)
plot_vessel_profile <- function(profile, branch = 1, mark_mm = NULL) {
  check_profile(profile)
  pr <- profile[profile$branch == branch, ]
  long <- rbind(
    data.frame(arc_mm = pr$arc_mm, value = pr$eq_diameter_mm, what = "equivalent"),
    data.frame(arc_mm = pr$arc_mm, value = pr$min_diameter_mm, what = "minimum"),
    data.frame(arc_mm = pr$arc_mm, value = pr$max_diameter_mm, what = "maximum")
  )
  long$what <- factor(long$what, c("maximum", "equivalent", "minimum"))
  p <- ggplot2::ggplot(long, ggplot2::aes(.data$arc_mm, .data$value)) +
    ggplot2::geom_line(ggplot2::aes(colour = .data$what, linewidth = .data$what)) +
    ggplot2::scale_colour_manual(
      values = c(maximum = "#E8A598", equivalent = "#B03A48", minimum = "#6C3A5C"),
      name = "Diameter") +
    ggplot2::scale_linewidth_manual(
      values = c(maximum = 0.5, equivalent = 1, minimum = 0.5), guide = "none")
  if ("expected_mm" %in% names(pr)) {
    p <- p + ggplot2::geom_line(
      data = data.frame(arc_mm = pr$arc_mm, value = pr$expected_mm),
      linetype = "dashed", colour = "grey35")
    if ("abnormal" %in% names(pr) && any(pr$abnormal, na.rm = TRUE)) {
      ab <- pr[pr$abnormal %in% TRUE, ]
      p <- p + ggplot2::geom_point(
        data = data.frame(arc_mm = ab$arc_mm, value = ab$eq_diameter_mm),
        colour = "#B03A48", size = 1.6, shape = 21, fill = "white")
    }
  }
  if (!is.null(mark_mm)) {
    p <- p + ggplot2::geom_vline(xintercept = mark_mm, linetype = "dotted")
  }
  p + ggplot2::labs(x = "Arc length (mm)", y = "Diameter (mm)") +
    theme_vsc()
}

check_profile <- function(profile, call = rlang::caller_env()) {
  need <- c("branch", "arc_mm", "area_mm2", "eq_diameter_mm",
            "min_diameter_mm", "max_diameter_mm")
  if (!is.data.frame(profile) || !all(need %in% names(profile))) {
    cli::cli_abort("{.arg profile} must be a profile from {.fn vessel_profile}.",
                   class = "vascimagR_error_input", call = call)
  }
  invisible(profile)
}

assert_centerline_grid <- function(centerline, img, call = rlang::caller_env()) {
  g <- centerline$grid
  if (!identical(as.integer(g$dim), as.integer(dim(img$data))) ||
      max(abs(g$affine - img$affine)) > 1e-5) {
    cli::cli_abort("The mask is not on the grid the centerline was computed from.",
                   class = "vascimagR_error_input", call = call)
  }
  invisible(TRUE)
}
