# Build the synthetic vascular CT phantoms in inst/extdata/phantom/.
#
# The phantoms are drawn from simple geometric shapes (tubes, spheres,
# ellipsoids, plates): no patient data and no third-party image is used, so
# they are covered by the package's MIT licence. Every grid is stored in RAS
# order (world x > 0 is the patient's right, y > 0 anterior, z > 0
# superior). Images are int16 HU with Gaussian noise (SD 8 HU, seeded),
# except the noise-free test tubes.
#
# Phantoms (vsc_example() names):
#   tubes    straight tube (radius 3 mm) and a curved tube (radius 4 mm,
#            radius of curvature 40 mm); 0.5 mm voxels
#   carotid  carotid-like artery (radius 3 mm) with a concentric narrowing
#            of 40 % in diameter by an intramural haematoma (Denver grade II
#            lesion) and a saccular pseudoaneurysm (grade III); 0.5 mm
#   aorta    thoracic aorta (ascending, arch, descending) with an intimal
#            flap of 15 mm at the isthmus region, a pseudoaneurysm (external
#            contour abnormality) and a periaortic haematoma; 1 mm
#   spleen   upper abdomen in three phases (arterial, portal venous,
#            delayed) with a splenic pseudoaneurysm that washes out, active
#            bleeding at the lower pole that grows beyond the capsule, a
#            haemoperitoneum and a sentinel clot; 2 mm
#
# Files per phantom: <name>.nii.gz (CT), <name>_mask.nii.gz (injury labels,
# vsc_labels("vascimagR")), <name>_vessels.nii.gz (structures,
# vsc_labels("phantom")); spleen: spleen_<phase>.nii.gz and
# spleen_mask_<phase>.nii.gz, spleen_vessels.nii.gz, spleen_cavity.nii.gz.
# Truth tables: truth_geometry.csv, truth_bleeding.csv, truth_scores.csv.
#
# Run from the package root:
#   Rscript data-raw/make_vascular_phantom.R

set.seed(20261214)
devtools::load_all(quiet = TRUE)
out_dir <- file.path("inst", "extdata", "phantom")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
unlink(list.files(out_dir, full.names = TRUE))

# A grid from world ranges (mm) and voxel size; returns coordinates.
make_grid <- function(xr, yr, zr, vox) {
  xs <- seq(xr[1], xr[2], by = vox)
  ys <- seq(yr[1], yr[2], by = vox)
  zs <- seq(zr[1], zr[2], by = vox)
  d <- c(length(xs), length(ys), length(zs))
  aff <- diag(c(vox, vox, vox, 1))
  aff[1:3, 4] <- c(xs[1], ys[1], zs[1])
  list(d = d, aff = aff, vox = vox,
       x = array(rep(xs, times = d[2] * d[3]), d),
       y = array(rep(rep(ys, each = d[1]), times = d[3]), d),
       z = array(rep(zs, each = d[1] * d[2]), d))
}

save_img <- function(arr, g, file, int = TRUE) {
  a <- if (int) array(as.integer(round(arr)), g$d) else arr
  img <- as_vsc_image(a, affine = g$aff)
  write_image(img, file.path(out_dir, file))
}

noisy <- function(hu, sd = 8) hu + stats::rnorm(length(hu), 0, sd)

# Distance from grid points to a polyline (dense), with the arc position of
# the nearest point.
dist_to_curve <- function(g, curve) {
  pts <- cbind(as.vector(g$x), as.vector(g$y), as.vector(g$z))
  nn <- RANN::nn2(curve[, 1:3], pts, k = 1)
  list(dist = array(nn$nn.dists[, 1], g$d), idx = array(nn$nn.idx[, 1], g$d))
}

geometry <- list()
add_truth <- function(phantom, structure, quantity, value, unit, note = "") {
  geometry[[length(geometry) + 1L]] <<- tibble::tibble(
    phantom = phantom, structure = structure, quantity = quantity,
    value = value, unit = unit, note = note)
}

