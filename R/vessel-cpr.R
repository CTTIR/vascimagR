#' Curved Planar Reformation Along a Vessel
#'
#' Resamples a CT image along a vessel centerline so that the whole vessel
#' appears in one image, the standard way to read CT angiography of a
#' tortuous artery.
#'
#' - `type = "straightened"`: each row of the image is a line through a
#'   centerline point, orthogonal to the vessel, in the direction of the
#'   rotation-minimising normal of the centerline turned by `angle`
#'   degrees about the tangent. The vessel becomes a straight band; rows
#'   are spaced by the arc length, so lengths along the vessel are true.
#'   Turn `angle` (e.g. 0, 45, 90, 135) to look at the wall from other
#'   sides.
#' - `type = "projected"`: the classic curved planar reformation with a
#'   fixed viewing direction (`view`, default anterior to posterior). Each
#'   centerline point is projected onto the screen plane and a line through
#'   it, parallel to the screen's horizontal axis, is sampled. The vessel
#'   keeps its course as seen from the viewing direction; lengths along it
#'   are foreshortened where it runs towards the viewer.
#'
#' Values are interpolated trilinearly; samples outside the image are
#' `NA`.
#'
#' @param image CT image (`vsc_image`, NIfTI path or array).
#' @param centerline A `vsc_centerline` on the grid of `image`.
#' @param branch Integer. Branch to reformat. Default 1.
#' @param type Character. `"straightened"` (default) or `"projected"`.
#' @param width_mm Numeric. Width of the image across the vessel. Default
#'   six times the largest radius of the branch, at least 20 mm.
#' @param resolution_mm Numeric. Pixel size of the reformation. Default
#'   the smallest voxel dimension.
#' @param angle Numeric. Rotation of the sampling line about the tangent,
#'   in degrees (straightened only). Default 0.
#' @param view Numeric vector of length 3. Viewing direction for
#'   `"projected"` (world RAS). Default `c(0, -1, 0)` (from anterior).
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A `vsc_cpr`: list with `data` (matrix: rows along the vessel,
#'   columns across), `row_mm`, `col_mm` (coordinates in mm), `type` and,
#'   for straightened images, `arc_mm` per row.
#' @references Kanitsar A, Fleischmann D, Wegenkittl R, Felkel P, Gröller
#'   ME (2002). CPR - curved planar reformation. *Proceedings of IEEE
#'   Visualization 2002*, 37-44. \doi{10.1109/VISUAL.2002.1183754}
#' @seealso [plot_cpr()], [vessel_centerline()]
#' @export
#' @examples
#' ct <- vsc_example("carotid")
#' cl <- vessel_centerline(vsc_example("carotid", "vessels"), label = 2)
#' cpr <- vessel_cpr(ct, cl)
#' plot_cpr(cpr)
vessel_cpr <- function(image, centerline, branch = 1,
                       type = c("straightened", "projected"),
                       width_mm = NULL, resolution_mm = NULL, angle = 0,
                       view = c(0, -1, 0), pixdim = NULL) {
  check_centerline(centerline)
  type <- rlang::arg_match(type)
  img <- resolve_image(image, pixdim)
  assert_centerline_grid(centerline, img)
  pts <- centerline_branch(centerline, branch)
  pd <- img$pixdim
  resolution_mm <- resolution_mm %||% min(pd)
  width_mm <- width_mm %||% max(20, 6 * max(pts$radius_mm))
  check_number(resolution_mm, lower = 1e-6)
  check_number(width_mm, lower = resolution_mm)
  check_number(angle)
  if (!is.numeric(view) || length(view) != 3L || all(view == 0)) {
    cli::cli_abort("{.arg view} must be a non-zero direction (3 numbers).",
                   class = "vascimagR_error_input")
  }
  inv <- solve(img$affine)
  arr <- img$data
  half <- floor(width_mm / (2 * resolution_mm))
  off <- seq(-half, half) * resolution_mm
  p <- as.matrix(pts[, c("x", "y", "z")])
  if (type == "straightened") {
    # resample the branch at the CPR resolution
    s <- pts$arc_mm
    st <- seq(0, max(s), by = resolution_mm)
    pp <- vapply(1:3, function(k) stats::approx(s, p[, k], xout = st)$y,
                 numeric(length(st)))
    tng <- polyline_tangents(pp)
    nrm <- transport_normals(tng)
    bin <- cross3(tng, nrm)
    a <- angle * pi / 180
    dirv <- nrm * cos(a) + bin * sin(a)
    w <- cbind(rep(pp[, 1], each = length(off)) + rep(off, nrow(pp)) * rep(dirv[, 1], each = length(off)),
               rep(pp[, 2], each = length(off)) + rep(off, nrow(pp)) * rep(dirv[, 2], each = length(off)),
               rep(pp[, 3], each = length(off)) + rep(off, nrow(pp)) * rep(dirv[, 3], each = length(off)))
    val <- interp_trilinear(arr, world_to_index(w, inv))
    data <- matrix(val, nrow = nrow(pp), byrow = TRUE)
    return(structure(list(data = data, row_mm = st, col_mm = off,
                          arc_mm = st, type = type, angle = angle),
                     class = "vsc_cpr"))
  }
  # projected: screen axes h (horizontal) and v (vertical)
  vw <- view / sqrt(sum(view^2))
  up <- c(0, 0, 1)
  if (abs(sum(up * vw)) > 0.95) up <- c(0, 1, 0)
  h <- c(up[2] * vw[3] - up[3] * vw[2], up[3] * vw[1] - up[1] * vw[3],
         up[1] * vw[2] - up[2] * vw[1])
  h <- h / sqrt(sum(h^2))
  vv <- up - sum(up * vw) * vw
  vv <- vv / sqrt(sum(vv^2))
  # dense curve so that every screen row is hit
  s <- pts$arc_mm
  st <- seq(0, max(s), by = resolution_mm / 4)
  pp <- vapply(1:3, function(k) stats::approx(s, p[, k], xout = st)$y,
               numeric(length(st)))
  ph <- drop(pp %*% h)
  pv <- drop(pp %*% vv)
  rows <- seq(floor(min(pv) / resolution_mm) - half,
              ceiling(max(pv) / resolution_mm) + half) * resolution_mm
  cols <- seq(floor(min(ph) / resolution_mm) - half,
              ceiling(max(ph) / resolution_mm) + half) * resolution_mm
  data <- matrix(NA_real_, length(rows), length(cols))
  ri <- round((pv - rows[1]) / resolution_mm) + 1
  for (r in unique(ri)) {
    k <- which(ri == r)
    k <- k[ceiling(length(k) / 2)]
    w <- cbind(pp[k, 1] + off * h[1], pp[k, 2] + off * h[2], pp[k, 3] + off * h[3])
    ci <- round((ph[k] + off - cols[1]) / resolution_mm) + 1
    okc <- ci >= 1 & ci <= length(cols)
    data[r, ci[okc]] <- interp_trilinear(arr, world_to_index(w[okc, , drop = FALSE], inv))
  }
  # top row = superior
  data <- data[nrow(data):1, , drop = FALSE]
  structure(list(data = data, row_mm = rev(rows), col_mm = cols,
                 type = type, view = vw),
            class = "vsc_cpr")
}

#' Plot a Curved Planar Reformation or a Maximum Intensity Projection
#'
#' `plot_cpr()` draws a reformation from [vessel_cpr()] with a CT window.
#' `plot_mip()` draws a maximum intensity projection (MIP) of a CT
#' angiogram along one axis, the overview image of CTA, optionally with a
#' mask outline and the projected centerline.
#'
#' @param cpr A `vsc_cpr` from [vessel_cpr()].
#' @param window Numeric vector `c(level, width)` in HU, or a preset:
#'   `"angio"` (level 200, width 700; a common display setting for CT
#'   angiography), `"soft_tissue"` (level 50, width 400) or `"bone"`
#'   (level 500, width 2000).
#' @param marks Numeric or `NULL`. Row positions (arc length in mm for a
#'   straightened CPR) to mark, e.g. the narrowest point.
#' @return A ggplot.
#' @export
#' @examples
#' ct <- vsc_example("aorta")
#' cl <- vessel_centerline(vsc_example("aorta", "vessels"), label = 1)
#' plot_cpr(vessel_cpr(ct, cl))
#' plot_mip(ct, centerline = cl)
plot_cpr <- function(cpr, window = "angio", marks = NULL) {
  if (!inherits(cpr, "vsc_cpr")) {
    cli::cli_abort("{.arg cpr} must come from {.fn vessel_cpr}.",
                   class = "vascimagR_error_input")
  }
  win <- resolve_window(window)
  df <- data.frame(
    row = rep(cpr$row_mm, times = ncol(cpr$data)),
    col = rep(cpr$col_mm, each = nrow(cpr$data)),
    value = as.vector(cpr$data)
  )
  df$grey <- pmin(pmax((df$value - (win[1] - win[2] / 2)) / win[2], 0), 1)
  ylab <- if (cpr$type == "straightened") "Arc length (mm)" else "Superior (mm)"
  p <- ggplot2::ggplot(df, ggplot2::aes(.data$col, .data$row, fill = .data$grey)) +
    ggplot2::geom_raster() +
    ggplot2::scale_fill_gradient(low = "black", high = "white",
                                 na.value = "black", guide = "none") +
    ggplot2::coord_fixed(expand = FALSE) +
    ggplot2::labs(x = "Across the vessel (mm)", y = ylab) +
    theme_vsc() +
    ggplot2::theme(panel.grid = ggplot2::element_blank())
  if (cpr$type == "straightened") {
    p <- p + ggplot2::scale_y_reverse()
  }
  if (!is.null(marks)) {
    p <- p + ggplot2::geom_hline(yintercept = marks, colour = "#E8A33D",
                                 linetype = "dashed")
  }
  p
}

#' @rdname plot_cpr
#' @param image CT image (`vsc_image`, NIfTI path or array).
#' @param axis Character. Projection direction: `"coronal"` (default,
#'   along anterior-posterior), `"sagittal"` or `"axial"`.
#' @param mask Optional label map on the grid of `image`; its projected
#'   outline is drawn.
#' @param centerline Optional `vsc_centerline` on the grid of `image`,
#'   drawn as projected lines (one colour per branch).
#' @param slab Integer vector of length 2 or `NULL`. Range of slices (in
#'   RAS order along the projection axis) to project; `NULL` uses all.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @export
plot_mip <- function(image, axis = c("coronal", "sagittal", "axial"),
                     window = "angio", mask = NULL, centerline = NULL,
                     slab = NULL, pixdim = NULL) {
  axis <- rlang::arg_match(axis)
  img <- resolve_image(image, pixdim)
  if (!is.null(centerline)) {
    check_centerline(centerline)
    assert_centerline_grid(centerline, img)
  }
  m <- NULL
  if (!is.null(mask)) m <- resolve_paired_image(mask, img, arg = "mask")
  ras <- reorient_ras(img)
  a <- c(coronal = 2L, sagittal = 1L, axial = 3L)[[axis]]
  arr <- ras$data
  d <- dim(arr)
  idx <- list(seq_len(d[1]), seq_len(d[2]), seq_len(d[3]))
  if (!is.null(slab)) {
    if (!is.numeric(slab) || length(slab) != 2L || any(slab < 1) || any(slab > d[a])) {
      cli::cli_abort("{.arg slab} must be two slice numbers between 1 and {d[a]}.",
                     class = "vascimagR_error_input")
    }
    idx[[a]] <- seq(slab[1], slab[2])
  }
  sub <- arr[idx[[1]], idx[[2]], idx[[3]], drop = FALSE]
  sub[is.na(sub)] <- -Inf
  proj <- apply(sub, setdiff(1:3, a), max)
  keep <- setdiff(1:3, a)
  # world coordinates of the two remaining RAS axes
  coord <- function(k, n) ras$affine[k, k] * (seq_len(n) - 1) + ras$affine[k, 4]
  h <- coord(keep[1], d[keep[1]])
  v <- coord(keep[2], d[keep[2]])
  win <- resolve_window(window)
  df <- data.frame(h = rep(h, times = length(v)), v = rep(v, each = length(h)),
                   value = as.vector(proj))
  df$grey <- pmin(pmax((df$value - (win[1] - win[2] / 2)) / win[2], 0), 1)
  labs_ax <- c("Right-left (mm)", "Posterior-anterior (mm)", "Inferior-superior (mm)")
  p <- ggplot2::ggplot(df, ggplot2::aes(.data$h, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$grey)) +
    ggplot2::scale_fill_gradient(low = "black", high = "white", guide = "none")
  if (!is.null(m)) {
    mr <- reorient_ras(m)$data
    mr <- mr[idx[[1]], idx[[2]], idx[[3]], drop = FALSE]
    mp <- apply(!is.na(mr) & mr != 0, keep, any)
    dm <- data.frame(h = rep(h, times = length(v)), v = rep(v, each = length(h)),
                     z = as.numeric(mp))
    p <- p + ggplot2::geom_contour(data = dm, ggplot2::aes(z = .data$z),
                                   breaks = 0.5, colour = "#E8A33D",
                                   linewidth = 0.4)
  }
  if (!is.null(centerline)) {
    pts <- centerline$points
    cl <- data.frame(h = c(pts$x, pts$y, pts$z)[(keep[1] - 1) * nrow(pts) + seq_len(nrow(pts))],
                     v = c(pts$x, pts$y, pts$z)[(keep[2] - 1) * nrow(pts) + seq_len(nrow(pts))],
                     branch = factor(pts$branch))
    p <- p + ggplot2::geom_path(data = cl, ggplot2::aes(group = .data$branch,
                                                        colour = .data$branch),
                                linewidth = 0.7) +
      ggplot2::scale_colour_manual(
        values = rep(c("#B03A48", "#E8A33D", "#4A6FA5", "#5B9279", "#8E6C8A"),
                     length.out = nlevels(cl$branch)),
        name = "Branch")
  }
  # radiological convention: patient's right on the left of the image
  if (keep[1] == 1L) p <- p + ggplot2::scale_x_reverse()
  p + ggplot2::coord_fixed(expand = FALSE) +
    ggplot2::labs(x = labs_ax[keep[1]], y = labs_ax[keep[2]]) +
    theme_vsc() +
    ggplot2::theme(panel.grid = ggplot2::element_blank())
}

resolve_window <- function(window, call = rlang::caller_env()) {
  presets <- list(angio = c(200, 700), soft_tissue = c(50, 400),
                  bone = c(500, 2000))
  if (is.character(window) && length(window) == 1L && window %in% names(presets)) {
    return(presets[[window]])
  }
  if (is.numeric(window) && length(window) == 2L && all(is.finite(window)) &&
        window[2] > 0) {
    return(window)
  }
  cli::cli_abort("{.arg window} must be {.val {names(presets)}} or c(level, width).",
                 class = "vascimagR_error_input", call = call)
}
