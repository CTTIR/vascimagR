# Build the vessel anatomy example inst/extdata/anatomy/vessel_anatomy.nii.gz
# from the TotalSegmentator v2.0.1 small subset (Wasserthal et al. 2023,
# Zenodo 10.5281/zenodo.10047263, CC BY 4.0): segmentation masks only (no
# CT intensities) of one case without pathology that covers the neck to
# the pelvis, merged into one label map (vsc_labels("anatomy")), cropped
# to the labelled region and kept at the native 1.5 mm.
#
# Run from the package root with the zip available:
#   VSC_TOTALSEG_ZIP=/path/Totalsegmentator_dataset_small_v201.zip \
#     Rscript data-raw/make_vessel_anatomy.R

devtools::load_all(quiet = TRUE)
zip <- Sys.getenv("VSC_TOTALSEG_ZIP")
stopifnot(nzchar(zip), file.exists(zip))
case <- "s0461"   # ct neck-thorax-abdomen-pelvis, no pathology (meta.csv)
labs <- vsc_labels("anatomy")
tmp <- tempfile("vsc-anatomy-")
dir.create(tmp)
on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
pattern <- paste0(case, "/segmentations/")
listing <- utils::unzip(zip, list = TRUE)$Name
want <- listing[startsWith(listing, pattern) & grepl("\\.nii\\.gz$", listing)]
src <- sub("\\.nii\\.gz$", "", basename(want))
use <- want[src %in% labs$source | grepl("^vertebrae_", src)]
utils::unzip(zip, files = use, exdir = tmp)
files <- file.path(tmp, use)
ref <- read_image(files[1])
map <- array(0L, dim(ref$data))
for (i in seq_len(nrow(labs))) {
  pat <- if (labs$source[i] == "vertebrae_*") "^vertebrae_" else paste0("^", labs$source[i], "$")
  for (f in files[grepl(pat, sub("\\.nii\\.gz$", "", basename(files)))]) {
    m <- resolve_paired_image(f, ref)
    map[m$data != 0 & map == 0L] <- labs$label[i]
  }
}
# vessels win over the heart and spine where masks touch
for (l in 1:10) {
  for (f in files[sub("\\.nii\\.gz$", "", basename(files)) == labs$source[l]]) {
    m <- resolve_paired_image(f, ref)
    map[m$data != 0] <- l
  }
}
img <- reorient_ras(new_vsc_image(map, ref$pixdim, ref$affine, NA_character_))
w <- which(img$data != 0, arr.ind = TRUE)
lo <- pmax(apply(w, 2, min) - 3, 1)
hi <- pmin(apply(w, 2, max) + 3, dim(img$data))
crop <- img$data[lo[1]:hi[1], lo[2]:hi[2], lo[3]:hi[3]]
aff <- img$affine
aff[1:3, 4] <- aff[1:3, 4] + aff[1:3, 1:3] %*% (lo - 1)
out <- as_vsc_image(array(as.integer(crop), dim(crop)), affine = aff)
write_image(out, file.path("inst", "extdata", "anatomy", "vessel_anatomy.nii.gz"))
vol <- lesion_volumes(out, labels = labs[, c("label", "name")], components = FALSE)
print(vol)
readr::write_csv(vol[, c("label", "name", "volume_ml")],
                 file.path("inst", "extdata", "anatomy", "anatomy_volumes.csv"))
