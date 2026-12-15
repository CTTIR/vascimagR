test_that("Biffl grade follows the Denver scale and the 25 % threshold", {
  expect_equal(grade_biffl(dissection = TRUE, narrowing_pct = c(0, 24.9, 25, 80)),
               c(1L, 1L, 2L, 2L))
  expect_equal(grade_biffl(irregularity = TRUE), 1L)
  expect_equal(grade_biffl(irregularity = TRUE, narrowing_pct = 30), 2L)
  expect_equal(grade_biffl(thrombus = TRUE), 2L)
  expect_equal(grade_biffl(flap = TRUE), 2L)
  expect_equal(grade_biffl(pseudoaneurysm = TRUE, flap = TRUE), 3L)
  expect_equal(grade_biffl(occlusion = TRUE, pseudoaneurysm = TRUE), 4L)
  expect_equal(grade_biffl(transection = TRUE, occlusion = TRUE), 5L)
  expect_equal(grade_biffl(), 0L)
  # unknown narrowing of a dissection cannot be graded
  expect_true(is.na(grade_biffl(dissection = TRUE)))
  # ... unless a higher grade is certain
  expect_equal(grade_biffl(dissection = TRUE, pseudoaneurysm = TRUE), 3L)
  expect_true(is.na(grade_biffl(pseudoaneurysm = TRUE, occlusion = NA)))
  expect_error(grade_biffl(dissection = TRUE, narrowing_pct = 120),
               class = "vascimagR_error_input")
  expect_error(grade_biffl(flap = "maybe"), class = "vascimagR_error_input")
})

test_that("BCVI criteria sets have the published members", {
  tab <- bcvi_criteria()
  expect_false(anyDuplicated(tab$id) > 0)
  expect_setequal(tab$id[tab$memphis],
                  c("cspine_fracture", "lefort_2_3", "horner_syndrome",
                    "skull_base_fracture_foramen_lacerum",
                    "neck_soft_tissue_injury", "neuro_exam_incongruous"))
  expect_true(all(tab$denver_expanded_2012[tab$denver]))
  expect_identical(tab$denver_expanded_2016,
                   tab$denver_expanded_2012 | tab$id == "upper_rib_fracture")
  expect_false(tab$denver[tab$id == "mandible_fracture"])
  expect_true(tab$denver_expanded_2012[tab$id == "mandible_fracture"])
})

test_that("bcvi_screen() reports fired and missing criteria", {
  pts <- data.frame(mandible_fracture = c(TRUE, FALSE, FALSE),
                    lefort_2_3 = c(FALSE, TRUE, FALSE),
                    cervical_bruit = c(TRUE, FALSE, TRUE),
                    upper_rib_fracture = c(FALSE, FALSE, TRUE),
                    age = c(62, 30, 70))
  d <- bcvi_screen(pts, "denver")
  expect_equal(d$fired, c("cervical_bruit", "lefort_2_3", "cervical_bruit"))
  expect_equal(d$screen_positive, c(TRUE, TRUE, TRUE))
  e <- bcvi_screen(pts, "denver_expanded_2012")
  # bruit counts only below 50 years in the expanded sets
  expect_equal(e$fired, c("mandible_fracture", "lefort_2_3", ""))
  expect_equal(e$n_fired, c(1L, 1L, 0L))
  expect_true(is.na(e$screen_positive[3]))
  expect_match(e$not_recorded[3], "scalp_degloving")
  f <- bcvi_screen(pts, "denver_expanded_2016")
  expect_equal(f$fired[3], "upper_rib_fracture")
  m <- bcvi_screen(pts, "memphis")
  expect_equal(m$screen_positive, c(NA, TRUE, NA))
  all_no <- as.list(stats::setNames(rep(FALSE, 6),
                                    bcvi_criteria()$id[bcvi_criteria()$memphis]))
  expect_false(bcvi_screen(all_no, "memphis")$screen_positive)
  expect_error(bcvi_screen(data.frame(rib = TRUE)),
               class = "vascimagR_error_input")
  expect_error(bcvi_screen(data.frame(lefort_2_3 = TRUE), "toronto"),
               class = "rlang_error")
})
