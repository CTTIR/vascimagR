#' Example Vascular CT Phantoms and Vessel Anatomy
#'
#' `vascimagR` ships synthetic CT phantoms of vascular injuries for teaching,
#' examples and tests, drawn from geometric shapes (no patient data, no
#' third-party images), and a label map of the major vessels of a real
#' adult:
#'
#' | Name | Content |
#' |---|---|
#' | `tubes` | a straight tube (radius 3 mm) and a curved tube (radius 4 mm, radius of curvature 40 mm), 0.5 mm voxels, no noise: checks of centerline and diameter |
#' | `carotid` | carotid-like artery (radius 3 mm) with a 40 % narrowing from an intramural haematoma (Denver grade II lesion) and a saccular pseudoaneurysm (grade III), 0.5 mm voxels |
#' | `aorta` | thoracic aorta (ascending, arch, descending; radius 15 to 11 mm) with an intimal flap of 15 mm, a pseudoaneurysm (external contour abnormality) and a periaortic haematoma, 1 mm voxels |
#' | `spleen` | upper abdomen in the arterial, portal venous and delayed phase: a splenic pseudoaneurysm that washes out, active bleeding at the lower pole that grows beyond the capsule, haemoperitoneum and a sentinel clot, 2 mm voxels |
#' | `vessel_anatomy` | label map of the aorta, supra-aortic and iliac arteries, inferior vena cava, portal vein, heart, kidneys and spine of a real adult at 2 mm, see [vsc_labels()] `"anatomy"` |
#'
#' Each phantom has a CT in HU (`"image"`, noise SD 8 HU except `tubes`),
#' an injury label map (`"mask"`, [vsc_labels()] `"vascimagR"`) and a map
#' of the structures (`"vessels"`, [vsc_labels()] `"phantom"`); the spleen
#' phantom also has a mask of the peritoneal cavity (`"cavity"`). The
#' spleen images and injury masks differ by `phase`; the other files are
#' shared. `vsc_example_truth()` gives the ground truth: dimensions and
#' volumes (`"geometry"`), the bleeding lesions per phase (`"bleeding"`)
#' and the expected grades (`"scores"`). The script that builds the
#' phantoms is in the package source
#' (`data-raw/make_vascular_phantom.R`).
#'
#' The anatomy example holds segmentation masks only (no CT intensities)
#' of one case of the TotalSegmentator v2 small subset (Wasserthal et al.
#' 2023), licensed CC BY 4.0, merged and resampled by
#' `data-raw/make_vessel_anatomy.R`. It is meant for centerline and 3D
#' figures, e.g. with [vessel_centerline()] and [injury_mesh()].
#'
#' @param name Character. `"tubes"`, `"carotid"`, `"aorta"`, `"spleen"`
#'   or `"vessel_anatomy"`.
#' @param what Character. `"image"` (the CT in HU), `"mask"` (injury
#'   labels), `"vessels"` (structures) or `"cavity"` (spleen only). Only
#'   `"image"` for `"vessel_anatomy"`.
#' @param phase Character. `"arterial"` (default), `"portal"` or
#'   `"delayed"`; used for the spleen phantom.
#' @param table Character. `"geometry"`, `"bleeding"` or `"scores"`.
#' @references Wasserthal J, Breit HC, Meyer MT, et al. (2023).
#'   TotalSegmentator: robust segmentation of 104 anatomic structures in CT
#'   images. *Radiology: Artificial Intelligence* 5(5):e230024.
#'   \doi{10.1148/ryai.230024}. Data: \doi{10.5281/zenodo.10047263}.
#' @return `vsc_example()`: path to a NIfTI file. `vsc_example_truth()`: a
#'   tibble.
#' @export
#' @examples
#' ct <- vsc_example("carotid")
#' read_image(ct)
#' vsc_example("spleen", "image", phase = "delayed")
#' vsc_example_truth("geometry")
#' vsc_example_truth("bleeding")
vsc_example <- function(name = c("tubes", "carotid", "aorta", "spleen",
                                 "vessel_anatomy"),
                        what = c("image", "mask", "vessels", "cavity"),
                        phase = c("arterial", "portal", "delayed")) {
  name <- rlang::arg_match(name)
  what <- rlang::arg_match(what)
  phase <- rlang::arg_match(phase)
  if (name == "vessel_anatomy") {
    if (what != "image") {
      cli::cli_abort(c(
        "The anatomy example is a single label map.",
        "i" = "Use {.code vsc_example(\"vessel_anatomy\")}; its labels are {.code vsc_labels(\"anatomy\")}."
      ), class = "vascimagR_error_input")
    }
    return(system.file("extdata", "anatomy", "vessel_anatomy.nii.gz",
                       package = "vascimagR", mustWork = TRUE))
  }
  if (what == "cavity" && name != "spleen") {
    cli::cli_abort("Only the spleen phantom has a cavity mask.",
                   class = "vascimagR_error_input")
  }
  file <- if (name == "spleen") {
    switch(what,
           image = paste0("spleen_", phase),
           mask = paste0("spleen_mask_", phase),
           vessels = "spleen_vessels",
           cavity = "spleen_cavity")
  } else {
    paste0(name, if (what != "image") paste0("_", what))
  }
  system.file("extdata", "phantom", paste0(file, ".nii.gz"),
              package = "vascimagR", mustWork = TRUE)
}

#' @rdname vsc_example
#' @export
vsc_example_truth <- function(table = c("geometry", "bleeding", "scores")) {
  table <- rlang::arg_match(table)
  file <- system.file("extdata", "phantom", paste0("truth_", table, ".csv"),
                      package = "vascimagR", mustWork = TRUE)
  readr::read_csv(file, show_col_types = FALSE)
}
