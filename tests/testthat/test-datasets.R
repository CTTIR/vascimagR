test_that("the catalogue is complete", {
  ds <- vsc_datasets()
  expect_gte(nrow(ds), 25L)
  expect_false(anyNA(ds$licence))
  expect_false(anyNA(ds$url))
  expect_false(any(duplicated(ds$id)))
  expect_type(ds$redistributable, "logical")
  # only CC0 and CC BY licences may be marked redistributable
  expect_true(all(grepl("^CC0$|^CC BY [0-9]",
                        ds$licence[ds$redistributable])))
  expect_true(all(grepl("CT", vsc_datasets(modality = "ct")$modality,
                        ignore.case = TRUE)))
  expect_true("dias" %in% vsc_datasets(open_only = TRUE)$id)
  # non-commercial and restricted sets are never marked redistributable
  nc <- grepl("NC|non-commercial|unknown|agreement|competition", ds$licence,
              ignore.case = TRUE)
  expect_false(any(ds$redistributable[nc]))
  expect_false(any(ds$redistributable[ds$id %in% c("rsna-atd", "avt", "topcow")]))
})

test_that("restricted datasets only print access information", {
  local_mocked_bindings(fetch_file = function(...) stop("no network"))
  expect_message(res <- download_dataset("rsna-atd"), "cannot be downloaded")
  expect_true(is.na(res))
  expect_message(res <- download_dataset("idc-hcc-tace-seg"), "idc-index")
  expect_true(is.na(res))
  expect_error(download_dataset("nope"), class = "vascimagR_error_input")
})

test_that("open datasets are downloaded once into the cache", {
  dest <- withr::local_tempdir()
  calls <- 0L
  local_mocked_bindings(fetch_file = function(url, file) {
    calls <<- calls + 1L
    file.create(file)
  })
  f <- suppressMessages(download_dataset("dias", dest = dest))
  expect_equal(basename(f), "DIAS.zip")
  suppressMessages(download_dataset("dias", dest = dest))
  expect_equal(calls, 1L)
  local_mocked_bindings(fetch_file = function(url, file) FALSE)
  expect_warning(res <- suppressMessages(download_dataset("totalseg-v2-small", dest = dest)),
                 class = "vascimagR_warning_download")
  expect_true(is.na(res))
  expect_match(vsc_cache_dir(), "vascimagR")
})
