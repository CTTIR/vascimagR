# Internal geometry helpers shared by the vessel and bleeding functions.

# Logical foreground of a label map: all non-zero voxels, or the voxels
# whose value is in `label`.
mask_select <- function(data, label = NULL) {
  if (is.null(label)) {
    out <- !is.na(data) & data != 0
  } else {
    out <- !is.na(data) & data %in% label
  }
  dim(out) <- dim(data)
  out
}

# Image or path or array -> vsc_image; a logical/label array keeps its grid.
resolve_mask <- function(mask, pixdim = NULL, label = NULL,
                         arg = rlang::caller_arg(mask),
                         call = rlang::caller_env()) {
  img <- resolve_image(mask, pixdim, arg = arg, call = call)
  sel <- mask_select(img$data, label)
  if (!any(sel)) {
    cli::cli_abort("{.arg {arg}} has no foreground voxels{if (!is.null(label)) ' with the chosen label'}.",
                   class = "vascimagR_error_input", call = call)
  }
  img$data <- sel
  img
}

# Linear indices of the 26 (or 6/18) neighbours as offsets and the step
# length of each offset in mm (from the affine, so anisotropic and oblique
# voxels are handled).
neighbour_offsets <- function(affine, connectivity = 26L) {
  off <- as.matrix(expand.grid(di = -1:1, dj = -1:1, dk = -1:1))
  dist <- rowSums(abs(off))
  keep <- switch(as.character(connectivity),
                 "6" = dist == 1, "18" = dist %in% 1:2, "26" = dist >= 1)
  off <- off[keep, , drop = FALSE]
  m <- affine[1:3, 1:3, drop = FALSE]
  len <- sqrt(colSums((m %*% t(off))^2))
  list(off = off, len = len)
}

# Neighbour table of the foreground voxels: n x K integer matrix of row
# positions in `lin` (NA where the neighbour is background or outside).
neighbour_table <- function(lin, d, off) {
  ijk <- arrayInd(lin, d)
  lookup <- integer(prod(as.numeric(d)))
  lookup[lin] <- seq_along(lin)
  nb <- matrix(NA_integer_, length(lin), nrow(off))
  for (r in seq_len(nrow(off))) {
    i <- ijk[, 1] + off[r, 1]
    j <- ijk[, 2] + off[r, 2]
    k <- ijk[, 3] + off[r, 3]
    ok <- i >= 1 & i <= d[1] & j >= 1 & j <= d[2] & k >= 1 & k <= d[3]
    idx <- rep(NA_integer_, length(lin))
    li <- i[ok] + (j[ok] - 1) * d[1] + (k[ok] - 1) * d[1] * d[2]
    v <- lookup[li]
    v[v == 0L] <- NA_integer_
    idx[ok] <- v
    nb[, r] <- idx
  }
  nb
}

# Geodesic (path) distance in mm inside the foreground from `sources`
# (positions in the voxel list) by a label-correcting wavefront: every
# iteration relaxes the edges of the voxels whose distance changed, all
# at once (vectorised Bellman-Ford with an active set).
geodesic_distance <- function(nb, len, sources) {
  n <- nrow(nb)
  dist <- rep(Inf, n)
  dist[sources] <- 0
  active <- unique(sources)
  while (length(active)) {
    cand <- nb[active, , drop = FALSE]
    nd <- dist[active] + rep(len, each = length(active))
    cand <- as.vector(cand)
    ok <- !is.na(cand)
    cand <- cand[ok]
    nd <- nd[ok]
    better <- nd < dist[cand] - 1e-9
    cand <- cand[better]
    nd <- nd[better]
    if (!length(cand)) break
    o <- order(cand, nd)
    cand <- cand[o]
    nd <- nd[o]
    first <- !duplicated(cand)
    dist[cand[first]] <- nd[first]
    active <- cand[first]
  }
  dist
}

# Inside distance transform (mm): for each foreground voxel the distance
# to the nearest background voxel centre.
inside_distance <- function(sel, pixdim) {
  if (all(sel)) {
    return(array(Inf, dim(sel)))
  }
  dt <- mmand::distanceTransform(array(as.numeric(!sel), dim(sel)),
                                 pixdim = pixdim)
  dim(dt) <- dim(sel)
  dt
}

# Trilinear interpolation of an array at fractional 1-based indices
# (n x 3 matrix). Points outside the array get `outside`.
interp_trilinear <- function(arr, ijk, outside = NA_real_) {
  d <- dim(arr)
  if (length(d) == 2L) d <- c(d, 1L)
  i <- ijk[, 1]
  j <- ijk[, 2]
  k <- ijk[, 3]
  out <- rep(outside, length(i))
  inside <- is.finite(i) & is.finite(j) & is.finite(k) &
    i >= 1 & i <= d[1] & j >= 1 & j <= d[2] & k >= 1 & k <= d[3]
  if (!any(inside)) return(out)
  i <- i[inside]
  j <- j[inside]
  k <- k[inside]
  i0 <- pmin(floor(i), d[1] - 1L)
  j0 <- pmin(floor(j), d[2] - 1L)
  k0 <- pmin(floor(k), d[3] - 1L)
  i0[d[1] == 1L] <- 1
  j0[d[2] == 1L] <- 1
  k0[d[3] == 1L] <- 1
  fi <- if (d[1] > 1L) i - i0 else 0
  fj <- if (d[2] > 1L) j - j0 else 0
  fk <- if (d[3] > 1L) k - k0 else 0
  i1 <- pmin(i0 + 1, d[1])
  j1 <- pmin(j0 + 1, d[2])
  k1 <- pmin(k0 + 1, d[3])
  v <- as.vector(arr)
  at <- function(a, b, c) v[a + (b - 1) * d[1] + (c - 1) * d[1] * d[2]]
  val <- at(i0, j0, k0) * (1 - fi) * (1 - fj) * (1 - fk) +
    at(i1, j0, k0) * fi * (1 - fj) * (1 - fk) +
    at(i0, j1, k0) * (1 - fi) * fj * (1 - fk) +
    at(i1, j1, k0) * fi * fj * (1 - fk) +
    at(i0, j0, k1) * (1 - fi) * (1 - fj) * fk +
    at(i1, j0, k1) * fi * (1 - fj) * fk +
    at(i0, j1, k1) * (1 - fi) * fj * fk +
    at(i1, j1, k1) * fi * fj * fk
  out[inside] <- val
  out
}

