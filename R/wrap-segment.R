#' Segment Vessels with TotalSegmentator
#'
#' A thin wrapper around TotalSegmentator (Wasserthal et al. 2023), run on
#' a CT in NIfTI format. TotalSegmentator is not needed by the rest of the
#' package; it is found on the `PATH` after `pip install TotalSegmentator`
#' (see [check_tools()]). The masks it writes are read with [read_image()]
#' and can go straight into [vessel_centerline()], [ct_phase()] or
#' [detect_extravasation()] (as vessels to exclude).
#'
#' - `task = "total"` runs the openly licensed `total` task restricted
#'   (`--roi_subset`) to the vessel classes chosen in `structures`:
#'   `"aorta"` (aorta), `"supra_aortic"` (brachiocephalic trunk, left and
#'   right subclavian and common carotid arteries), `"iliac"` (left and
#'   right common iliac arteries), `"veins"` (superior and inferior vena
#'   cava, left and right brachiocephalic and iliac veins) and `"portal"`
#'   (portal and splenic vein). One mask file per class is written.
#' - `task = "headneck_bones_vessels"` runs the open head-and-neck subtask,
#'   which adds the left and right internal carotid arteries and internal
#'   jugular veins (with bones and cartilages of the neck); `structures` is
#'   ignored and the four vessel masks are checked.
#'
#' The `total` task has no visceral arteries (coeliac trunk, superior
#' mesenteric, renal or splenic artery), no vertebral and no limb arteries,
#' and no injury classes. Tasks that need a TotalSegmentator licence
#' (e.g. `heartchambers_highres`, `coronary_arteries`, the aorta report and
#' the contrast-phase model, free for non-commercial use only) are not
#' wrapped; run them directly if your licence allows it.
#'
#' Outputs are written next to the input unless a folder is given. An
#' existing output made from the same input and arguments is reused, unless
#' `overwrite = TRUE`; a receipt with checksums records what was run.
#' Automatic masks are a starting point: check them (for instance with
#' [plot_slice()]) before measuring. Models trained on normal anatomy may
#' leave out a pseudoaneurysm sac, an intimal flap or extravasated contrast.
#'
#' @param input Character. Path to the CT (`.nii` or `.nii.gz`).
#' @param output_dir Character. Folder for the output. Default:
#'   `<input>_totalseg_<task>` next to the input.
#' @param task Character. `"total"` (default) or
#'   `"headneck_bones_vessels"`.
#' @param structures Character. Vessel groups for `task = "total"`: any of
#'   `"aorta"`, `"supra_aortic"`, `"iliac"`, `"veins"`, `"portal"`. Default
#'   all.
#' @param device Character. `"cpu"`, `"gpu"` or `"gpu:X"`.
#' @param fast Logical. Use TotalSegmentator's faster 3 mm model. Default
#'   `FALSE`.
#' @param overwrite Logical. Run again even if the output exists. Default
#'   `FALSE`.
#' @param verbose Logical. Print the command and the tool's output.
#'   Default `TRUE`.
#' @return Path of the output folder with attribute `files` (one mask per
#'   structure). `NA` with a warning if the tool fails.
#' @references Wasserthal J, Breit HC, Meyer MT, et al. (2023).
#'   TotalSegmentator: robust segmentation of 104 anatomic structures in CT
#'   images. *Radiology: Artificial Intelligence* 5(5):e230024.
#'   \doi{10.1148/ryai.230024}
#' @seealso [nnunet_predict()] for own trained models, [check_tools()]
#' @export
#' @examples
#' \dontrun{
#' out <- totalseg_vessels("cta.nii.gz", structures = c("aorta", "iliac"))
#' aorta <- read_image(file.path(out, "aorta.nii.gz"))
#' totalseg_vessels("neck_cta.nii.gz", task = "headneck_bones_vessels")
#' }
totalseg_vessels <- function(input, output_dir = NULL,
                             task = c("total", "headneck_bones_vessels"),
                             structures = c("aorta", "supra_aortic", "iliac",
                                            "veins", "portal"),
                             device = "cpu", fast = FALSE, overwrite = FALSE,
                             verbose = TRUE) {
  check_nifti_input(input)
  task <- rlang::arg_match(task)
  output_dir <- output_dir %||% paste0(nii_stem(input), "_totalseg_", task)
  if (task == "total") {
    structures <- rlang::arg_match(structures, multiple = TRUE)
    rois <- unlist(vessel_rois()[structures], use.names = FALSE)
    expected <- file.path(output_dir, paste0(rois, ".nii.gz"))
    args <- c("-i", input, "-o", output_dir, "--roi_subset", rois,
              "--device", device)
  } else {
    expected <- file.path(output_dir, paste0(headneck_vessels(), ".nii.gz"))
    args <- c("-i", input, "-o", output_dir, "-ta", task, "--device", device)
  }
  if (isTRUE(fast)) args <- c(args, "--fast")
  run_totalseg(input, output_dir, expected, args, overwrite, verbose)
}

