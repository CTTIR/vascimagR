# Figures of README.md (man/figures/readme-*.png), all from the bundled
# examples. Run from the package root:
#   Rscript data-raw/make_readme_figures.R

devtools::load_all(quiet = TRUE)
library(ggplot2)
out <- file.path("man", "figures")
save_png <- function(plot, name, width, height, bg = "white") {
  f <- file.path(out, name)
  ggsave(f, plot, width = width, height = height, dpi = 110, bg = bg)
  message(f, ": ", round(file.size(f) / 1024), " KB")
}

# 1 Diameter profile of the carotid phantom ---------------------------------
cv <- read_image(vsc_example("carotid", "vessels"))
cl <- vessel_centerline(cv, label = 2)
prof <- vessel_profile(cv, cl, label = 2)
st <- stenosis_percent(prof)
p1 <- plot_vessel_profile(contour_abnormality(prof), mark_mm = st$at_mm) +
  labs(title = "Carotid-like artery: narrowing and pseudoaneurysm",
       subtitle = sprintf("NASCET-like stenosis %.0f %% (dotted line); open circles: abnormal contour",
                          st$percent))
save_png(p1, "readme-profile.png", 8, 3.6)

# 2 Straightened CPR of the aorta with the flap, and the vessel anatomy ----
av <- read_image(vsc_example("aorta", "vessels"))
act <- read_image(vsc_example("aorta"))
acl <- vessel_centerline(av, label = 1)
flap <- flap_length(act, av, acl, label = 1)
p2 <- plot_cpr(vessel_cpr(act, acl, width_mm = 70),
               marks = c(flap$arc_start_mm, flap$arc_end_mm)) +
  labs(title = "Aortic CPR", subtitle = sprintf("flap %.0f mm", flap$length_mm[1]))
mesh <- injury_mesh(vsc_example("vessel_anatomy"), labels = vsc_labels("anatomy"),
                    select = c(1:10, 12:13), method = "smooth", step = 2)
p3 <- plot_injury_3d(mesh, azimuth = 90, elevation = 10, title = "Vessel anatomy",
                     legend = FALSE)
save_png(patchwork::wrap_plots(p2, p3, widths = c(1, 1.1)), "readme-cpr.png", 6.5, 6)

# 3 Active extravasation across three phases -------------------------------
ves <- read_image(vsc_example("spleen", "vessels"))
organs <- ves
organs$data[!organs$data %in% 4:6] <- 0L
vessels <- ves
vessels$data[!vessels$data %in% c(1L, 3L)] <- 0L
phases <- c("arterial", "portal", "delayed")
crop <- function(img, centre, half_mm = 30) {
  ijk <- round((solve(img$affine) %*% c(centre, 1))[1:3]) + 1
  h <- c(ceiling(half_mm / img$pixdim[1:2]), 0)
  lo <- pmax(ijk - h, 1)
  hi <- pmin(ijk + h, dim(img$data))
  img$data <- img$data[lo[1]:hi[1], lo[2]:hi[2], lo[3]:hi[3], drop = FALSE]
  img$affine[1:3, 4] <- img$affine[1:3, 4] + img$affine[1:3, 1:3] %*% (lo - 1)
  img
}
centre <- c(-88, -26, -28)
panels <- lapply(phases, function(p) {
  ct <- read_image(vsc_example("spleen", phase = p))
  ae <- detect_extravasation(ct, exclude = vessels, organs = organs)
  m <- attr(ae, "mask")
  m$data <- (m$data > 0) * 1L
  near <- which.min((ae$x - centre[1])^2 + (ae$y - centre[2])^2 + (ae$z - centre[3])^2)
  plot_slice(crop(ct, centre), crop(m, centre), slice = 1,
             labels = data.frame(label = 1, name = "AE", colour = "#D55E00"),
             alpha = 0.45) +
    labs(title = p, subtitle = sprintf("%.2f mL", ae$volume_ml[near])) +
    theme(legend.position = "none")
})
p4 <- patchwork::wrap_plots(panels, ncol = 3) +
  patchwork::plot_annotation(
    title = "Splenic active bleeding grows across phases",
    theme = theme(plot.background = element_rect(fill = "black", colour = NA),
                  plot.title = element_text(colour = "white")))
save_png(p4, "readme-spleen.png", 6.5, 2.9, bg = "black")
