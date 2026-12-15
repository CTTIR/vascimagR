# The vascimagR logo: a CTTIR v5 hex drawn entirely in R with the shared CTTIR
# renderer in R/ (primitives, palette, tokens). Family `clinical` (Okabe-Ito
# #D55E00), shared with scimagR and pressR; the silhouette tells them apart.
# Motif: a curved artery with a saccular pseudoaneurysm on its outer wall,
# from which a jet of contrast escapes (active extravasation).
#
#   Rscript tools/branding/render.R /path/to/review   # review copy
#   Rscript tools/branding/render.R --apply           # update man/figures
#
# Requires the installed JetBrains Mono ExtraBold for the name: the supplied
# v5 names are heavier than the bundled SemiBold cut, and ExtraBold is the
# closest measured match.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !nzchar(args)) stop("Supply an output directory or --apply.")
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
branding <- dirname(normalizePath(script, mustWork = TRUE))
repository <- dirname(dirname(branding))
Sys.setenv(CTTIR_FONTCONFIG = "off")
source(file.path(branding, "R", "cttir_hex.R"))
if (!capabilities("cairo")) stop("Cairo graphics are required.")

installed <- systemfonts::system_fonts()
if (!any(installed$family == "JetBrains Mono" & installed$style == "ExtraBold")) {
  stop("Install JetBrains Mono ExtraBold.")
}
name_font <- "JetBrains Mono ExtraBold"
cttir_name <- function(name, y = .049, max_width = .90, size = 34, colour = "#212121",
                       font = name_font) {
  repeat {
    g <- grid::textGrob(name, gp = grid::gpar(fontfamily = name_font, fontsize = size))
    if (grid::convertWidth(grid::grobWidth(g), "npc", valueOnly = TRUE) <= max_width ||
        size <= 12) break
    size <- size - .25
  }
  grid::grid.text(name, .5, y, gp = grid::gpar(fontfamily = name_font, fontsize = size,
                                               col = colour))
  invisible(size)
}

vascimagR_motif <- function(s, small = FALSE) {
  g <- cttir_primitives(s, small)
  a <- s$mid; p <- s$paper; l <- s$light; d <- s$deep
  # A contrast-filled artery curving through the frame (wall in the deep
  # colour, opacified lumen pale), a saccular pseudoaneurysm on the outer
  # side of the bend in the accent colour, joined by a narrow neck, and a
  # jet of extravasated contrast leaving the sac.
  bez <- function(p0, p1, p2, p3, m = 120) {
    t <- seq(0, 1, length.out = m)
    b <- outer((1 - t)^3, p0) + outer(3 * (1 - t)^2 * t, p1) +
      outer(3 * (1 - t) * t^2, p2) + outer(t^3, p3)
    db <- outer(3 * (1 - t)^2, p1 - p0) + outer(6 * (1 - t) * t, p2 - p1) +
      outer(3 * t^2, p3 - p2)
    nrm <- cbind(-db[, 2], db[, 1]) / sqrt(rowSums(db^2))
    list(x = b[, 1], y = b[, 2], nx = nrm[, 1], ny = nrm[, 2], t = t)
  }
  cl <- bez(c(.12, .16), c(.30, .78), c(.62, .18), c(.88, .80))
  tube <- function(w, fill, shadow = FALSE) {
    g$P(c(cl$x + w * cl$nx, rev(cl$x - w * cl$nx)),
        c(cl$y + w * cl$ny, rev(cl$y - w * cl$ny)), fill, shadow = shadow)
  }
  w <- if (small) .095 else .075
  tube(w, d, shadow = TRUE)                 # vessel wall
  tube(w * .62, l)                          # opacified lumen
  # Pseudoaneurysm on the outer wall of the first bend.
  k <- which.min(abs(cl$t - .66))
  side <- -1                                # outer side of the second bend
  nx <- side * cl$nx[k]; ny <- side * cl$ny[k]
  r <- if (small) .12 else .105
  sx <- cl$x[k] + nx * (w + r * .78); sy <- cl$y[k] + ny * (w + r * .78)
  # Neck: a short band from the lumen into the sac.
  tx <- -ny; ty <- nx
  nw <- r * .42
  g$P(cl$x[k] + c(-1, 1, 1, -1) * tx * nw + c(0, 0, 1, 1) * nx * (w + r * .5),
      cl$y[k] + c(-1, 1, 1, -1) * ty * nw + c(0, 0, 1, 1) * ny * (w + r * .5), a)
  g$C(sx, sy, r, a, shadow = TRUE)
  if (!small) {
    g$C(sx - r * .3 * tx + r * .25 * nx, sy - r * .3 * ty + r * .25 * ny,
        r * .3, cttir_alpha(p, .55))
    # Jet of contrast leaving the sac: a tapering streak and two droplets.
    jx <- sx + nx * r; jy <- sy + ny * r
    len <- .10
    g$P(jx + c(-1, 1, 0) * tx * .026 + c(0, 0, 1) * nx * len,
        jy + c(-1, 1, 0) * ty * .026 + c(0, 0, 1) * ny * len, a)
    for (j in 1:2) {
      g$C(jx + nx * (len + .035 * j) + tx * .03 * (-1)^j,
          jy + ny * (len + .035 * j) + ty * .03 * (-1)^j, .016 / j^.4, a)
    }
  }
  # A highlight along the lumen.
  if (!small) {
    hi <- cl$t > .55 & cl$t < .9
    g$L(cl$x[hi] + w * .25 * cl$nx[hi], cl$y[hi] + w * .25 * cl$ny[hi],
        cttir_alpha(p, .7), 3)
  }
}
v5_motif <- cttir_motif
cttir_motif <- function(name, s, small = FALSE) {
  if (name == "vascimagR") vascimagR_motif(s, small) else v5_motif(name, s, small)
}