# World mm (n x 3) -> fractional 1-based voxel indices with a precomputed
# inverse affine.
world_to_index <- function(xyz, inv_affine) {
  t(inv_affine[1:3, 1:3] %*% t(xyz) + inv_affine[1:3, 4]) + 1
}

# Ellipsoidal structuring element of radius `radius_mm` on the voxel grid.
ball_kernel <- function(radius_mm, pixdim) {
  r <- pmax(0, floor(radius_mm / pixdim))
  w <- 2 * r + 1
  g <- as.matrix(expand.grid(lapply(r, function(x) seq(-x, x))))
  inside <- rowSums((sweep(g, 2, pixdim, `*`) / max(radius_mm, 1e-9))^2) <= 1 + 1e-9
  k <- array(as.numeric(inside), w)
  class(k) <- c("kernelArray", class(k))
  k
}

# Binary dilation / closing with a ball of radius_mm (no-op for radius 0).
dilate_mm <- function(sel, radius_mm, pixdim) {
  if (radius_mm <= 0 || all(floor(radius_mm / pixdim) == 0)) return(sel)
  out <- mmand::dilate(array(as.numeric(sel), dim(sel)),
                       ball_kernel(radius_mm, pixdim)) > 0.5
  dim(out) <- dim(sel)
  out
}

close_mm <- function(sel, radius_mm, pixdim) {
  if (radius_mm <= 0 || all(floor(radius_mm / pixdim) == 0)) return(sel)
  # pad so that the closing does not stick to the image border
  r <- floor(radius_mm / pixdim) + 1
  d <- dim(sel)
  big <- array(0, d + 2 * r)
  big[r[1] + seq_len(d[1]), r[2] + seq_len(d[2]), r[3] + seq_len(d[3])] <- sel
  k <- ball_kernel(radius_mm, pixdim)
  out <- mmand::erode(mmand::dilate(big, k), k) > 0.5
  out <- out[r[1] + seq_len(d[1]), r[2] + seq_len(d[2]), r[3] + seq_len(d[3]),
             drop = FALSE]
  out | sel
}

# Robust (Tukey bisquare) polynomial fit of y on x by iteratively
# reweighted least squares; returns fitted values and the robust scale.
robust_fit <- function(x, y, degree = 1L, c = 4.685, iter = 30L,
                       newdata = x) {
  ok <- is.finite(x) & is.finite(y)
  if (sum(ok) < degree + 2L) {
    return(list(fit = rep(stats::median(y, na.rm = TRUE), length(newdata)),
                scale = NA_real_, coef = NULL))
  }
  xs <- x[ok]
  ys <- y[ok]
  centre <- mean(xs)
  span <- max(diff(range(xs)), 1e-9)
  basis <- function(v) {
    if (degree < 1L) return(matrix(numeric(0), length(v), 0))
    stats::poly((v - centre) / span, degree = degree, raw = TRUE)
  }
  X <- cbind(1, basis(xs))
  w <- rep(1, length(ys))
  beta <- NULL
  for (it in seq_len(iter)) {
    fit <- stats::lm.wfit(X, ys, w)
    beta_new <- fit$coefficients
    beta_new[is.na(beta_new)] <- 0
    r <- ys - drop(X %*% beta_new)
    s <- stats::mad(r, constant = 1.4826)
    if (!is.finite(s) || s < 1e-12) {
      beta <- beta_new
      break
    }
    u <- r / (c * s)
    w <- ifelse(abs(u) < 1, (1 - u^2)^2, 0)
    if (!is.null(beta) && max(abs(beta_new - beta)) < 1e-8) {
      beta <- beta_new
      break
    }
    beta <- beta_new
  }
  r <- ys - drop(X %*% beta)
  list(fit = drop(cbind(1, basis(newdata)) %*% beta),
       scale = stats::mad(r, constant = 1.4826), coef = beta)
}

# Runs of TRUE in a logical vector: start and end positions.
true_runs <- function(x) {
  x[is.na(x)] <- FALSE
  r <- rle(x)
  ends <- cumsum(r$lengths)
  starts <- ends - r$lengths + 1L
  data.frame(start = starts[r$values], end = ends[r$values])
}

# Abort unless x is a single number in a range.
check_number <- function(x, lower = -Inf, upper = Inf, allow_null = FALSE,
                         allow_inf = FALSE, arg = rlang::caller_arg(x),
                         call = rlang::caller_env()) {
  if (allow_null && is.null(x)) return(invisible(x))
  if (!is.numeric(x) || length(x) != 1L || is.na(x) ||
      (!allow_inf && !is.finite(x)) || x < lower ||
      x > upper) {
    cli::cli_abort("{.arg {arg}} must be a single number between {lower} and {upper}.",
                   class = "vascimagR_error_input", call = call)
  }
  invisible(x)
}
