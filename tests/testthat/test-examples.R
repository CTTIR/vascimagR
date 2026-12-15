test_that("example phantoms and truth tables are found", {
  for (nm in c("tubes", "carotid", "aorta")) {
    for (w in c("image", "mask", "vessels")) {
      expect_true(file.exists(vsc_example(nm, w)))
    }
  }
  for (ph in c("arterial", "portal", "delayed")) {
    expect_true(file.exists(vsc_example("spleen", "image", ph)))
    expect_true(file.exists(vsc_example("spleen", "mask", ph)))
  }
  expect_true(file.exists(vsc_example("spleen", "cavity")))
  expect_error(vsc_example("aorta", "cavity"), class = "vascimagR_error_input")
  expect_error(vsc_example("vessel_anatomy", "mask"), class = "vascimagR_error_input")
  expect_error(vsc_example("thorax"), class = "rlang_error")
  for (tb in c("geometry", "bleeding", "scores")) {
    expect_s3_class(vsc_example_truth(tb), "tbl_df")
  }
})

test_that("phantom masks use the documented label schemes", {
  labs <- vsc_labels()
  ph <- vsc_labels("phantom")
  for (nm in c("carotid", "aorta")) {
    m <- read_image(vsc_example(nm, "mask"))
    expect_true(all(setdiff(unique(as.vector(m$data)), 0) %in% labs$label))
    v <- read_image(vsc_example(nm, "vessels"))
    expect_true(all(setdiff(unique(as.vector(v$data)), 0) %in% ph$label))
  }
  sp <- read_image(vsc_example("spleen", "mask", "delayed"))
  expect_setequal(setdiff(unique(as.vector(sp$data)), 0), c(1L, 4L, 6L, 7L))
  # RAS storage: the spleen lies on the patient's left (x < 0)
  sv <- read_image(vsc_example("spleen", "vessels"))
  xs <- voxel_to_world(sv, which(sv$data == 4L, arr.ind = TRUE))[, 1]
  expect_lt(mean(xs), 0)
  # the truth volumes are the voxel counts of the masks
  tr <- vsc_example_truth("bleeding")
  vox <- prod(sp$pixdim) / 1000
  expect_equal(sum(sp$data == 4L) * vox,
               tr$volume_ml[tr$phase == "delayed" & tr$lesion == "active bleeding"])
})

test_that("the anatomy example holds every structure of its scheme", {
  img <- read_image(vsc_example("vessel_anatomy"))
  labs <- vsc_labels("anatomy")
  expect_setequal(setdiff(unique(as.vector(img$data)), 0), labs$label)
  ref <- readr::read_csv(system.file("extdata", "anatomy", "anatomy_volumes.csv",
                                     package = "vascimagR"), show_col_types = FALSE)
  vol <- lesion_volumes(img, labels = labs[, c("label", "name")], components = FALSE)
  expect_equal(round(vol$volume_ml, 3), round(ref$volume_ml, 3))
  ras <- function(l) colMeans(voxel_to_world(img, which(img$data == l, arr.ind = TRUE)))
  # right common carotid on the patient's right of the left one, above the iliacs
  expect_gt(ras(5)[1], ras(6)[1])
  expect_gt(ras(5)[3], ras(7)[3])
  expect_gt(ras(1)[3], ras(8)[3])
})
