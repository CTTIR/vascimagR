#' Vessel Centerline from a Lumen Mask
#'
#' Extracts the centerline of a tubular structure (aorta, carotid, iliac
#' artery, a vessel tree) from a binary or label mask, in pure R. The
#' method is a wavefront (voxel-coding) skeleton:
#'
#' 1. the largest connected part of the mask is kept;
#' 2. the geodesic distance (path length inside the mask, in mm) from a
#'    root voxel is computed by a wavefront that spreads through the
#'    26-neighbourhood with the true step lengths of the voxel grid;
#' 3. the voxels are grouped into shells of equal geodesic distance
#'    (`step_mm` thick); each connected part of a shell is a cross-section
#'    of the vessel and its centroid a centerline point. Where a shell
#'    splits into several parts, the vessel branches;
#' 4. the shell parts form a tree rooted at the root voxel. The longest
#'    root-to-leaf path is the main branch (branch 1); every further leaf
#'    path that is at least `min_branch_mm` long becomes a side branch,
#'    shorter ones (stubs at small side vessels or bumps of the mask) are
#'    pruned;
#' 5. each branch is resampled every `spacing_mm` along its arc length and
#'    smoothed with a Gaussian kernel (`smooth_mm`).
#'
#' To make the first shells cut the vessel across rather than as spherical
#' caps around one voxel, the wavefront is restarted from the whole end
#' face of the vessel at the root (the mask voxels near the root that lie
#' furthest back along the initial direction of the vessel); with `trim =
#' TRUE` the first half radius of the main branch is dropped. Without a `root`, the end of the longest geodesic
#' path with the larger lumen is used, which for an artery is usually its
#' proximal end; give `root` (world coordinates in mm) to fix it.
#'
#' The radius column is the Euclidean distance transform of the mask
#' (distance to the centre of the nearest voxel outside the mask),
#' interpolated at each point: an inscribed-sphere radius, which for a
#' jagged voxel boundary is somewhat smaller than the mean radius. For
#' diameters, areas and stenosis use [vessel_profile()], which measures
#' true orthogonal cross-sections.
#'
#' Each point also carries a rotation-minimising frame: the unit tangent
#' (`tx`, `ty`, `tz`) and a normal (`nx`, `ny`, `nz`) that is transported
#' along the branch without twisting, used by [vessel_profile()] and
#' [vessel_cpr()].
#'
#' @param mask Vessel lumen mask: `vsc_image`, NIfTI path or array.
#' @param label Integer or `NULL`. Label(s) of the vessel in a label map;
#'   `NULL` (default) uses every non-zero voxel.
#' @param root Numeric vector of length 3 or `NULL`. World coordinates
#'   (RAS mm) near the start of the vessel; the nearest mask voxel is used.
#' @param step_mm Numeric. Thickness of the geodesic shells. Default 1.5
#'   times the largest voxel dimension.
#' @param min_branch_mm Numeric. Side branches shorter than this are
#'   pruned. Default 10. Use `Inf` to keep only the main branch.
#' @param spacing_mm Numeric. Spacing of the output points along each
#'   branch. Default 1.
#' @param smooth_mm Numeric. Standard deviation (mm of arc length) of the
#'   Gaussian smoothing of each branch. Default twice the largest voxel
#'   dimension; `0` turns smoothing off.
#' @param trim Logical. Drop the first half radius of the main branch
#'   (see Details). Default `TRUE`.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A `vsc_centerline`: a list with
#'   - `points`: tibble with `branch`, `index`, `arc_mm` (arc length from
#'     the start of the branch; side branches start at their junction),
#'     world coordinates `x`, `y`, `z`, the tangent `tx`, `ty`, `tz`, the
#'     normal `nx`, `ny`, `nz` and `radius_mm`;
#'   - `branches`: tibble with `branch`, `parent`, `parent_arc_mm` (where
#'     it leaves the parent), `length_mm` and `n_points`;
#'   - `grid`: dimensions, affine and voxel size of the mask;
#'   - `settings`: the arguments used.
#' @references Zhou Y, Toga AW (1999). Efficient skeletonization of
#'   volumetric objects. *IEEE Transactions on Visualization and Computer
#'   Graphics* 5(3):196-209. \doi{10.1109/2945.795212}
#'
#'   Antiga L, Piccinelli M, Botti L, et al. (2008). An image-based
#'   modeling framework for patient-specific computational hemodynamics.
#'   *Medical & Biological Engineering & Computing* 46(11):1097-1112.
#'   \doi{10.1007/s11517-008-0420-1}
#' @seealso [vessel_profile()], [stenosis_percent()], [vessel_cpr()]
#' @export
#' @examples
#' tubes <- vsc_example("tubes", "vessels")
#' cl <- vessel_centerline(tubes, label = 8)  # straight tube, radius 3 mm
#' cl
#' summary(cl$points$radius_mm)
vessel_centerline <- function(mask, label = NULL, root = NULL, step_mm = NULL,
                              min_branch_mm = 10, spacing_mm = 1,
                              smooth_mm = NULL, trim = TRUE, pixdim = NULL) {
  img <- resolve_mask(mask, pixdim, label)
  pd <- img$pixdim
  step_mm <- step_mm %||% (1.5 * max(pd))
  smooth_mm <- smooth_mm %||% (2 * max(pd))
  check_number(step_mm, lower = 1e-6)
  check_number(min_branch_mm, lower = 0, allow_inf = TRUE)
  check_number(spacing_mm, lower = 1e-6)
  check_number(smooth_mm, lower = 0)
  if (!is.logical(trim) || length(trim) != 1L || is.na(trim)) {
    cli::cli_abort("{.arg trim} must be TRUE or FALSE.",
                   class = "vascimagR_error_input")
  }
  if (!is.null(root)) {
    root <- as_points(root)
    if (nrow(root) != 1L) {
      cli::cli_abort("{.arg root} must be one point (x, y, z in mm).",
                     class = "vascimagR_error_input")
    }
  }

  sel <- img$data
  comp <- label_components(sel, connectivity = 26L)
  if (max(comp) > 1L) {
    sizes <- tabulate(comp[comp > 0])
    sel <- comp == which.max(sizes)
    dim(sel) <- dim(img$data)
  }
  d <- dim(sel)
  lin <- which(sel)
  n <- length(lin)
  if (n < 8L) {
    cli::cli_abort("The mask is too small for a centerline ({n} voxel{?s}).",
                   class = "vascimagR_error_input")
  }
  ijk <- arrayInd(lin, d)
  xyz <- t(img$affine[1:3, 1:3] %*% (t(ijk) - 1) + img$affine[1:3, 4])
  nbo <- neighbour_offsets(img$affine, 26L)
  nb <- neighbour_table(lin, d, nbo$off)
  dt <- inside_distance(sel, pd)
  rad_vox <- dt[lin]

  # Root: given point, or the wider end of the longest geodesic path.
  if (is.null(root)) {
    d0 <- geodesic_distance(nb, nbo$len, 1L)
    a <- which.max(d0)
    da <- geodesic_distance(nb, nbo$len, a)
    b <- which.max(da)
    end_radius <- function(v, dist) {
      near <- dist <= max(3 * max(pd), 0.5 * max(rad_vox))
      stats::quantile(rad_vox[near], 0.9, names = FALSE)
    }
    db <- geodesic_distance(nb, nbo$len, b)
    root_i <- if (end_radius(a, da) >= end_radius(b, db)) a else b
    geo <- if (root_i == a) da else db
  } else {
    root_i <- which.min(colSums((t(xyz) - as.vector(root))^2))
    geo <- geodesic_distance(nb, nbo$len, root_i)
  }

  # Re-seed from the whole end face, so that the shells cut the vessel
  # across from the start (a single rim voxel gives spherical shells).
  r_root <- max(pd)
  for (it in 1:6) {
    r_root <- max(rad_vox[geo <= 2 * r_root + step_mm])
  }
  # Axis direction at the root from the ridge of the distance transform
  # (voxels at least 0.8 local radii from the wall lie along the axis).
  zone <- which(geo <= 4 * r_root)
  ridge <- zone[rad_vox[zone] >= 0.8 * r_root]
  if (length(ridge) >= 5L) {
    rc <- sweep(xyz[ridge, , drop = FALSE], 2, colMeans(xyz[ridge, , drop = FALSE]))
    dirv <- eigen(crossprod(rc), symmetric = TRUE)$vectors[, 1]
    if (sum(dirv * (colMeans(xyz[ridge, , drop = FALSE]) - xyz[root_i, ])) < 0) {
      dirv <- -dirv
    }
    proj <- drop(xyz[zone, , drop = FALSE] %*% dirv)
    seeds <- zone[proj <= min(proj) + max(pd)]
    geo <- geodesic_distance(nb, nbo$len, seeds)
  }

  # Shells and their connected parts.
  shell <- floor(geo / step_mm)
  from <- rep(seq_len(n), ncol(nb))
  to <- as.vector(nb)
  ok <- !is.na(to)
  from <- from[ok]
  to <- to[ok]
  same <- shell[from] == shell[to]
  cl_id <- union_find(n, from[same], to[same])
  cl_id <- match(cl_id, unique(cl_id))
  n_cl <- max(cl_id)
  cl_shell <- tapply(shell, cl_id, `[`, 1)
  cl_size <- tabulate(cl_id, n_cl)
  cl_xyz <- rowsum(xyz, cl_id) / cl_size
  cl_geo <- as.vector(tapply(geo, cl_id, mean))
  cl_rad <- as.vector(tapply(rad_vox, cl_id, max))

  # Tree: parent = most connected cluster of the previous shell.
  up <- shell[to] == shell[from] - 1
  pair <- data.frame(child = cl_id[from[up]], parent = cl_id[to[up]])
  parent <- rep(NA_integer_, n_cl)
  if (nrow(pair)) {
    cnt <- stats::aggregate(list(n = rep(1L, nrow(pair))), pair, sum)
    cnt <- cnt[order(cnt$child, -cnt$n), ]
    cnt <- cnt[!duplicated(cnt$child), ]
    parent[cnt$child] <- cnt$parent
  }
  root_cl <- cl_id[root_i]
  has_child <- logical(n_cl)
  has_child[stats::na.omit(parent)] <- TRUE
  leaves <- which(!has_child & !is.na(parent))
  if (!length(leaves)) leaves <- root_cl

  path_to_root <- function(leaf) {
    p <- leaf
    out <- integer(0)
    guard <- 0L
    while (!is.na(p) && guard <= n_cl) {
      out <- c(out, p)
      if (p == root_cl) break
      p <- parent[p]
      guard <- guard + 1L
    }
    rev(out)
  }
  arc_of <- function(path) {
    if (length(path) < 2L) return(0)
    sum(sqrt(rowSums(diff(cl_xyz[path, , drop = FALSE])^2)))
  }

  # Branch decomposition: main path to the farthest leaf, then side paths.
  leaves <- leaves[order(-cl_geo[leaves])]
  in_tree <- logical(n_cl)
  branches <- list()
  for (lf in leaves) {
    path <- path_to_root(lf)
    if (!length(branches)) {
      in_tree[path] <- TRUE
      branches[[1]] <- list(path = path, parent = NA_integer_, junction = NA_integer_)
      next
    }
    if (is.infinite(min_branch_mm)) break
    known <- which(in_tree[path])
    if (!length(known)) next
    j <- max(known)
    side <- path[j:length(path)]
    if (length(side) < 3L || arc_of(side) < min_branch_mm) next
    owner <- NA_integer_
    for (b in seq_along(branches)) {
      if (path[j] %in% branches[[b]]$path) {
        owner <- b
        break
      }
    }
    in_tree[side] <- TRUE
    branches[[length(branches) + 1L]] <- list(path = side, parent = owner,
                                              junction = path[j])
  }

  # Resample, smooth and frame each branch.
  pts <- vector("list", length(branches))
  info <- vector("list", length(branches))
  for (b in seq_along(branches)) {
    path <- branches[[b]]$path
    p <- cl_xyz[path, , drop = FALSE]
    if (b == 1L && trim && nrow(p) > 3L) {
      drop_to <- cl_geo[path] < 0.5 * r_root
      drop_to[length(drop_to)] <- FALSE
      if (sum(!drop_to) >= 2L) p <- p[!drop_to, , drop = FALSE]
    }
    res <- resample_polyline(p, spacing_mm, smooth_mm)
    pts[[b]] <- res
    parent_arc <- NA_real_
    if (!is.na(branches[[b]]$parent)) {
      pp <- pts[[branches[[b]]$parent]]
      jx <- cl_xyz[branches[[b]]$junction, ]
      parent_arc <- pp$arc_mm[which.min(colSums((t(as.matrix(pp[, c("x", "y", "z")])) - jx)^2))]
    }
    info[[b]] <- tibble::tibble(branch = b, parent = branches[[b]]$parent,
                                parent_arc_mm = parent_arc,
                                length_mm = max(res$arc_mm),
                                n_points = nrow(res))
  }
  points <- dplyr::bind_rows(lapply(seq_along(pts), function(b) {
    tibble::tibble(branch = b, index = seq_len(nrow(pts[[b]])), pts[[b]])
  }))

  # Radius from the distance transform.
  inv <- solve(img$affine)
  ix <- world_to_index(as.matrix(points[, c("x", "y", "z")]), inv)
  dt_in <- dt
  dt_in[!sel] <- 0
  r <- interp_trilinear(dt_in, ix, outside = 0)
  points$radius_mm <- r

  structure(
    list(points = points, branches = dplyr::bind_rows(info),
         grid = list(dim = d, affine = img$affine, pixdim = pd),
         settings = list(label = label, root = root, step_mm = step_mm,
                         min_branch_mm = min_branch_mm,
                         spacing_mm = spacing_mm, smooth_mm = smooth_mm,
                         trim = trim)),
    class = "vsc_centerline"
  )
}