# 1 Tubes -------------------------------------------------------------------
g <- make_grid(c(-20, 22), c(-8, 28), c(-40, 40), 0.5)
straight <- (g$x + 10)^2 + g$y^2 <= 9 & abs(g$z) <= 35
th <- seq(-pi / 3, pi / 3, length.out = 4000)
arc <- cbind(12, -20 + 40 * cos(th), 40 * sin(th))
dc <- dist_to_curve(g, arc)
curved <- dc$dist <= 4 & dc$idx > 1 & dc$idx < nrow(arc)
hu <- array(40, g$d)
hu[straight | curved] <- 300
ves <- array(0L, g$d)
ves[straight] <- 8L
ves[curved] <- 9L
save_img(hu, g, "tubes.nii.gz")
save_img(array(0L, g$d), g, "tubes_mask.nii.gz")
save_img(ves, g, "tubes_vessels.nii.gz")
add_truth("tubes", "straight tube", "radius", 3, "mm")
add_truth("tubes", "straight tube", "length", 70, "mm")
add_truth("tubes", "curved tube", "radius", 4, "mm")
add_truth("tubes", "curved tube", "length", 40 * 2 * pi / 3, "mm",
          "arc of 120 degrees")
add_truth("tubes", "curved tube", "radius_of_curvature", 40, "mm")

# 2 Carotid -----------------------------------------------------------------
g <- make_grid(c(-12, 12), c(-12, 12), c(-40, 40), 0.5)
zc <- seq(-40, 40, by = 0.02)
axis_c <- cbind(2 * sin(zc / 25), 0, zc)          # gentle S-curve in x
r_normal <- 3
narrow_z <- -10
r_of_z <- function(z) r_normal * (1 - 0.4 * exp(-(z - narrow_z)^2 / (2 * 3^2)))
dcar <- dist_to_curve(g, axis_c)
zz <- axis_c[as.vector(dcar$idx), 3]
r_here <- array(r_of_z(zz), g$d)
inside_len <- abs(array(zz, g$d)) <= 36
lumen <- dcar$dist <= r_here & inside_len
imh <- dcar$dist > r_here & dcar$dist <= r_normal & inside_len &
  abs(array(zz, g$d) - narrow_z) <= 9
# pseudoaneurysm: sphere on the +y wall at z = 15
psa_c <- c(2 * sin(15 / 25), 5.5, 15)
sac <- (g$x - psa_c[1])^2 + (g$y - psa_c[2])^2 + (g$z - psa_c[3])^2 <= 3.5^2
psa <- sac & !lumen
hu <- array(45, g$d)
hu[imh] <- 60
hu[lumen | psa] <- 350
mask <- array(0L, g$d)
mask[imh] <- 3L
mask[psa] <- 1L
ves <- array(0L, g$d)
ves[lumen | psa] <- 2L
save_img(noisy(hu), g, "carotid.nii.gz")
save_img(mask, g, "carotid_mask.nii.gz")
save_img(ves, g, "carotid_vessels.nii.gz")
vox <- 0.5^3
add_truth("carotid", "carotid", "radius", r_normal, "mm", "outside the lesions")
add_truth("carotid", "narrowing", "minimum_radius", r_of_z(narrow_z), "mm")
add_truth("carotid", "narrowing", "diameter_stenosis", 40, "percent",
          "concentric; NASCET-like and local reference")
add_truth("carotid", "narrowing", "area_stenosis", (1 - 0.6^2) * 100, "percent")
add_truth("carotid", "narrowing", "position_z", narrow_z, "mm")
add_truth("carotid", "pseudoaneurysm", "volume", sum(psa) * vox, "mm3",
          "sac voxels outside the lumen")
add_truth("carotid", "pseudoaneurysm", "position_z", 15, "mm")
add_truth("carotid", "intramural haematoma", "volume", sum(imh) * vox, "mm3")

# 3 Aorta -------------------------------------------------------------------
g <- make_grid(c(-34, 18), c(-60, 40), c(-66, 92), 1)
# ascending (0, 20, -10 -> 40), arch over to (-15, -40, 40), descending to z -60
s1 <- cbind(0, 20, seq(-10, 40, by = 0.05))
tha <- seq(0, pi, length.out = 3000)
s2 <- cbind(-7.5 * (1 - cos(tha)), -10 + 30 * cos(tha), 40 + 30 * sin(tha))
s3 <- cbind(-15, -40, seq(40, -60, by = -0.05))
axis_a <- rbind(s1, s2, s3)
arc_a <- c(0, cumsum(sqrt(rowSums(diff(axis_a)^2))))
r_of_s <- function(s) 15 - 4 * s / max(arc_a)       # tapers 15 -> 11 mm
da <- dist_to_curve(g, axis_a)
sa <- array(arc_a[as.vector(da$idx)], g$d)
lumen <- da$dist <= r_of_s(sa) & da$idx > 1 & da$idx < nrow(axis_a)
# pseudoaneurysm on the anterior-left wall of the proximal descending aorta
psa_c <- c(-15 - 7, -40 + 7, 25)
sac <- (g$x - psa_c[1])^2 + (g$y - psa_c[2])^2 + (g$z - psa_c[3])^2 <= 10^2
psa <- sac & !lumen
# intimal flap: a plate 1 voxel thick and 15 mm long in the descending aorta
flap <- abs(g$x - (-15 + 4)) < 0.5 & abs(g$y + 40) <= 6 & abs(g$z - 0) <= 7.4 & lumen
# periaortic haematoma: an ellipsoidal cuff around the descending aorta
cuff <- ((g$x + 15)^2 + (g$y + 40)^2) <= 20^2 & abs(g$z - 5) <= 20 &
  !lumen & !psa & g$x > -15