#' Predict with an Own nnU-Net Model
#'
#' Runs `nnUNetv2_predict` of nnU-Net v2 (Isensee et al. 2021) on a folder
#' of images, with weights the user has trained or obtained (for example a
#' model for extravasation, pseudoaneurysm or haemoperitoneum trained on
#' institutional data). No weights are shipped or downloaded. nnU-Net finds
#' trained models through the environment variable `nnUNet_results`, which
#' must point to an existing folder; set it with [Sys.setenv()] before the
#' call.
#'
#' Input images follow the nnU-Net naming: `<case>_0000.nii.gz` for the
#' first channel, `<case>_0001.nii.gz` for the second (e.g. a second
#' contrast phase), and so on. One label map `<case>.nii.gz` per case is
#' expected in `output_dir`. As for [totalseg_vessels()], a completed run
#' with the same inputs and arguments is reused unless `overwrite = TRUE`.
#'
#' @param input_dir Character. Folder with the input images.
#' @param output_dir Character. Folder for the predicted label maps.
#' @param dataset Character or integer. nnU-Net dataset name or id (`-d`),
#'   e.g. `"Dataset501_Extravasation"` or `501`.
#' @param configuration Character. Configuration (`-c`). Default
#'   `"3d_fullres"`.
#' @param folds Integer vector or `NULL`. Folds to use (`-f`); `NULL` uses
#'   nnU-Net's default.
#' @param trainer,plans,checkpoint Character or `NULL`. Trainer class
#'   (`-tr`), plans identifier (`-p`) and checkpoint file name (`-chk`);
#'   `NULL` uses nnU-Net's defaults.
#' @param device Character. `"cpu"` (default), `"cuda"` or `"mps"`.
#' @inheritParams totalseg_vessels
#' @return Path of `output_dir` with attribute `files` (one label map per
#'   case). `NA` with a warning if the tool fails.
#' @references Isensee F, Jaeger PF, Kohl SAA, Petersen J, Maier-Hein KH
#'   (2021). nnU-Net: a self-configuring method for deep learning-based
#'   biomedical image segmentation. *Nature Methods* 18(2):203-211.
#'   \doi{10.1038/s41592-020-01008-z}
#' @seealso [check_nnunet()]
#' @export
#' @examples
#' \dontrun{
#' Sys.setenv(nnUNet_results = "~/nnunet/results")
#' nnunet_predict("cases/", "predictions/", dataset = 501, folds = 0:4)
#' }
nnunet_predict <- function(input_dir, output_dir, dataset,
                           configuration = "3d_fullres", folds = NULL,
                           trainer = NULL, plans = NULL, checkpoint = NULL,
                           device = c("cpu", "cuda", "mps"),
                           overwrite = FALSE, verbose = TRUE) {
  check_string(input_dir)
  check_string(output_dir)
  check_string(configuration)
  device <- rlang::arg_match(device)
  if (!(is.character(dataset) || is.numeric(dataset)) || length(dataset) != 1L ||
      is.na(dataset)) {
    cli::cli_abort("{.arg dataset} must be one dataset name or id.",
                   class = "vascimagR_error_input")
  }
  if (!is.null(folds) && (!is.numeric(folds) || anyNA(folds) ||
                          any(folds != floor(folds)) || any(folds < 0))) {
    cli::cli_abort("{.arg folds} must hold whole numbers >= 0.",
                   class = "vascimagR_error_input")
  }
  for (a in list(trainer, plans, checkpoint)) {
    if (!is.null(a)) check_string(a)
  }
  if (!dir.exists(input_dir)) {
    cli::cli_abort("Input folder not found: {.path {input_dir}}",
                   class = "vascimagR_error_input")
  }
  inputs <- list.files(input_dir, pattern = "_[0-9]{4}\\.nii(\\.gz)?$",
                       full.names = TRUE)
  if (!length(inputs)) {
    cli::cli_abort(c(
      "{.path {input_dir}} holds no nnU-Net input images.",
      "i" = "Name them {.file <case>_0000.nii.gz} (one file per channel)."
    ), class = "vascimagR_error_input")
  }
  results <- Sys.getenv("nnUNet_results", unset = "")
  if (!nzchar(results) || !dir.exists(path.expand(results))) {
    cli::cli_abort(c(
      "nnU-Net cannot find trained models.",
      "i" = "Set the environment variable {.envvar nnUNet_results} to the folder with your trained model, e.g. {.code Sys.setenv(nnUNet_results = \"~/nnunet/results\")}."
    ), class = "vascimagR_error_tool")
  }
  ext <- if (all(grepl("\\.gz$", inputs))) ".nii.gz" else ".nii"
  cases <- unique(sub("_[0-9]{4}\\.nii(\\.gz)?$", "", basename(inputs)))
  expected <- file.path(output_dir, paste0(cases, ext))
  args <- c("-i", input_dir, "-o", output_dir, "-d", as.character(dataset),
            "-c", configuration)
  if (!is.null(folds)) args <- c(args, "-f", as.character(as.integer(folds)))
  if (!is.null(trainer)) args <- c(args, "-tr", trainer)
  if (!is.null(plans)) args <- c(args, "-p", plans)
  if (!is.null(checkpoint)) args <- c(args, "-chk", checkpoint)
  args <- c(args, "-device", device)
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  request <- tool_request("nnUNetv2_predict", args, inputs, NULL)
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output_dir, files = expected))
  }
  transaction <- begin_tool_outputs(expected, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("nnUNetv2_predict", args, verbose = verbose)
  out <- tool_result(res, expected, "nnUNetv2_predict", request, transaction)
  if (all(is.na(out))) {
    return(NA_character_)
  }
  structure(output_dir, files = expected)
}