#' @export
print.vsc_centerline <- function(x, ...) {
  b <- x$branches
  cli::cli_text(
    "<vsc_centerline> {nrow(b)} branch{?es}, {nrow(x$points)} points; ",
    "main branch {format(b$length_mm[1], digits = 4)} mm, median radius ",
    "{format(stats::median(x$points$radius_mm[x$points$branch == 1]), digits = 3)} mm"
  )
  invisible(x)
}

# Resample a polyline every `spacing` mm of arc length, smooth it with a
# Gaussian kernel (sd `smooth` mm) and add a rotation-minimising frame.
resample_polyline <- function(p, spacing, smooth) {
  p <- as.matrix(p)
  seg <- sqrt(rowSums(diff(p)^2))
  keep <- c(TRUE, seg > 1e-9)
  p <- p[keep, , drop = FALSE]
  s <- c(0, cumsum(sqrt(rowSums(diff(p)^2))))
  if (nrow(p) < 2L || max(s) < spacing) {
    q <- p[c(1, nrow(p)), , drop = FALSE]
    if (nrow(p) < 2L) q <- rbind(p, p + c(0, 0, 1e-3))
    s <- c(0, sqrt(sum((q[2, ] - q[1, ])^2)))
    p <- q
  }
  st <- seq(0, max(s), by = spacing)
  if (max(s) - max(st) > spacing / 2) st <- c(st, max(s))
  q <- vapply(1:3, function(k) stats::approx(s, p[, k], xout = st)$y,
              numeric(length(st)))
  if (!is.matrix(q)) q <- matrix(q, nrow = 1)
  if (smooth > 0 && nrow(q) > 2L) {
    w <- outer(st, st, function(a, b) stats::dnorm(a - b, sd = smooth))
    w <- w / rowSums(w)
    qs <- w %*% q
    # keep the end points where they are
    qs[1, ] <- q[1, ]
    qs[nrow(q), ] <- q[nrow(q), ]
    q <- qs
  }
  arc <- c(0, cumsum(sqrt(rowSums(diff(q)^2))))
  tng <- polyline_tangents(q)
  nrm <- transport_normals(tng)
  tibble::tibble(arc_mm = arc, x = q[, 1], y = q[, 2], z = q[, 3],
                 tx = tng[, 1], ty = tng[, 2], tz = tng[, 3],
                 nx = nrm[, 1], ny = nrm[, 2], nz = nrm[, 3])
}

