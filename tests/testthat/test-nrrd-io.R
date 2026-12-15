lps_fields <- c("space: left-posterior-superior",
                "space directions: (0.8,0,0) (0,0.8,0) (0,0,2.5)",
                "space origin: (10,20,-50)",
                "kinds: domain domain domain")

test_that("read_nrrd() reads raw and gzip data and converts LPS to RAS", {
  arr <- array(seq_len(24) - 5L, c(4, 3, 2))
  f1 <- withr::local_tempfile(fileext = ".nrrd")
  f2 <- withr::local_tempfile(fileext = ".nrrd")
  write_test_nrrd(f1, arr, fields = lps_fields)
  write_test_nrrd(f2, arr, fields = lps_fields, encoding = "gzip")
  a <- read_nrrd(f1)
  b <- read_nrrd(f2)
  expect_s3_class(a, "vsc_image")
  expect_equal(a$data, arr)
  expect_equal(b$data, arr)
  expect_equal(a$pixdim, c(0.8, 0.8, 2.5))
  expect_equal(a$affine[1:3, 4], c(-10, -20, -50))
  expect_equal(diag(a$affine), c(-0.8, -0.8, 2.5, 1))
  # the same voxel as an equivalent RAS file
  ras <- withr::local_tempfile(fileext = ".nrrd")
  write_test_nrrd(ras, arr, fields = c(
    "space: right-anterior-superior",
    "space directions: (-0.8,0,0) (0,-0.8,0) (0,0,2.5)",
    "space origin: (-10,-20,-50)"))
  expect_equal(read_nrrd(ras)$affine, a$affine)
  expect_equal(a$spatial_units_source, "unknown_assumed_mm")
})

test_that("types, big endian and detached headers are read", {
  arr <- array(c(0, 1.5, -2.25, 1000), c(2, 2, 1))
  f <- withr::local_tempfile(fileext = ".nrrd")
  write_test_nrrd(f, arr, type = "float", size = 4L, what = "double",
                  endian = "big", fields = lps_fields)
  expect_equal(read_nrrd(f)$data, arr)
  u8 <- array(c(0L, 200L, 255L, 7L), c(2, 2, 1))
  write_test_nrrd(f, u8, type = "unsigned char", size = 1L, fields = lps_fields)
  expect_equal(read_nrrd(f)$data, u8)
  u16 <- array(c(0L, 40000L, 65535L, 7L), c(2, 2, 1))
  write_test_nrrd(f, u16, type = "ushort", size = 2L, fields = lps_fields)
  expect_equal(read_nrrd(f)$data, u16)
  i32 <- array(c(0L, -3L, 100000L, 7L), c(2, 2, 1))
  write_test_nrrd(f, i32, type = "int", size = 4L, fields = lps_fields)
  expect_equal(read_nrrd(f)$data, i32)
  dir <- withr::local_tempdir()
  h <- file.path(dir, "img.nhdr")
  arr3 <- array(1:8, c(2, 2, 2))
  write_test_nrrd(h, arr3, detached = TRUE,
                  fields = c("spacings: 1 2 3"))
  img <- read_nrrd(h)
  expect_equal(img$data, arr3)
  expect_equal(img$pixdim, c(1, 2, 3))
  expect_error(read_nrrd(file.path(dir, "missing.nrrd")),
               class = "vascimagR_error_input")
  bad <- file.path(dir, "bad.nrrd")
  writeLines("hello", bad)
  expect_error(read_nrrd(bad), "not a NRRD", class = "vascimagR_error_input")
  short <- file.path(dir, "short.nrrd")
  write_test_nrrd(short, arr3, fields = "sizes: 2 2 9")
  expect_error(read_nrrd(short), class = "vascimagR_error_input")
})

test_that("Slicer segmentations keep segment names; layers are merged", {
  seg <- array(0L, c(3, 3, 2))
  seg[1, , ] <- 1L
  seg[3, 3, 2] <- 2L
  f <- withr::local_tempfile(fileext = ".seg.nrrd")
  meta <- c("Segment0_Name:=aorta", "Segment0_LabelValue:=1", "Segment0_Layer:=0",
            "Segment1_Name:=false lumen", "Segment1_LabelValue:=2",
            "Segment1_Layer:=0")
  write_test_nrrd(f, seg, type = "uchar", size = 1L, encoding = "gzip",
                  fields = c(lps_fields, meta))
  img <- read_nrrd(f)
  expect_equal(img$data, seg)
  s <- attr(img, "segments")
  expect_equal(s$name, c("aorta", "false lumen"))
  expect_equal(s$label, 1:2)

  # two overlapping layers on a leading list axis
  layers <- array(0L, c(2, 3, 3, 2))
  layers[1, 1, , ] <- 1L      # layer 0: segment 0, value 1
  layers[2, , 1, ] <- 1L      # layer 1: segment 1, value 1 (overlaps at [1,1,])
  f4 <- withr::local_tempfile(fileext = ".seg.nrrd")
  write_test_nrrd(f4, layers, type = "uchar", size = 1L, fields = c(
    "space: left-posterior-superior",
    "space directions: none (1,0,0) (0,1,0) (0,0,1)",
    "space origin: (0,0,0)", "kinds: list domain domain domain",
    "Segment0_Name:=true lumen", "Segment0_LabelValue:=1", "Segment0_Layer:=0",
    "Segment1_Name:=false lumen", "Segment1_LabelValue:=1", "Segment1_Layer:=1"))
  expect_message(img4 <- read_nrrd(f4), "overlap",
                 class = "vascimagR_message_overlap")
  expect_equal(dim(img4$data), c(3L, 3L, 2L))
  expect_equal(attr(img4, "segments")$label, 1:2)
  expect_equal(img4$data[1, 1, 1], 2L)
  expect_equal(img4$data[1, 2, 1], 1L)
  expect_equal(img4$data[3, 1, 2], 2L)
  expect_equal(sum(img4$data == 1L), 4L)

  # a 4D multi-volume image needs `volume`
  vol <- array(seq_len(16), c(2, 2, 2, 2))
  f5 <- withr::local_tempfile(fileext = ".nrrd")
  write_test_nrrd(f5, vol, fields = c(
    "space: left-posterior-superior",
    "space directions: (1,0,0) (0,1,0) (0,0,1) none",
    "kinds: domain domain domain list"))
  expect_error(read_nrrd(f5), "volume", class = "vascimagR_error_input")
  expect_equal(read_nrrd(f5, volume = 2)$data, vol[, , , 2])
})

test_that("a detached header cannot read a data file outside its folder", {
  outside <- withr::local_tempdir()
  inside <- withr::local_tempdir()
  writeBin(as.raw(1:8), file.path(outside, "secret.raw"))
  hdr <- file.path(inside, "img.nhdr")
  writeLines(c("NRRD0004", "type: uint8", "dimension: 3", "sizes: 2 2 2",
               "encoding: raw",
               paste0("data file: ", file.path(outside, "secret.raw"))), hdr)
  expect_error(read_nrrd(hdr), class = "vascimagR_error_input")
})
