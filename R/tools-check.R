#' Check Whether the External Tools Are Installed
#'
#' Each `check_*()` function looks for one tool and reports whether it is
#' available, its version and its path. `vsc_tools()` checks all of them at
#' once. None of the tools is needed for the scores, vessel geometry,
#' bleeding measures, QC and plotting functions, which all run in R.
#'
#' | Function | Tool | Used for |
#' |---|---|---|
#' | `check_totalseg()` | `TotalSegmentator` (Wasserthal et al. 2023) | aorta, supra-aortic, iliac and internal carotid arteries, large veins ([totalseg_vessels()]) |
#' | `check_nnunet()` | `nnUNetv2_predict` (nnU-Net v2, Isensee et al. 2021) | own trained models ([nnunet_predict()]) |
#' | `check_vmtk()` | Python 3 with 'vmtk' (Antiga et al. 2008) | reference centerlines for comparison with [vessel_centerline()] |
#' | `check_dcm2niix()` | `dcm2niix` | [convert_dcm2niix()] |
#' | `check_pydicom()` | Python 3 with 'pydicom' | optional engine of [extract_dicom_metadata()], [anonymize_dicom()] |
#'
#' @param verbose Logical. Print a status message. Default `TRUE`.
#' @param python Character. Python executable. Default: the `PYTHON_BIN`
#'   environment variable or `"python3"`.
#' @return Named list with `available` (logical), `version` (character or
#'   `NA`) and `path` (character or `NA`). `check_totalseg()` also has
#'   `licence_set` (logical; whether a TotalSegmentator licence number is
#'   configured, needed only for its licensed tasks). `check_nnunet()` also
#'   has `results_set` (logical; whether `nnUNet_results` points to an
#'   existing folder). `vsc_tools()` returns a tibble with one row per tool.
#' @references Antiga L, Piccinelli M, Botti L, et al. (2008). An
#'   image-based modeling framework for patient-specific computational
#'   hemodynamics. *Medical and Biological Engineering and Computing*
#'   46(11):1097-1112. \doi{10.1007/s11517-008-0420-1}
#' @examples
#' # Reports availability; returns `available = FALSE` when not installed.
#' check_totalseg(verbose = FALSE)$available
#' vsc_tools(verbose = FALSE)
#' @name check_tools
NULL

#' @rdname check_tools
#' @export
check_totalseg <- function(verbose = TRUE) {
  exe <- find_tool("TotalSegmentator")
  out <- tool_status(
    "TotalSegmentator", exe, version_args = "--version",
    url = "https://github.com/wasserth/TotalSegmentator", verbose = verbose
  )
  out$licence_set <- totalseg_licence_set()
  out
}

#' @rdname check_tools
#' @export
check_nnunet <- function(verbose = TRUE) {
  exe <- find_tool("nnUNetv2_predict")
  out <- tool_status(
    "nnU-Net", exe, version_args = character(),
    url = "https://github.com/MIC-DKFZ/nnUNet", verbose = FALSE
  )
  if (out$available) {
    out$version <- python_package_version(exe, "nnunetv2")
  }
  results <- Sys.getenv("nnUNet_results", unset = "")
  out$results_set <- nzchar(results) && dir.exists(path.expand(results))
  if (verbose) {
    if (out$available) {
      cli::cli_alert_success("nnU-Net found: {out$version} at {.path {exe}}")
    } else {
      cli::cli_alert_danger("nnU-Net not found. See {.url https://github.com/MIC-DKFZ/nnUNet}.")
    }
  }
  out
}

#' @rdname check_tools
#' @export
check_vmtk <- function(python = Sys.getenv("PYTHON_BIN", "python3"),
                       verbose = TRUE) {
  exe <- unname(Sys.which(python))
  available <- nzchar(exe) && python_has_module(python, "vmtk")
  version <- NA_character_
  if (available) {
    code <- "import importlib.metadata as m; print(m.version('vmtk'))"
    version <- tool_version(exe, c("-c", shQuote(code)))
  }
  if (verbose) {
    if (available) {
      cli::cli_alert_success("VMTK found via {.path {exe}}")
    } else {
      cli::cli_alert_danger(
        "VMTK not found. Install e.g. with: {.code conda install -c vmtk vmtk}"
      )
    }
  }
  list(available = available, version = version,
       path = if (available) exe else NA_character_)
}