polyline_tangents <- function(q) {
  n <- nrow(q)
  if (n == 1L) return(matrix(c(0, 0, 1), 1))
  t <- matrix(0, n, 3)
  t[1, ] <- q[2, ] - q[1, ]
  t[n, ] <- q[n, ] - q[n - 1, ]
  if (n > 2L) t[2:(n - 1), ] <- q[3:n, ] - q[1:(n - 2), ]
  t / pmax(sqrt(rowSums(t^2)), 1e-12)
}

# Rotation-minimising normals by projection of the previous normal.
transport_normals <- function(t) {
  n <- nrow(t)
  out <- matrix(0, n, 3)
  ref <- if (abs(t[1, 1]) < 0.9) c(1, 0, 0) else c(0, 1, 0)
  u <- ref - sum(ref * t[1, ]) * t[1, ]
  out[1, ] <- u / sqrt(sum(u^2))
  if (n > 1L) {
    for (i in 2:n) {
      u <- out[i - 1, ] - sum(out[i - 1, ] * t[i, ]) * t[i, ]
      len <- sqrt(sum(u^2))
      if (len < 1e-9) {
        u <- ref - sum(ref * t[i, ]) * t[i, ]
        len <- sqrt(sum(u^2))
      }
      out[i, ] <- u / len
    }
  }
  out
}

cross3 <- function(a, b) {
  cbind(a[, 2] * b[, 3] - a[, 3] * b[, 2],
        a[, 3] * b[, 1] - a[, 1] * b[, 3],
        a[, 1] * b[, 2] - a[, 2] * b[, 1])
}

check_centerline <- function(x, call = rlang::caller_env()) {
  if (!inherits(x, "vsc_centerline")) {
    cli::cli_abort("{.arg centerline} must be a {.cls vsc_centerline} from {.fn vessel_centerline}.",
                   class = "vascimagR_error_input", call = call)
  }
  invisible(x)
}

centerline_branch <- function(centerline, branch, call = rlang::caller_env()) {
  if (!is.numeric(branch) || length(branch) != 1L ||
        !branch %in% centerline$branches$branch) {
    cli::cli_abort("{.arg branch} must be one of {centerline$branches$branch}.",
                   class = "vascimagR_error_input", call = call)
  }
  centerline$points[centerline$points$branch == branch, ]
}
