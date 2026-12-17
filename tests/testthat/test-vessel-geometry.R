truth <- function(phantom, structure, quantity) {
  t <- vsc_example_truth("geometry")
  t$value[t$phantom == phantom & t$structure == structure & t$quantity == quantity]
}

test_that("centerline and diameters of the test tubes match their geometry", {
  tv <- read_image(vsc_example("tubes", "vessels"))
  cl <- vessel_centerline(tv, label = 8)
  expect_s3_class(cl, "vsc_centerline")
  expect_equal(nrow(cl$branches), 1L)
  expect_equal(cl$branches$length_mm, truth("tubes", "straight tube", "length"),
               tolerance = 0.05)
  p <- cl$points
  mid <- abs(p$z) < 25
  expect_lt(max(abs(p$x[mid] + 10)), 0.3)
  expect_lt(max(abs(p$y[mid])), 0.3)
  pr <- vessel_profile(tv, cl, label = 8)
  expect_equal(stats::median(pr$eq_diameter_mm),
               2 * truth("tubes", "straight tube", "radius"), tolerance = 0.05)
  expect_false(any(pr$truncated))
  expect_equal(attr(pr, "resolution_mm"), 0.25)

  cc <- vessel_centerline(tv, label = 9)
  expect_equal(cc$branches$length_mm, truth("tubes", "curved tube", "length"),
               tolerance = 0.05)
  # the centerline follows the arc of radius 40 mm around (y, z) = (-20, 0)
  q <- cc$points
  rr <- sqrt((q$y + 20)^2 + q$z^2)
  inner <- q$arc_mm > 10 & q$arc_mm < max(q$arc_mm) - 10
  expect_lt(max(abs(rr[inner] - 40)), 0.5)
  pc <- vessel_profile(tv, cc, label = 9)
  expect_equal(stats::median(pc$eq_diameter_mm), 8, tolerance = 0.05)
})

test_that("the carotid narrowing and the pseudoaneurysm are found", {
  cv <- read_image(vsc_example("carotid", "vessels"))
  cl <- vessel_centerline(cv, label = 2)
  pr <- vessel_profile(cv, cl, label = 2, image = vsc_example("carotid"))
  expect_gt(stats::median(pr$mean_hu), 300)
  st <- stenosis_percent(pr)
  expect_equal(st$percent, truth("carotid", "narrowing", "diameter_stenosis"),
               tolerance = 0.1)
  expect_equal(st$z, truth("carotid", "narrowing", "position_z"), tolerance = 0.1)
  sa <- stenosis_percent(pr, method = "area")
  expect_equal(sa$percent, truth("carotid", "narrowing", "area_stenosis"),
               tolerance = 0.1)
  sl <- stenosis_percent(pr, method = "local_reference", diameter = "min")
  expect_gt(sl$percent, 25)
  expect_equal(grade_biffl(dissection = TRUE, narrowing_pct = st$percent), 2L)
  expect_warning(stenosis_percent(pr, ref_offset_mm = 200),
                 class = "vascimagR_warning_reference")

  ps <- detect_pseudoaneurysm(cv, cl, pr, label = 2)
  expect_equal(nrow(ps), 1L)
  expect_lt(abs(ps$z - truth("carotid", "pseudoaneurysm", "position_z")), 4)
  expect_equal(ps$volume_mm3, truth("carotid", "pseudoaneurysm", "volume"),
               tolerance = 0.3)
  expect_s3_class(attr(ps, "mask"), "vsc_image")
  expect_gt(sum(attr(ps, "mask")$data == 1L), 0)

  ca <- contour_abnormality(pr)
  expect_true(attr(ca, "external_contour_abnormality"))
  expect_true(all(c("expected_mm", "z", "abnormal") %in% names(ca)))
  expect_s3_class(plot_vessel_profile(ca, mark_mm = st$at_mm), "ggplot")
})