# Internal ----------------------------------------------------------------

# Vessel classes of the open TotalSegmentator `total` task (v2).
vessel_rois <- function() {
  list(
    aorta = "aorta",
    supra_aortic = c("brachiocephalic_trunk", "subclavian_artery_left",
                     "subclavian_artery_right", "common_carotid_artery_left",
                     "common_carotid_artery_right"),
    iliac = c("iliac_artery_left", "iliac_artery_right"),
    veins = c("superior_vena_cava", "inferior_vena_cava",
              "brachiocephalic_vein_left", "brachiocephalic_vein_right",
              "iliac_vena_left", "iliac_vena_right"),
    portal = "portal_vein_and_splenic_vein"
  )
}

# Vessel masks of the `headneck_bones_vessels` subtask.
headneck_vessels <- function() {
  c("internal_carotid_artery_left", "internal_carotid_artery_right",
    "internal_jugular_vein_left", "internal_jugular_vein_right")
}

run_totalseg <- function(input, output_dir, expected, args, overwrite,
                         verbose) {
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  request <- tool_request("TotalSegmentator", args, input, NULL)
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output_dir, files = expected))
  }
  transaction <- begin_tool_outputs(expected, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("TotalSegmentator", args, verbose = verbose)
  out <- tool_result(res, expected, "TotalSegmentator", request, transaction)
  if (all(is.na(out))) {
    return(NA_character_)
  }
  structure(output_dir, files = expected)
}
