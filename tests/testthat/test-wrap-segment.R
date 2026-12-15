test_that("totalseg_vessels() asks only for the chosen vessel classes", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- totalseg_vessels(ct, structures = c("aorta", "iliac"), verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(rec$calls[[1]]$cmd, "TotalSegmentator")
  expect_true(all(c("aorta", "iliac_artery_left", "iliac_artery_right") %in% args))
  expect_false(any(grepl("carotid|vena", args)))
  expect_false("--fast" %in% args)
  expect_false("-ta" %in% args)
  expect_length(attr(out, "files"), 3L)
  expect_true(all(file.exists(attr(out, "files"))))
  # a second call reuses the verified output
  out2 <- totalseg_vessels(ct, structures = c("aorta", "iliac"), verbose = FALSE)
  expect_length(rec$calls, 1L)
  expect_equal(out2, out)
  expect_error(totalseg_vessels(ct, structures = "lungs"), class = "rlang_error")
})

test_that("all vessel classes are requested with the fast model", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- totalseg_vessels(ct, fast = TRUE, verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(sum(grepl("carotid_artery_(left|right)$", args)), 2L)
  expect_true("portal_vein_and_splenic_vein" %in% args)
  expect_length(attr(out, "files"), 15L)
  expect_true("--fast" %in% args)
})

test_that("the head-and-neck task checks the carotid and jugular masks", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- totalseg_vessels(ct, task = "headneck_bones_vessels", verbose = FALSE)
  expect_equal(arg_value(rec$calls[[1]]$args, "-ta"), "headneck_bones_vessels")
  expect_false("--roi_subset" %in% rec$calls[[1]]$args)
  expect_true("internal_carotid_artery_left.nii.gz" %in% basename(attr(out, "files")))
  expect_match(out, "_totalseg_headneck_bones_vessels$")
})

test_that("nnunet_predict() passes the model and expects one map per case", {
  dir <- withr::local_tempdir()
  inp <- file.path(dir, "in")
  touch(file.path(inp, c("case1_0000.nii.gz", "case1_0001.nii.gz",
                         "case2_0000.nii.gz")))
  results <- withr::local_tempdir()
  withr::local_envvar(nnUNet_results = results)
  rec <- local_fake_tools()
  out <- nnunet_predict(inp, file.path(dir, "out"), dataset = 501,
                        folds = 0:1, trainer = "nnUNetTrainer",
                        verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(rec$calls[[1]]$cmd, "nnUNetv2_predict")
  expect_equal(arg_value(args, "-d"), "501")
  expect_equal(arg_value(args, "-c"), "3d_fullres")
  expect_equal(arg_value(args, "-tr"), "nnUNetTrainer")
  expect_equal(arg_value(args, "-device"), "cpu")
  expect_true(all(c("0", "1") %in% args))
  expect_equal(sort(basename(attr(out, "files"))), c("case1.nii.gz", "case2.nii.gz"))
  expect_error(nnunet_predict(inp, dir, dataset = 501, device = "tpu"),
               class = "rlang_error")
})

test_that("nnunet_predict() explains missing models and inputs", {
  dir <- withr::local_tempdir()
  inp <- file.path(dir, "in")
  touch(file.path(inp, "case1_0000.nii.gz"))
  withr::local_envvar(nnUNet_results = "")
  expect_error(nnunet_predict(inp, file.path(dir, "out"), dataset = 1),
               "nnUNet_results", class = "vascimagR_error_tool")
  touch(file.path(dir, "bad", "case.nii.gz"))
  expect_error(nnunet_predict(file.path(dir, "bad"), dir, dataset = 1),
               class = "vascimagR_error_input")
  expect_error(nnunet_predict(inp, dir, dataset = 1, folds = -1),
               class = "vascimagR_error_input")
})

test_that("failed or incomplete tool runs give NA", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  local_fake_tools(exit_code = 1L)
  expect_true(is.na(suppressWarnings(totalseg_vessels(ct, verbose = FALSE))))
  local_fake_tools(write = FALSE)
  expect_warning(out <- totalseg_vessels(ct, structures = "aorta",
                                         output_dir = file.path(dir, "o2"),
                                         verbose = FALSE),
                 class = "vascimagR_warning_tool")
  expect_true(is.na(out))
  expect_error(totalseg_vessels(file.path(dir, "missing.nii.gz")),
               class = "vascimagR_error_input")
})
