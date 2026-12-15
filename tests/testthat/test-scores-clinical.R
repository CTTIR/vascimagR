test_that("MESS sums components and doubles long ischaemia", {
  expect_equal(mess(skeletal = "high", ischaemia = "pulseless",
                    ischaemia_hours = c(2, 6, 8), shock = "transient", age = 45),
               c(3L + 2L + 1L + 1L, 7L, 3L + 4L + 1L + 1L))
  expect_equal(mess(1, 0, NA, 0, 20), 1L)
  expect_true(is.na(mess(1, 2, NA, 0, 20)))
  expect_equal(mess(4, 3, 7, 2, 60), 4L + 6L + 2L + 2L)
  expect_equal(mess(2, 1, 1, 0, c(29, 30, 50, 51)), c(3L, 4L, 4L, 5L))
  expect_error(mess(5, 0, NA, 0, 20), class = "vascimagR_error_input")
  expect_error(mess("extreme", 0, NA, 0, 20), class = "vascimagR_error_input")
})

test_that("API and BIPS", {
  expect_equal(api_index(c(90, 120), 100), c(0.9, 1.2))
  expect_error(api_index(90, 0), class = "vascimagR_error_input")
  expect_equal(bips(wbc = c(16.9, 17, 20), tenderness = c(FALSE, TRUE, TRUE),
                    mesenteric_ct_grade = c(3, 4, 5)), c(0L, 3L, 3L))
  expect_equal(bips(12, TRUE, 4), 2L)
  expect_error(bips(12, TRUE, 6), class = "vascimagR_error_input")
})