hu <- array(-80, g$d)                                # mediastinal fat
hu[cuff] <- 50
hu[lumen | psa] <- 300
hu[flap] <- 50
mask <- array(0L, g$d)
mask[cuff] <- 5L
mask[psa] <- 1L
mask[flap] <- 2L
ves <- array(0L, g$d)
ves[lumen | psa] <- 1L
save_img(noisy(hu), g, "aorta.nii.gz")
save_img(mask, g, "aorta_mask.nii.gz")
save_img(ves, g, "aorta_vessels.nii.gz")
add_truth("aorta", "aorta", "radius_proximal", 15, "mm", "tapers linearly")
add_truth("aorta", "aorta", "radius_distal", 11, "mm")
add_truth("aorta", "aorta", "length", max(arc_a), "mm", "centreline of the model")
add_truth("aorta", "intimal flap", "length", 15, "mm", "z from -7 to 7, 15 voxels")
add_truth("aorta", "pseudoaneurysm", "volume", sum(psa) * 1, "mm3",
          "sac voxels outside the lumen")
add_truth("aorta", "pseudoaneurysm", "position_z", 25, "mm")
add_truth("aorta", "periaortic haematoma", "volume", sum(cuff) * 1, "mm3")

# 4 Spleen, three phases ----------------------------------------------------
g <- make_grid(c(-110, 60), c(-80, 58), c(-60, 60), 2)
ell <- function(c, a) ((g$x - c[1]) / a[1])^2 + ((g$y - c[2]) / a[2])^2 +
  ((g$z - c[3]) / a[3])^2
body <- (g$x / 105)^2 + ((g$y + 10) / 70)^2 <= 1
spine_out <- (g$x^2 + (g$y + 55)^2) <= 15^2
spine_in <- (g$x^2 + (g$y + 55)^2) <= 13^2
aorta <- (g$x + 5)^2 + (g$y + 30)^2 <= 11^2
portal <- (g$y + 5)^2 + g$z^2 <= 5^2 & g$x >= -50 & g$x <= 30
spleen <- ell(c(-72, -20, 5), c(22, 38, 45)) <= 1
liver <- ell(c(55, 5, 15), c(45, 50, 45)) <= 1 & !portal
kidney <- ell(c(-45, -52, -28), c(16, 13, 28)) <= 1
spleen <- spleen & !portal
cavity <- body & g$y > -40 & !aorta & !spine_out
# pseudoaneurysm deep in the spleen
psa <- (g$x + 68)^2 + (g$y + 18)^2 + (g$z - 15)^2 <= 6^2
# haemoperitoneum: a perisplenic rim and the left paracolic gutter
dsp <- ell(c(-72, -20, 5), c(22, 38, 45))
peri <- dsp > 1 & ell(c(-72, -20, 5), c(29, 45, 52)) <= 1 & g$x < -60 & cavity
gutter <- g$x <= -88 & g$x >= -98 & g$y >= -30 & g$y <= 10 & g$z <= -10 &
  g$z >= -50 & body & cavity
