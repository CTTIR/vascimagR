# V1: every measure of the package on the bundled phantoms against their
# known truth (vsc_example_truth()). Needs no external data.
#
#   Rscript validation/v1-phantoms.R

source(file.path("validation", "helpers.R"))
gt <- vsc_example_truth("geometry")
bt <- vsc_example_truth("bleeding")
truth <- function(ph, st, q) gt$value[gt$phantom == ph & gt$structure == st & gt$quantity == q]
rows <- list()
add <- function(phantom, measure, estimate, true, unit) {
  rows[[length(rows) + 1L]] <<- tibble::tibble(
    phantom = phantom, measure = measure, unit = unit, truth = true,
    estimate = estimate, error = estimate - true,
    relative_error_pct = if (true == 0) NA_real_ else 100 * (estimate - true) / true)
}

# straight and curved tube -------------------------------------------------
tv <- read_image(vsc_example("tubes", "vessels"))
for (spec in list(list(8, "straight tube"), list(9, "curved tube"))) {
  cl <- vessel_centerline(tv, label = spec[[1]])
  pr <- vessel_profile(tv, cl, label = spec[[1]])
  add("tubes", paste(spec[[2]], "length"), cl$branches$length_mm[1],
      truth("tubes", spec[[2]], "length"), "mm")
  add("tubes", paste(spec[[2]], "diameter (median)"), stats::median(pr$eq_diameter_mm),
      2 * truth("tubes", spec[[2]], "radius"), "mm")
  add("tubes", paste(spec[[2]], "radius (distance transform)"),
      stats::median(cl$points$radius_mm), truth("tubes", spec[[2]], "radius"), "mm")
  p <- cl$points
  if (spec[[1]] == 8) {
    off <- sqrt((p$x + 10)^2 + p$y^2)
  } else {
    off <- abs(sqrt((p$y + 20)^2 + p$z^2) - 40)
  }
  inner <- p$arc_mm > 5 & p$arc_mm < max(p$arc_mm) - 5
  add("tubes", paste(spec[[2]], "centerline offset (max, inner)"), max(off[inner]), 0, "mm")
}

# carotid ------------------------------------------------------------------
cv <- read_image(vsc_example("carotid", "vessels"))
cl <- vessel_centerline(cv, label = 2)
pr <- vessel_profile(cv, cl, label = 2)
add("carotid", "diameter stenosis (NASCET-like)", stenosis_percent(pr)$percent,
    truth("carotid", "narrowing", "diameter_stenosis"), "%")
add("carotid", "area stenosis", stenosis_percent(pr, method = "area")$percent,
    truth("carotid", "narrowing", "area_stenosis"), "%")
ps <- detect_pseudoaneurysm(cv, cl, pr, label = 2)
add("carotid", "pseudoaneurysm volume", sum(ps$volume_mm3),
    truth("carotid", "pseudoaneurysm", "volume"), "mm3")

# aorta --------------------------------------------------------------------
av <- read_image(vsc_example("aorta", "vessels"))
ct <- read_image(vsc_example("aorta"))
cl <- vessel_centerline(av, label = 1)
pr <- vessel_profile(av, cl, label = 1)
add("aorta", "centerline length", cl$branches$length_mm[1], truth("aorta", "aorta", "length"), "mm")
fl <- flap_length(ct, av, cl, label = 1)
add("aorta", "intimal flap length", fl$length_mm[1], truth("aorta", "intimal flap", "length"), "mm")
ps <- detect_pseudoaneurysm(av, cl, pr, label = 1)
add("aorta", "pseudoaneurysm volume", sum(ps$volume_mm3), truth("aorta", "pseudoaneurysm", "volume"), "mm3")
hm <- haematoma_volume(ct, seed = c(-5, -40, 5))
add("aorta", "periaortic haematoma volume", hm$volume_ml * 1000,
    truth("aorta", "periaortic haematoma", "volume"), "mm3")

# spleen -------------------------------------------------------------------
ves <- read_image(vsc_example("spleen", "vessels"))
organs <- ves
organs$data[!organs$data %in% 4:6] <- 0L
vessels <- ves
vessels$data[!vessels$data %in% c(1L, 3L)] <- 0L
ph <- c("arterial", "portal", "delayed")
imgs <- stats::setNames(lapply(ph, function(p) read_image(vsc_example("spleen", phase = p))), ph)
hu <- vapply(imgs, function(x) c(roi_hu(x, ves, label = 1), roi_hu(x, ves, label = 3)), numeric(2))
phase_ok <- mean(ct_phase(hu[1, ], hu[2, ])$phase == c("arterial", "portal_venous", "delayed"))
add("spleen", "contrast phase correct (fraction)", phase_ok, 1, "fraction")
for (p in ph) {
  ae <- detect_extravasation(imgs[[p]], exclude = vessels, organs = organs)
  t_ae <- bt$volume_ml[bt$phase == p & bt$lesion == "active bleeding"]
  near <- which.min((ae$x + 88)^2 + (ae$y + 26)^2 + (ae$z + 28)^2)
  add("spleen", paste("active bleeding volume,", p), ae$volume_ml[near], t_ae, "mL")
}
dyn <- extravasation_dynamics(imgs, exclude = vessels, organs = organs)
cls_ok <- sum(dyn$class == "active_bleeding" & dyn$growth > 1) == 1 &&
  sum(dyn$class == "contained_vascular_injury") == 1
add("spleen", "dynamics classes correct (2 lesions)", as.numeric(cls_ok), 1, "fraction")
m <- read_image(vsc_example("spleen", "mask", phase = "delayed"))
bc <- bleed_containment(m, ves, label = 4, margin_mm = 0)
add("spleen", "active bleeding inside spleen (margin 0), delayed", bc$inside_ml[bc$lesion == 4L],
    bt$inside_spleen_ml[bt$phase == "delayed" & bt$lesion == "active bleeding"], "mL")
cav <- read_image(vsc_example("spleen", "cavity"))
hp <- haemoperitoneum_volume(imgs$portal, cav, exclude = ves)
t_hp <- sum(bt$volume_ml[bt$phase == "portal" & bt$lesion %in% c("haemoperitoneum", "sentinel clot")])
add("spleen", "haemoperitoneum incl. clot, portal", hp$volume_ml, t_hp, "mL")
sc <- sentinel_clot(imgs$portal, attr(hp, "mask"), organs = ves)
add("spleen", "sentinel clot next to the spleen", as.numeric(sc$nearest_organ[1] == "spleen"), 1, "fraction")

res <- dplyr::bind_rows(rows)
res[, c("estimate", "error", "relative_error_pct")] <-
  lapply(res[, c("estimate", "error", "relative_error_pct")], signif, 4)
write_result(res, "v1-phantoms.csv")
print(res, n = Inf)
