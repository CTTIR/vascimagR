spleen_setup <- function() {
  ves <- read_image(vsc_example("spleen", "vessels"))
  organs <- ves
  organs$data[!organs$data %in% 4:6] <- 0L
  vessels <- ves
  vessels$data[!vessels$data %in% c(1L, 3L)] <- 0L
  ph <- c("arterial", "portal", "delayed")
  imgs <- stats::setNames(lapply(ph, function(p) read_image(vsc_example("spleen", phase = p))), ph)
  list(ves = ves, organs = organs, vessels = vessels, imgs = imgs)
}

test_that("ct_phase() recognises the phases of the spleen phantom", {
  s <- spleen_setup()
  hu <- vapply(s$imgs, function(ct) c(roi_hu(ct, s$ves, label = 1),
                                      roi_hu(ct, s$ves, label = 3)), numeric(2))
  expect_equal(unname(hu[1, ]), c(320, 170, 120), tolerance = 0.02)
  ph <- ct_phase(hu[1, ], hu[2, ])
  expect_equal(ph$phase, c("arterial", "portal_venous", "delayed"))
  expect_equal(ct_phase(45, 40)$phase, "non_contrast")
  expect_error(ct_phase("a", 1), class = "vascimagR_error_input")
  expect_error(ct_phase(1, 1, thresholds = c(a = 1)), class = "vascimagR_error_input")
  th <- ct_phase_thresholds()
  expect_named(th, c("enhanced", "arterial_gap", "portal"), ignore.order = TRUE)
})

test_that("extravasation is detected per phase and classified by its dynamics", {
  s <- spleen_setup()
  truth <- vsc_example_truth("bleeding")
  ae <- detect_extravasation(s$imgs$arterial, exclude = s$vessels, organs = s$organs)
  expect_equal(nrow(ae), 2L)
  psa_t <- truth$volume_ml[truth$phase == "arterial" & truth$lesion == "pseudoaneurysm"]
  expect_equal(ae$volume_ml[1], psa_t, tolerance = 0.05)
  expect_equal(ae$organ[1], 4L)
  dl <- detect_extravasation(s$imgs$delayed, exclude = s$vessels, organs = s$organs)
  ae_t <- truth$volume_ml[truth$phase == "delayed" & truth$lesion == "active bleeding"]
  expect_equal(dl$volume_ml[1], ae_t, tolerance = 0.05)
  expect_true(all(c("axial_perimeter_mm", "max_length_mm") %in% names(dl)))
  # without organ context the enhancing spleen would be a candidate
  raw <- detect_extravasation(s$imgs$portal, exclude = s$vessels)
  expect_gt(max(raw$volume_ml), 50)
  # the spine (cortex 1000 HU, cancellous 250 HU) is never a candidate
  cm <- attr(ae, "mask")$data
  expect_false(any(cm > 0 & s$ves$data == 7L))

  dyn <- extravasation_dynamics(s$imgs, exclude = s$vessels, organs = s$organs)
  expect_equal(nrow(dyn), 2L)
  expect_setequal(dyn$class, c("active_bleeding", "contained_vascular_injury"))
  act <- dyn[dyn$class == "active_bleeding", ]
  expect_gt(act$growth, 10)
  expect_true(all(c("perimeter_change_pct", "avce_class") %in% names(dyn)))
  expect_error(extravasation_dynamics(list(s$imgs$arterial)),
               class = "vascimagR_error_input")
})

test_that("containment separates AAST grade IV from V", {
  s <- spleen_setup()
  m <- read_image(vsc_example("spleen", "mask", phase = "delayed"))
  bc <- bleed_containment(m, s$ves, label = 4)
  expect_false(bc$extends_beyond[bc$lesion == 1L])
  expect_true(bc$extends_beyond[bc$lesion == 4L])
  g <- grade_aast_vascular("spleen", vascular_injury = TRUE, active_bleeding = TRUE,
                           bleeding_beyond = bc$extends_beyond[bc$lesion == 4L])
  expect_equal(g$vascular_grade, 5L)
  psa <- m
  psa$data <- (m$data == 1L) * 1L
  bcc <- bleed_containment(psa, s$ves, label = 4, by = "component")
  expect_equal(nrow(bcc), 1L)
  expect_error(bleed_containment(m, s$ves, label = 99), class = "vascimagR_error_input")
})

test_that("haemoperitoneum, haematoma and sentinel clot are measured", {
  s <- spleen_setup()
  truth <- vsc_example_truth("bleeding")
  cav <- read_image(vsc_example("spleen", "cavity"))
  hp <- haemoperitoneum_volume(s$imgs$portal, cav, exclude = s$ves)
  hp_t <- sum(truth$volume_ml[truth$phase == "portal" &
                               truth$lesion %in% c("haemoperitoneum", "sentinel clot")])
  expect_equal(hp$volume_ml, hp_t, tolerance = 0.06)
  expect_equal(hp$mean_hu, 41, tolerance = 0.1)
  sc <- sentinel_clot(s$imgs$portal, attr(hp, "mask"), organs = s$ves)
  expect_equal(sc$nearest_organ[1], "spleen")
  expect_gt(sc$mean_hu[1], 50)
  expect_error(haemoperitoneum_volume(s$imgs$portal), class = "vascimagR_error_input")

  ct <- read_image(vsc_example("aorta"))
  hm <- haematoma_volume(ct, seed = c(-5, -40, 5))
  gt <- vsc_example_truth("geometry")
  ht <- gt$value[gt$structure == "periaortic haematoma"] / 1000
  expect_equal(hm$volume_ml, ht, tolerance = 0.05)
  expect_equal(hm$abc2_ml, ht, tolerance = 0.4)
  expect_false(pelvic_haematoma_risk(hm$volume_ml))
  expect_error(haematoma_volume(ct, window = c(70, 30)), class = "vascimagR_error_input")
})

test_that("roi_hu() erodes the rim and checks labels", {
  s <- spleen_setup()
  expect_equal(roi_hu(s$imgs$arterial, s$ves, label = 1, stat = "mean"), 320,
               tolerance = 0.02)
  expect_error(roi_hu(s$imgs$arterial, s$ves, label = 42),
               class = "vascimagR_error_input")
})