hp <- (peri | gutter) & !spleen & !kidney
# sentinel clot next to the lateral spleen surface
clot <- (g$x + 97)^2 / 6^2 + (g$y + 22)^2 / 8^2 + (g$z - 5)^2 / 8^2 <= 1 & cavity & !spleen
# active bleeding at the lateral lower pole, growing through the capsule
ae_c <- c(-88, -26, -28)
ae_r <- c(arterial = 4, portal = 7, delayed = 10)
hu_tab <- tibble::tribble(
  ~structure, ~arterial, ~portal, ~delayed,
  "aorta", 320, 170, 120,
  "portal", 110, 180, 125,
  "spleen", 125, 130, 105,
  "liver", 70, 115, 95,
  "kidney", 160, 170, 140,
  "psa", 300, 165, 115,
  "ae", 250, 220, 190
)
bleeding <- list()
vols <- c()
for (ph in names(ae_r)) {
  v <- function(s) hu_tab[[ph]][hu_tab$structure == s]
  hu <- array(-1000, g$d)
  hu[body] <- -90                                    # fat
  hu[cavity] <- 10                                   # mesentery / bowel average
  hu[kidney] <- v("kidney")
  hu[liver] <- v("liver")
  hu[spleen] <- v("spleen")
  hu[hp] <- 40
  hu[clot] <- 62
  hu[spine_out] <- 1000
  hu[spine_in] <- 250
  hu[aorta] <- v("aorta")
  hu[portal] <- v("portal")
  hu[psa] <- v("psa")
  ae <- ((g$x - ae_c[1])^2 + (g$y - ae_c[2])^2 + (g$z - ae_c[3])^2) <= ae_r[[ph]]^2 &
    body & !kidney
  hu[ae] <- v("ae")
  mask <- array(0L, g$d)
  mask[hp] <- 6L
  mask[clot] <- 7L
  mask[psa] <- 1L
  mask[ae] <- 4L
  save_img(noisy(hu), g, paste0("spleen_", ph, ".nii.gz"))
  save_img(mask, g, paste0("spleen_mask_", ph, ".nii.gz"))
  vv <- 8 / 1000
  bleeding[[length(bleeding) + 1L]] <- tibble::tibble(
    phase = ph,
    lesion = c("pseudoaneurysm", "active bleeding", "haemoperitoneum",
               "sentinel clot"),
    volume_ml = c(sum(psa), sum(ae), sum(hp & !ae & !clot & !psa),
                  sum(clot & !ae)) * vv,
    hu = c(v("psa"), v("ae"), 40, 62),
    inside_spleen_ml = c(sum(psa & spleen), sum(ae & spleen), NA, NA) * vv,
    class = c("contained_vascular_injury", "active_bleeding", NA, NA)
  )
}
ves <- array(0L, g$d)
ves[kidney] <- 6L
ves[liver] <- 5L
ves[spleen | psa] <- 4L
ves[spine_out] <- 7L
ves[aorta] <- 1L
ves[portal] <- 3L
save_img(ves, g, "spleen_vessels.nii.gz")
save_img(array(as.integer(cavity), g$d), g, "spleen_cavity.nii.gz")
phase_hu <- hu_tab[hu_tab$structure %in% c("aorta", "portal"), ]
bleeding <- dplyr::bind_rows(bleeding)
readr::write_csv(bleeding, file.path(out_dir, "truth_bleeding.csv"))

# Truth: geometry and scores --------------------------------------------------
readr::write_csv(dplyr::bind_rows(geometry), file.path(out_dir, "truth_geometry.csv"))
scores <- tibble::tribble(
  ~phantom, ~score, ~expected, ~basis,
  "carotid", "grade_biffl", "3", "pseudoaneurysm (the narrowing alone is grade 2: intramural haematoma with >= 25 % narrowing)",
  "aorta", "grade_btai svs", "3", "pseudoaneurysm (external contour abnormality); no rupture",
  "aorta", "grade_btai harborview2012", "3", "external contour abnormality",
  "aorta", "grade_btai harborview2016", "moderate", "SVS 3",
  "aorta", "grade_btai vancouver", "3", "pseudoaneurysm",
  "spleen", "grade_aast_vascular", "5", "active bleeding extending beyond the spleen into the peritoneum (the contained pseudoaneurysm alone is grade 4)",
  "spleen", "ct_phase arterial", "arterial", paste0("aorta ", phase_hu$arterial[1], " HU, portal vein ", phase_hu$arterial[2], " HU"),
  "spleen", "ct_phase portal", "portal_venous", paste0("aorta ", phase_hu$portal[1], " HU, portal vein ", phase_hu$portal[2], " HU"),
  "spleen", "ct_phase delayed", "delayed", paste0("aorta ", phase_hu$delayed[1], " HU, portal vein ", phase_hu$delayed[2], " HU")
)
readr::write_csv(scores, file.path(out_dir, "truth_scores.csv"))
print(file.size(list.files(out_dir, full.names = TRUE)))