output <- if (identical(args, "--apply")) tempfile("vascimagR-logo-") else args
dir.create(output, recursive = TRUE, showWarnings = FALSE)
font <- cttir_token("type", "brand_font")
for (mode in c("light", "dark", "mono")) for (layout in c("hex", "lockup")) {
  stem <- paste0(layout, if (mode == "light") "" else paste0("-", mode))
  d <- cttir_dimensions(layout)
  draw <- function() cttir_draw("vascimagR", "clinical", mode, layout)
  cttir_device(function() grDevices::svg(file.path(output, paste0(stem, ".svg")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
  cttir_device(function() grDevices::png(file.path(output, paste0(stem, ".png")),
    width = 1600L, height = 1848L, res = 1600 / d$width, bg = "transparent",
    type = "cairo", antialias = "gray"), draw)
  cttir_device(function() grDevices::cairo_pdf(file.path(output, paste0(stem, ".pdf")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
}
for (px in c(16L, 32L, 48L, 64L, 96L, 128L, 180L, 192L, 256L, 512L)) {
  cttir_device(function() grDevices::png(file.path(output, paste0("icon-", px, ".png")),
    width = px, height = px, res = px / 6, bg = "transparent", type = "cairo",
    antialias = "gray"), function() {
      grid::grid.newpage()
      grid::pushViewport(grid::viewport(width = sqrt(3) / 2, height = 1))
      cttir_draw("vascimagR", "clinical", mode = "dark", layout = "hex", small = TRUE,
                 newpage = FALSE)
      grid::popViewport()
    })
}

# favicon.ico with PNG frames, as in the other CTTIR packages.
ico_sizes <- c(16L, 32L, 48L, 256L)
ico_images <- lapply(ico_sizes, function(size) {
  path <- file.path(output, paste0("icon-", size, ".png"))
  readBin(path, "raw", n = file.info(path)$size)
})
con <- file(file.path(output, "favicon.ico"), "wb")
writeBin(as.integer(c(0, 1, length(ico_images))), con, size = 2L, endian = "little")
offset <- 6L + 16L * length(ico_images)
for (i in seq_along(ico_images)) {
  size <- if (ico_sizes[i] == 256L) 0L else ico_sizes[i]
  writeBin(as.raw(c(size, size, 0, 0)), con)
  writeBin(as.integer(c(1, 32)), con, size = 2L, endian = "little")
  writeBin(as.integer(c(length(ico_images[[i]]), offset)), con, size = 4L, endian = "little")
  offset <- offset + length(ico_images[[i]])
}
for (raw in ico_images) writeBin(raw, con)
close(con)

if (identical(args, "--apply")) {
  map <- utils::read.csv(file.path(branding, "assets.csv"), stringsAsFactors = FALSE)
  targets <- stats::setNames(map$destination, map$rendered)
  for (d in unique(dirname(map$destination))) {
    dir.create(file.path(repository, d), recursive = TRUE, showWarnings = FALSE)
  }
  for (i in seq_along(targets)) {
    if (!file.copy(file.path(output, names(targets)[i]), file.path(repository, targets[[i]]),
                   overwrite = TRUE)) stop("Could not update ", targets[[i]])
  }
  unlink(output, recursive = TRUE)
  message("Updated the vascimagR logo, icons and favicons.")
} else message("vascimagR logo rendered into ", normalizePath(output))
