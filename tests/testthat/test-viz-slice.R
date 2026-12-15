synthetic_cta <- function() {
  d <- c(40, 40, 12)
  hu <- array(40, d)
  ii <- array(rep(seq_len(d[1]), times = d[2] * d[3]), d)
  jj <- array(rep(rep(seq_len(d[2]), each = d[1]), times = d[3]), d)
  lumen <- (ii - 20)^2 + (jj - 20)^2 <= 25
  hu[lumen] <- 350
  m <- array(0L, d)
  m[24:27, 18:22, 5:7] <- 1L        # a pseudoaneurysm next to the lumen
  hu[m == 1L] <- 300
  list(ct = as_vsc_image(hu, pixdim = c(0.8, 0.8, 1.5)),
       mask = as_vsc_image(m, pixdim = c(0.8, 0.8, 1.5)))
}

test_that("plot_slice() draws a slice with and without a mask", {
  x <- synthetic_cta()
  ct <- x$ct
  mask <- x$mask
  p <- plot_slice(ct)
  expect_s3_class(p, "ggplot")
  expect_match(p$labels$subtitle, "angio window")
  p2 <- plot_slice(ct, mask, window = "soft_tissue")
  expect_s3_class(p2, "ggplot")
  expect_silent(ggplot2::ggplot_build(p2))
  p3 <- plot_slice(ct, plane = "coronal", window = "bone")
  expect_match(p3$labels$title, "Coronal")
  expect_error(plot_slice(ct, slice = 999), class = "vascimagR_error_input")
  expect_error(plot_slice(ct, array(0L, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "vascimagR_error_input")
})

test_that("CT windows map HU to 0-1", {
  w <- vascimagR:::apply_window(c(-1000, -160, 40, 200, 1000), "soft_tissue")
  expect_equal(w, c(0, 0, 0.5, 0.9, 1))
  a <- vascimagR:::apply_window(c(-150, 200, 550), "angio")
  expect_equal(a, c(0, 0.5, 1))
  expect_equal(vascimagR:::apply_window(c(1, 3), "none"), c(0, 1))
})

test_that("lesion palette and volume plot", {
  expect_true(all(vsc_labels()$name %in% names(pal_lesion())))
  vols <- lesion_volumes(synthetic_cta()$mask)
  p <- plot_lesion_volumes(vols)
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(p$data), sum(vols$volume_ml > 0))
  expect_s3_class(scale_colour_lesion(), "Scale")
  expect_error(plot_lesion_volumes(data.frame(x = 1)),
               class = "vascimagR_error_input")
})

test_that("plot_slice() shows the patient's right on the left for LAS storage", {
  d <- c(20, 20, 5)
  m <- array(0L, d)
  m[1:4, 8:12, 3] <- 1L           # first array columns
  lab <- tibble::tibble(label = 1L, name = "PSA")
  x_of_lesion <- function(A) {
    b <- ggplot2::ggplot_build(plot_slice(as_vsc_image(array(0, d), affine = A),
                                          as_vsc_image(m, affine = A),
                                          window = "none", labels = lab))
    mean(b$data[[2]]$x)
  }
  las <- diag(c(-1, 1, 1, 1))     # i = 1 is the patient's right
  ras <- diag(c(1, 1, 1, 1))      # i = 1 is the patient's left
  # scale_x_reverse: right of patient = larger negative x = picture left
  expect_lt(x_of_lesion(las), x_of_lesion(ras))
  p <- plot_slice(as_vsc_image(array(0, d), affine = las), window = "none")
  txt <- ggplot2::ggplot_build(p)$data
  expect_true(any(vapply(txt, function(l) "label" %in% names(l) &&
                           all(c("R", "L", "A", "P") %in% l$label), logical(1))))
})

test_that("custom segmentation palettes are honoured and unidentified labels refused", {
  ct <- as_vsc_image(array(0, c(2, 2, 1)), pixdim = c(1, 1, 1))
  m <- array(c(0L, 2L, 2L, 0L), c(2, 2, 1))
  labels <- data.frame(label = 2L, name = "Splenic haematoma", colour = "#FFBF47")
  p <- plot_slice(ct, m, labels = labels)
  expect_silent(b <- ggplot2::ggplot_build(p))
  expect_true(all(b$data[[2]]$fill == "#FFBF47"))
  labels$colour <- NULL
  expect_silent(ggplot2::ggplot_build(plot_slice(ct, m, labels = labels)))
  expect_error(plot_slice(ct, m, labels = data.frame(label = 1L, name = "aorta")), "covering")
  expect_error(plot_slice(ct, slice = 1.5), "slice")
  expect_error(plot_slice(ct, alpha = 2), "alpha")
})
