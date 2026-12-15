ct_values <- function() {
  set.seed(7)
  array(as.integer(round(runif(4 * 5 * 3, 0, 1400))), c(4, 5, 3))
}

test_that("read_dicom_series() sorts slices and builds the RAS affine", {
  dir <- withr::local_tempdir()
  v <- ct_values()
  write_test_ct(dir, v)
  img <- read_dicom_series(dir)
  expect_s3_class(img, "vsc_image")
  expect_equal(dim(img$data), c(4L, 5L, 3L))
  expect_equal(img$data, v - 1024L, ignore_attr = TRUE)
  expect_type(img$data, "integer")
  expect_equal(img$pixdim, c(0.7, 0.5, 2.5))
  expect_equal(img$affine[1:3, 4], c(20, -30, 10))
  expect_equal(diag(img$affine)[1:3], c(-0.7, -0.5, 2.5))
  # voxel (2, 3, 2) lies at LPS (-20 + 0.7, 30 + 2 * 0.5, 12.5)
  expect_equal(as.vector(voxel_to_world(img, c(2, 3, 2))), c(19.3, -31, 12.5))
  s <- attr(img, "series")
  expect_equal(s$n_slices, 3L)
  expect_equal(s$slice_spacing, 2.5)
  expect_equal(attr(img, "slices")$instance, 1:3)
})

test_that("RLE Lossless, implicit VR and rescaling give the same image", {
  v <- ct_values()
  d1 <- withr::local_tempdir()
  d2 <- withr::local_tempdir()
  d3 <- withr::local_tempdir()
  write_test_ct(d1, v)
  v2 <- v
  v2[1:2, 1, 1] <- 0L                       # runs for the run packets
  v2[, 5, 2] <- 300L
  write_test_ct(d2, v2, rle = TRUE)
  write_test_ct(d3, v, explicit = FALSE, slope = 0.5, intercept = -100)
  a <- read_dicom_series(d1)
  b <- read_dicom_series(d2)
  c3 <- read_dicom_series(d3)
  expect_equal(b$data, v2 - 1024L, ignore_attr = TRUE)
  expect_equal(attr(b, "series")$transfer_syntax, "1.2.840.10008.1.2.5")
  expect_equal(c3$data, v * 0.5 - 100, ignore_attr = TRUE)
  expect_type(c3$data, "double")
  expect_equal(a$affine, c3$affine)
  # negative stored values (signed pixels) survive RLE
  v4 <- v - 2000L
  d4 <- withr::local_tempdir()
  write_test_ct(d4, v4, rle = TRUE, intercept = 0)
  expect_equal(read_dicom_series(d4)$data, v4, ignore_attr = TRUE)
})

test_that("series and acquisitions are selected and inconsistencies refused", {
  dir <- withr::local_tempdir()
  v <- ct_values()
  write_test_ct(dir, v, series_uid = "1.2.3.4")
  write_test_ct(dir, v + 1L, series_uid = "1.2.3.5")
  expect_error(read_dicom_series(dir), "2 image series",
               class = "vascimagR_error_input")
  tab <- dicom_series_table(dir)
  expect_equal(nrow(tab), 2L)
  expect_equal(tab$n_files, c(3L, 3L))
  img <- read_dicom_series(dir, series_uid = "1.2.3.5")
  expect_equal(img$data, v + 1L - 1024L, ignore_attr = TRUE)

  two <- withr::local_tempdir()
  write_test_ct(two, v, acquisition = 1, sop_prefix = "1.1")
  write_test_ct(two, v + 5L, acquisition = 2, sop_prefix = "1.2")
  expect_error(read_dicom_series(two), "acquisition",
               class = "vascimagR_error_dicom")
  expect_equal(read_dicom_series(two, acquisition = 2)$data, v + 5L - 1024L,
               ignore_attr = TRUE)
  expect_error(read_dicom_series(two, acquisition = 3),
               class = "vascimagR_error_input")

  gap <- withr::local_tempdir()
  write_test_ct(gap, v, z = c(10, 12.5, 17))
  expect_error(read_dicom_series(gap), "not uniform",
               class = "vascimagR_error_dicom")
  expect_s3_class(read_dicom_series(gap, spacing_tolerance = 1), "vsc_image")
  expect_error(read_dicom_series(file.path(gap, "nope.dcm")),
               class = "vascimagR_error_input")
})

