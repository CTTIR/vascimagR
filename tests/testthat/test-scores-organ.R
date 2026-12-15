test_that("AAST 2018 vascular component depends on organ and containment", {
  sp <- grade_aast_vascular("spleen", active_bleeding = TRUE,
                            bleeding_beyond = c(FALSE, TRUE))
  expect_equal(sp$vascular_grade, c(4L, 5L))
  expect_equal(grade_aast_vascular("spleen", vascular_injury = TRUE)$vascular_grade, 4L)
  # a pseudoaneurysm alone is not "bleeding beyond"
  expect_equal(grade_aast_vascular("spleen", vascular_injury = TRUE,
                                   bleeding_beyond = TRUE)$vascular_grade, 4L)
  lv <- grade_aast_vascular("liver", active_bleeding = TRUE,
                            bleeding_beyond = c(FALSE, TRUE))
  expect_equal(lv$vascular_grade, c(3L, 4L))
  kd <- grade_aast_vascular("kidney",
                            vascular_injury = c(TRUE, FALSE, FALSE, FALSE, FALSE),
                            active_bleeding = c(FALSE, TRUE, FALSE, FALSE, TRUE),
                            bleeding_beyond = c(FALSE, TRUE, FALSE, FALSE, FALSE),
                            segmental_vessel_injury = c(FALSE, FALSE, TRUE, FALSE, FALSE),
                            main_vessel_injury = c(FALSE, FALSE, FALSE, TRUE, FALSE),
                            devascularised = c(FALSE, FALSE, FALSE, FALSE, TRUE))
  expect_equal(kd$vascular_grade, c(3L, 4L, 4L, 5L, 5L))
  expect_equal(grade_aast_vascular("liver")$vascular_grade, 0L)
})

test_that("AAST final grade combines parenchymal and vascular grades", {
  out <- grade_aast_vascular(c("liver", "kidney", "spleen"),
                             vascular_injury = TRUE,
                             parenchymal_grade = c(2, 4, NA))
  expect_equal(out$grade, c(3L, 4L, 4L))
  expect_equal(out$complete, c(TRUE, TRUE, FALSE))
  expect_true(is.na(grade_aast_vascular("spleen", active_bleeding = TRUE,
                                        bleeding_beyond = NA)$vascular_grade))
  expect_error(grade_aast_vascular("pancreas"), class = "vascimagR_error_input")
  expect_error(grade_aast_vascular("spleen", main_vessel_injury = TRUE),
               class = "vascimagR_error_input")
  expect_error(grade_aast_vascular("liver", parenchymal_grade = 7),
               class = "vascimagR_error_input")
})

test_that("WSES classes for spleen, liver, kidney and pelvis", {
  expect_equal(wses_class("spleen", 1:5, unstable = FALSE), c(1L, 1L, 2L, 3L, 3L))
  expect_equal(wses_class("liver", c(2, 3, 6), unstable = c(FALSE, FALSE, TRUE)),
               c(1L, 2L, 4L))
  expect_equal(wses_class("spleen", 1, unstable = TRUE), 4L)
  expect_equal(wses_class("kidney", c(2, 2, 3, 1, 4), unstable = FALSE,
                          segmental_vascular = c(FALSE, TRUE, FALSE, FALSE, FALSE),
                          main_vessel_lesion = c(FALSE, FALSE, FALSE, TRUE, FALSE)),
               c(1L, 2L, 2L, 3L, 3L))
  expect_equal(wses_class("kidney", NA, unstable = FALSE,
                          main_vessel_lesion = TRUE), 3L)
  expect_equal(wses_class("pelvis",
                          pelvic_pattern = c("APC-I", "LC-I", "LC-II", "APC-III",
                                             "VS", "CM", "LC-I"),
                          unstable = c(rep(FALSE, 6), TRUE)),
               c(1L, 1L, 2L, 2L, 3L, 3L, 4L))
  expect_true(is.na(wses_class("spleen", 3, unstable = NA)))
  expect_error(wses_class("spleen", 6, unstable = FALSE),
               class = "vascimagR_error_input")
  expect_error(wses_class("pelvis", pelvic_pattern = "Tile C", unstable = FALSE),
               class = "vascimagR_error_input")
})

test_that("WSES instability and shock index", {
  expect_equal(shock_index(c(80, 120), c(120, 100)), c(80 / 120, 1.2))
  expect_error(shock_index(80, 0), class = "vascimagR_error_input")
  base <- list(hr = 70, signs_of_hypoperfusion = FALSE,
               needs_bolus_transfusion_vasopressors = FALSE,
               base_excess = 0, prbc_units_24h = 0, transient_responder = FALSE)
  call <- function(...) do.call(wses_instability, utils::modifyList(base, list(...)))
  expect_false(call(sbp = 120))
  expect_true(call(sbp = 85, signs_of_hypoperfusion = TRUE))
  expect_false(call(sbp = 85, hr = 60))
  expect_true(call(sbp = 110, needs_bolus_transfusion_vasopressors = TRUE))
  expect_true(call(sbp = 120, base_excess = -6))
  expect_false(call(sbp = 120, base_excess = -5))
  expect_true(call(sbp = 100, hr = 101))
  expect_true(call(sbp = 120, prbc_units_24h = 4))
  expect_false(call(sbp = 120, prbc_units_24h = 4, prbc_threshold = 6))
  expect_true(call(sbp = 120, transient_responder = TRUE))
  expect_true(is.na(wses_instability(sbp = 120)))
  expect_true(wses_instability(sbp = 120, base_excess = -10))
})