#' @rdname check_tools
#' @export
check_dcm2niix <- function(verbose = TRUE) {
  tool_status(
    "dcm2niix", find_tool("dcm2niix"), version_args = "-v",
    url = "https://github.com/rordenlab/dcm2niix", verbose = verbose
  )
}

#' @rdname check_tools
#' @export
check_pydicom <- function(python = Sys.getenv("PYTHON_BIN", "python3"),
                          verbose = TRUE) {
  exe <- unname(Sys.which(python))
  available <- nzchar(exe)

  version <- NA_character_
  if (available) {
    res <- suppressWarnings(tryCatch(
      system2(
        exe,
        args = c("-c", shQuote("import pydicom; print(pydicom.__version__)")),
        stdout = TRUE, stderr = TRUE
      ),
      error = function(e) NA_character_
    ))
    if (!anyNA(res) && length(res) > 0 && !grepl("Error|Traceback", res[1])) {
      version <- res[1]
    } else {
      available <- FALSE
    }
  }

  if (verbose) {
    if (available) {
      cli::cli_alert_success("pydicom found: v{version} via {.path {exe}}")
    } else {
      cli::cli_alert_danger(
        "pydicom not found. Install with: {.code pip install pydicom}"
      )
    }
  }

  list(
    available = available,
    version = version,
    path = if (available) exe else NA_character_
  )
}

#' @rdname check_tools
#' @export
vsc_tools <- function(verbose = TRUE) {
  checks <- list(
    "TotalSegmentator" = check_totalseg(verbose = FALSE),
    "nnU-Net" = check_nnunet(verbose = FALSE),
    "VMTK" = check_vmtk(verbose = FALSE),
    "dcm2niix" = check_dcm2niix(verbose = FALSE),
    "pydicom" = check_pydicom(verbose = FALSE)
  )
  out <- tibble::tibble(
    tool = names(checks),
    available = vapply(checks, `[[`, logical(1), "available"),
    version = vapply(checks, function(x) as.character(x$version),
                     character(1)),
    path = vapply(checks, function(x) as.character(x$path), character(1)),
    used_for = c(
      "Aorta, supra-aortic, iliac and internal carotid arteries, large veins (CT)",
      "Own trained segmentation models (nnunet_predict)",
      "Reference centerlines (optional comparison)",
      "DICOM to NIfTI (convert_dcm2niix)",
      "DICOM metadata and anonymisation (optional engine; R is the default)"
    )
  )
  if (verbose) {
    for (i in seq_len(nrow(out))) {
      if (out$available[i]) {
        cli::cli_alert_success("{out$tool[i]}: {out$version[i]}")
      } else {
        cli::cli_alert_danger("{out$tool[i]}: not found")
      }
    }
  }
  out
}

# Internal ----------------------------------------------------------------

# Version of a Python package from the interpreter next to a console script.
python_package_version <- function(exe, package) {
  py <- file.path(dirname(exe), c("python3", "python"))
  py <- py[file.exists(py)]
  if (length(py) == 0L) {
    return(NA_character_)
  }
  code <- sprintf(
    "import importlib.metadata as m; print(m.version('%s'))", package
  )
  tool_version(py[[1L]], c("-c", shQuote(code)))
}

# Whether TotalSegmentator has a licence number in its config.json
# ($TOTALSEG_HOME_DIR or ~/.totalsegmentator).
totalseg_licence_set <- function() {
  home <- Sys.getenv("TOTALSEG_HOME_DIR", unset = "")
  if (!nzchar(home)) {
    home <- file.path(path.expand("~"), ".totalsegmentator")
  }
  cfg <- file.path(home, "config.json")
  if (!file.exists(cfg)) {
    return(FALSE)
  }
  txt <- paste(readLines(cfg, warn = FALSE), collapse = " ")
  grepl('"license_number"\\s*:\\s*"[^"]+"', txt)
}

# Whether a Python interpreter can import a module.
python_has_module <- function(python, module) {
  exe <- unname(Sys.which(python))
  if (!nzchar(exe)) {
    return(FALSE)
  }
  res <- suppressWarnings(system2(
    exe, c("-c", shQuote(sprintf("import %s", module))),
    stdout = FALSE, stderr = FALSE
  ))
  identical(as.integer(res), 0L)
}
