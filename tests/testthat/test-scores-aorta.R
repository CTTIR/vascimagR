test_that("SVS grades of aortic injury", {
  expect_equal(grade_btai(flap_length_mm = c(0, 3, 15)), c(0L, 1L, 1L))
  expect_equal(grade_btai(imh = TRUE, flap_length_mm = 5), 2L)
  expect_equal(grade_btai(external_contour_abnormality = TRUE), 3L)
  expect_equal(grade_btai(external_contour_abnormality = TRUE,
                          haemothorax = TRUE), 4L)
  expect_equal(grade_btai(free_extravasation = TRUE), 4L)
  # haemothorax without contour abnormality is not a rupture
  expect_equal(grade_btai(haemothorax = TRUE), 0L)
})

test_that("Harborview and Vancouver differ at a 10 mm flap", {
  flap <- c(9.9, 10, 10.1)
  expect_equal(grade_btai(flap_length_mm = flap, scheme = "harborview2012"),
               c(1L, 2L, 2L))
  expect_equal(grade_btai(flap_length_mm = flap, scheme = "vancouver"),
               c(1L, 1L, 2L))
  expect_equal(grade_btai(imh = TRUE, scheme = "harborview2012"), 1L)
  expect_equal(grade_btai(imh = TRUE, scheme = "vancouver"), 1L)
  expect_equal(grade_btai(external_contour_abnormality = TRUE,
                          haemothorax = c(FALSE, TRUE), scheme = "vancouver"),
               c(3L, 3L))
  expect_equal(grade_btai(free_extravasation = TRUE, scheme = "vancouver"), 4L)
  expect_equal(grade_btai(external_contour_abnormality = TRUE,
                          haemothorax = TRUE, scheme = "harborview2012"), 4L)
})

test_that("simplified Harborview groups SVS grades", {
  out <- grade_btai(flap_length_mm = c(0, 5, 0, 0, 0),
                    imh = c(FALSE, FALSE, TRUE, FALSE, FALSE),
                    external_contour_abnormality = c(FALSE, FALSE, FALSE, TRUE, TRUE),
                    free_extravasation = c(FALSE, FALSE, FALSE, FALSE, TRUE),
                    scheme = "harborview2016")
  expect_equal(out, c("none", "minimal", "minimal", "moderate", "severe"))
})

test_that("missing findings give NA only when they matter", {
  expect_true(is.na(grade_btai(flap_length_mm = 5, imh = NA)))
  expect_equal(grade_btai(free_extravasation = TRUE, imh = NA), 4L)
  expect_true(is.na(grade_btai(flap_length_mm = NA, scheme = "vancouver")))
  expect_error(grade_btai(flap_length_mm = -1), class = "vascimagR_error_input")
  expect_error(grade_btai(scheme = "denver"), class = "rlang_error")
})

test_that("btai_crosswalk() places schemes side by side", {
  ref <- btai_crosswalk()
  expect_equal(nrow(ref), 8L)
  expect_equal(ref$svs, c(0L, 1L, 1L, 1L, 2L, 3L, 4L, 4L))
  expect_equal(ref$harborview2012, c(0L, 1L, 2L, 2L, 1L, 3L, 4L, 4L))
  expect_equal(ref$vancouver, c(0L, 1L, 1L, 2L, 1L, 3L, 3L, 4L))
  cw <- btai_crosswalk(flap_length_mm = c(5, 12), imh = c(TRUE, FALSE))
  expect_named(cw, c("flap_length_mm", "imh", "external_contour_abnormality",
                     "free_extravasation", "haemothorax", "svs",
                     "harborview2012", "harborview2016", "vancouver"))
  expect_equal(cw$harborview2016, c("minimal", "minimal"))
})