test_that("the aortic flap and pseudoaneurysm are measured", {
  skip_on_cran()
  av <- read_image(vsc_example("aorta", "vessels"))
  ct <- read_image(vsc_example("aorta"))
  cl <- vessel_centerline(av, label = 1)
  expect_equal(cl$branches$length_mm[1], truth("aorta", "aorta", "length"),
               tolerance = 0.05)
  # the root is the wider, ascending end
  expect_gt(cl$points$y[1], 10)
  fl <- flap_length(ct, av, cl, label = 1)
  expect_equal(nrow(fl), 1L)
  expect_equal(fl$length_mm, truth("aorta", "intimal flap", "length"), tolerance = 0.1)
  expect_equal(grade_btai(flap_length_mm = fl$length_mm, imh = FALSE,
                          external_contour_abnormality = FALSE,
                          free_extravasation = FALSE, haemothorax = FALSE,
                          scheme = "harborview2012"), 2L)
  pr <- vessel_profile(av, cl, label = 1)
  ps <- detect_pseudoaneurysm(av, cl, pr, label = 1)
  expect_equal(nrow(ps), 1L)
  expect_equal(ps$volume_mm3, truth("aorta", "pseudoaneurysm", "volume"), tolerance = 0.25)
  ca <- contour_abnormality(pr, reference = "aorta")
  expect_true(all(is.finite(ca$expected_mm)))
  cpr <- vessel_cpr(ct, cl)
  expect_s3_class(cpr, "vsc_cpr")
  expect_equal(nrow(cpr$data), length(cpr$arc_mm))
  # the lumen runs along the middle column of the straightened CPR
  mid <- ceiling(ncol(cpr$data) / 2)
  expect_gt(stats::median(cpr$data[, mid], na.rm = TRUE), 250)
  expect_s3_class(plot_cpr(cpr, marks = fl$arc_start_mm), "ggplot")
  pj <- vessel_cpr(ct, cl, type = "projected")
  expect_gt(sum(is.finite(pj$data)), 1000)
  expect_s3_class(plot_mip(ct, mask = av, centerline = cl), "ggplot")
})

test_that("branches are found in a bifurcating tube", {
  d <- c(60, 40, 80)
  g <- arrayInd(seq_len(prod(d)), d)
  x <- g[, 1] - 30
  y <- g[, 2] - 20
  z <- g[, 3]
  trunk <- x^2 + y^2 <= 16 & z >= 5 & z <= 40
  left <- (x + (z - 40) * 0.6)^2 + y^2 <= 9 & z > 38 & z <= 75
  right <- (x - (z - 40) * 0.6)^2 + y^2 <= 9 & z > 38 & z <= 75
  m <- array(trunk | left | right, d)
  cl <- vessel_centerline(m, pixdim = c(1, 1, 1), root = c(29, 19, 4))
  expect_equal(nrow(cl$branches), 2L)
  expect_equal(cl$branches$parent[2], 1L)
  expect_equal(cl$branches$parent_arc_mm[2], 35, tolerance = 0.15)
  only <- vessel_centerline(m, pixdim = c(1, 1, 1), min_branch_mm = Inf)
  expect_equal(nrow(only$branches), 1L)
})

test_that("geometry functions check their input", {
  expect_error(vessel_centerline(array(0, c(5, 5, 5)), pixdim = c(1, 1, 1)),
               class = "vascimagR_error_input")
  tv <- read_image(vsc_example("tubes", "vessels"))
  expect_error(vessel_centerline(tv, label = 8, step_mm = -1),
               class = "vascimagR_error_input")
  cl <- vessel_centerline(tv, label = 8)
  expect_error(vessel_profile(read_image(vsc_example("carotid", "vessels")), cl),
               class = "vascimagR_error_input")
  expect_error(vessel_profile(tv, list()), class = "vascimagR_error_input")
  expect_error(stenosis_percent(data.frame(a = 1)), class = "vascimagR_error_input")
  expect_error(vessel_cpr(tv, cl, branch = 3), class = "vascimagR_error_input")
  expect_error(plot_cpr(1), class = "vascimagR_error_input")
  expect_error(resolve_window("lung"), class = "vascimagR_error_input")
  expect_message(print(cl), "vsc_centerline")
})

test_that("the aortic reference is a documented curve", {
  ref <- vsc_aorta_reference()
  expect_equal(nrow(ref), 39L)
  expect_equal(ref$position, seq(0.025, 0.975, by = 0.025))
  expect_true(all(ref$mean_mm > 10 & ref$mean_mm < 45))
  expect_true(all(ref$sd_mm > 0))
  expect_true(any(grepl("TotalSegmentator", attr(ref, "provenance"))))
  # the aorta tapers from the root to the bifurcation
  expect_gt(ref$mean_mm[2], ref$mean_mm[nrow(ref) - 1])
})


test_that("the aortic reference carries interior values to mask ends", {
  diameter <- c(32.41, 32.41, 25.61, 18.54, 18.54)
  profile <- data.frame(
    branch = 1L, arc_mm = c(0, 10, 200, 390, 400),
    area_mm2 = pi * (diameter / 2)^2,
    eq_diameter_mm = diameter, min_diameter_mm = diameter,
    max_diameter_mm = diameter, ellipticity = 1
  )
  result <- contour_abnormality(profile, reference = "aorta", scale = FALSE)
  expect_equal(result$expected_mm, diameter)
  expect_equal(result$z, rep(0, 5), tolerance = 1e-12)
  expect_false(any(result$abnormal))
})
