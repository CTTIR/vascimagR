#' Optional Python Packages
#'
#' vascimagR runs completely in R. Some steps can optionally use Python
#' software instead, which is never required and is only called as a
#' separate process (no embedded Python). This table lists the Python
#' packages vascimagR connects to, and further packages that are relevant for
#' vascular image analysis in Python, with what they are for.
#'
#' Python is found through the `PYTHON_BIN` environment variable (default
#' `python3`), e.g. a virtual environment:
#' `Sys.setenv(PYTHON_BIN = "~/venvs/vessels/bin/python")`. Command-line
#' tools installed with pip (`TotalSegmentator`, `nnUNetv2_predict`) are
#' found on the `PATH`.
#'
#' @param check Logical. Test which packages can be imported (starts
#'   Python once per package). Default `FALSE`.
#' @param python Character. Python executable.
#' @return Tibble with `package` (pip name), `module` (import name),
#'   `purpose`, `vascimagR` (the vascimagR functions that use it, or
#'   `"reference only"`), `r_alternative` (what does the job in R), `url`
#'   and, with `check = TRUE`, `installed`.
#' @seealso [vsc_tools()]
#' @export
#' @examples
#' vsc_python()[, c("package", "vascimagR", "r_alternative")]
vsc_python <- function(check = FALSE,
                       python = Sys.getenv("PYTHON_BIN", "python3")) {
  out <- tibble::tribble(
    ~package, ~module, ~purpose, ~vascimagR, ~r_alternative, ~url,
    "TotalSegmentator", "totalsegmentator",
    "CT segmentation: aorta, supra-aortic, iliac and internal carotid arteries, large veins",
    "totalseg_vessels(), check_totalseg(); masks read with read_image()",
    "manual or own vessel masks", "https://github.com/wasserth/TotalSegmentator",
    "nnunetv2", "nnunetv2",
    "Training and inference of own segmentation models (e.g. extravasation, pseudoaneurysm)",
    "nnunet_predict(), check_nnunet()",
    "none (train in Python, measure in R)", "https://github.com/MIC-DKFZ/nnUNet",
    "vmtk", "vmtk", "Vessel centerlines (Voronoi diagram), bifurcations, surfaces",
    "check_vmtk() (reference only)",
    "vessel_centerline(), vessel_profile(), vessel_cpr()", "http://www.vmtk.org",
    "pydicom", "pydicom", "DICOM metadata and anonymisation",
    "extract_dicom_metadata(engine = \"pydicom\"), anonymize_dicom(engine = \"pydicom\")",
    "read_dicom_header(), read_dicom_series(); extract_dicom_metadata(), anonymize_dicom() (default engine)",
    "https://pydicom.github.io",
    "highdicom", "highdicom", "DICOM segmentation objects (DICOM SEG)",
    "reference only", "read_dicom_seg()", "https://github.com/ImagingDataCommons/highdicom",
    "pynrrd", "nrrd", "NRRD images (e.g. 3D Slicer segmentations)",
    "reference only", "read_nrrd()", "https://github.com/mhe/pynrrd",
    "nibabel", "nibabel", "NIfTI and other medical image formats",
    "reference only", "read_image(), write_image() (RNifti)", "https://nipy.org/nibabel/",
    "SimpleITK", "SimpleITK", "Image processing and registration (ITK)",
    "reference only", "reorient_ras(); registration not covered", "https://simpleitk.org",
    "monai", "monai", "Deep learning for medical imaging (PyTorch)",
    "reference only", "none", "https://monai.io"
  )
  if (isTRUE(check)) {
    out$installed <- vapply(out$module, function(m) python_has_module(python, m),
                            logical(1))
  }
  out
}
