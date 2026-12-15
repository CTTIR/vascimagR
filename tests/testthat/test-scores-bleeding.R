test_that("pelvic haematoma threshold of Blackmore", {
  expect_equal(pelvic_haematoma_risk(c(100, 500, 501, NA)),
               c(FALSE, FALSE, TRUE, NA))
  expect_true(pelvic_haematoma_risk(300, threshold_ml = 250))
  expect_error(pelvic_haematoma_risk(-1), class = "vascimagR_error_input")
})

test_that("AVCE classes use the Chomchalerm cut-offs with inclusive moderate", {
  p <- avce_class(ap = 10, pvp = 10 + c(249, 250, 450, 451) / 10)
  expect_equal(p$pct_change, c(249, 250, 450, 451))
  expect_equal(as.character(p$class), c("slow", "moderate", "moderate", "rapid"))
  expect_true(is.ordered(p$class))
  a <- avce_class(1, 1 + c(7.99, 8, 15, 15.01), measure = "area")
  expect_equal(as.character(a$class), c("slow", "moderate", "moderate", "rapid"))
  mn <- avce_class(1, 1 + c(1.59, 1.6, 3, 3.01), measure = "min_length")
  expect_equal(as.character(mn$class), c("slow", "moderate", "moderate", "rapid"))
  mx <- avce_class(1, 1 + c(0.19, 0.2, 1, 1.01), measure = "max_length")
  expect_equal(as.character(mx$class), c("slow", "moderate", "moderate", "rapid"))
  expect_error(avce_class(0, 5), class = "vascimagR_error_input")
})