test_that("unsupported transfer syntaxes point to dcm2niix", {
  dir <- withr::local_tempdir()
  f <- write_test_ct(dir, ct_values())[1]
  b <- readBin(f, "raw", file.size(f))
  ts <- charToRaw("1.2.840.10008.1.2.1")
  i <- which(vapply(seq_len(length(b) - 18), function(p) identical(b[p:(p + 18)], ts), logical(1)))[1]
  b[i:(i + 18)] <- charToRaw("1.2.840.10008.1.2.4")   # JPEG baseline-like
  writeBin(b, f)
  expect_error(read_dicom_series(f), "convert_dcm2niix",
               class = "vascimagR_error_dicom")
})

test_that("read_dicom_seg() places binary frames by position", {
  dir <- withr::local_tempdir()
  v <- ct_values()
  ctf <- write_test_ct(dir, v)
  ct <- read_dicom_series(dir)
  m1 <- matrix(FALSE, 4, 5)
  m1[2:3, 2:4] <- TRUE
  m2 <- matrix(FALSE, 4, 5)
  m2[1, 1] <- TRUE
  m2[3, 3] <- TRUE                            # overlaps segment 1 on slice 2
  frames <- list(list(segment = 1, z = 10, mask = m1),
                 list(segment = 1, z = 12.5, mask = m1),
                 list(segment = 2, z = 12.5, mask = m2),
                 list(segment = 2, z = 15, mask = m2))
  segf <- file.path(withr::local_tempdir(), "seg.dcm")
  write_test_seg(segf, frames, cols = 4, rows = 5)
  expect_message(seg <- read_dicom_seg(segf, ct), "overlap",
                 class = "vascimagR_message_overlap")
  expect_equal(dim(seg$data), dim(ct$data))
  expect_equal(seg$affine, ct$affine)
  expect_equal(seg$data[, , 1] == 1L, m1)
  expect_equal(seg$data[3, 3, 2], 2L)
  expect_equal(sum(seg$data[, , 2] == 1L), 5L)
  expect_equal(seg$data[, , 3] == 2L, m2)
  s <- attr(seg, "segments")
  expect_equal(s$name, c("Aorta", "Portal vein"))
  expect_equal(s$n_voxels, c(11, 4))
  expect_equal(attr(seg, "referenced_series"), "1.2.3.4")

  # rows stored bottom-up (negative column direction) map to the same voxels
  flip <- lapply(frames, function(f) { f$mask <- f$mask[, 5:1]; f })
  segf2 <- file.path(withr::local_tempdir(), "seg2.dcm")
  write_test_seg(segf2, flip, cols = 4, rows = 5, iop = c(1, 0, 0, 0, -1, 0),
                 origin_xy = c(-20, 32))
  seg2 <- suppressMessages(read_dicom_seg(segf2, ct))
  expect_equal(seg2$data, seg$data)

  # a frame with foreground off the grid
  off <- c(frames, list(list(segment = 1, z = 30, mask = m1)))
  segf3 <- file.path(withr::local_tempdir(), "seg3.dcm")
  write_test_seg(segf3, off, cols = 4, rows = 5)
  expect_error(suppressMessages(read_dicom_seg(segf3, ct)),
               class = "vascimagR_error_dicom")
  expect_warning(suppressMessages(read_dicom_seg(segf3, ct, outside = "drop")),
                 class = "vascimagR_warning_dicom")
  expect_error(read_dicom_seg(ctf[1], ct), "not a DICOM Segmentation",
               class = "vascimagR_error_dicom")
})

test_that("read_dicom_seg() can keep only frames drawn on the reference images", {
  dir <- withr::local_tempdir()
  v <- ct_values()
  write_test_ct(dir, v, acquisition = 1, sop_prefix = "1.1")
  write_test_ct(dir, v, acquisition = 2, sop_prefix = "1.2")
  a1 <- read_dicom_series(dir, acquisition = 1)
  m <- matrix(TRUE, 4, 5)
  frames <- list(list(segment = 1, z = 10, mask = m, source = "1.1.1"),
                 list(segment = 2, z = 12.5, mask = m, source = "1.2.2"))
  segf <- file.path(withr::local_tempdir(), "seg.dcm")
  write_test_seg(segf, frames, cols = 4, rows = 5)
  both <- read_dicom_seg(segf, a1)
  expect_equal(attr(both, "segments")$n_voxels, c(20, 20))
  expect_warning(only <- read_dicom_seg(segf, a1, match = "source"),
                 class = "vascimagR_warning_dicom")
  expect_equal(attr(only, "segments")$n_voxels, c(20, 0))
})
