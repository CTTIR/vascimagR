#' Attenuation of a Region of Interest
#'
#' Median (or mean) attenuation of the voxels of a mask, after removing a
#' rim of `erode_mm` at its edge so that partial volume with the
#' surroundings does not lower the value of small vessels. Used for the
#' aortic and portal venous attenuation of [ct_phase()] and for the
#' reference attenuation of [detect_extravasation()].
#'
#' @param image CT image (`vsc_image`, NIfTI path or array).
#' @param mask Mask or label map on the grid of `image`.
#' @param label Integer or `NULL`. Label(s) to use; `NULL` uses all
#'   non-zero voxels.
#' @param erode_mm Numeric. Rim to remove. Default the largest voxel
#'   dimension; falls back to the whole mask if nothing is left.
#' @param stat Character. `"median"` (default) or `"mean"`.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A number (HU).
#' @export
#' @examples
#' ct <- vsc_example("spleen", phase = "arterial")
#' ves <- vsc_example("spleen", "vessels")
#' roi_hu(ct, ves, label = 1)   # aorta
#' roi_hu(ct, ves, label = 3)   # portal vein
roi_hu <- function(image, mask, label = NULL, erode_mm = NULL,
                   stat = c("median", "mean"), pixdim = NULL) {
  stat <- rlang::arg_match(stat)
  img <- resolve_image(image, pixdim)
  m <- resolve_paired_image(mask, img, arg = "mask")
  sel <- mask_select(m$data, label)
  if (!any(sel)) {
    cli::cli_abort("{.arg mask} has no voxels with the chosen label.",
                   class = "vascimagR_error_input")
  }
  erode_mm <- erode_mm %||% max(img$pixdim)
  check_number(erode_mm, lower = 0)
  core <- sel
  if (erode_mm > 0) {
    core <- sel & inside_distance(sel, img$pixdim) > erode_mm
    if (!any(core)) core <- sel
  }
  v <- img$data[core]
  if (stat == "median") stats::median(v, na.rm = TRUE) else mean(v, na.rm = TRUE)
}

#' Contrast Phase of a CT Series
#'
#' Classifies a contrast-enhanced CT series as non-contrast, arterial,
#' portal venous or delayed phase from the attenuation of the aorta and of
#' the portal vein, which can be measured with [roi_hu()] on masks from
#' [totalseg_vessels()] (classes `aorta` and
#' `portal_vein_and_splenic_vein`). The rules, applied in this order:
#'
#' 1. non-contrast: aorta below `thresholds["enhanced"]`;
#' 2. arterial: aorta exceeds the portal vein by at least
#'    `thresholds["arterial_gap"]`;
#' 3. portal venous: portal vein at least `thresholds["portal"]`;
#' 4. delayed: the rest (both enhanced, equal and below the portal-venous
#'    level).
#'
#' The default thresholds were calibrated on the multiphase liver CT of
#' the IDC `hcc_tace_seg` collection (CC BY 4.0), with the series
#' descriptions as reference; the accuracy is reported in the package's
#' validation (`validation/README.md`). They describe typical injection
#' protocols; check them on your own protocol.
#'
#' @param aorta_hu,portal_hu Numeric vectors. Attenuation of the aorta and
#'   of the portal vein (HU).
#' @param thresholds Named numeric vector with `enhanced`, `arterial_gap`
#'   and `portal`. Default [ct_phase_thresholds()].
#' @return Tibble with `aorta_hu`, `portal_hu`, `difference` (aorta minus
#'   portal vein) and `phase`.
#' @seealso [roi_hu()], [extravasation_dynamics()]
#' @export
#' @examples
#' ct_phase(aorta_hu = c(45, 320, 170, 120), portal_hu = c(40, 110, 175, 115))
#'
#' # from images
#' ves <- vsc_example("spleen", "vessels")
#' ph <- c("arterial", "portal", "delayed")
#' hu <- sapply(ph, function(p) {
#'   ct <- vsc_example("spleen", phase = p)
#'   c(roi_hu(ct, ves, label = 1), roi_hu(ct, ves, label = 3))
#' })
#' ct_phase(hu[1, ], hu[2, ])
ct_phase <- function(aorta_hu, portal_hu, thresholds = ct_phase_thresholds()) {
  check_metric_inputs(aorta_hu = aorta_hu, portal_hu = portal_hu)
  need <- c("enhanced", "arterial_gap", "portal")
  if (!is.numeric(thresholds) || !all(need %in% names(thresholds))) {
    cli::cli_abort("{.arg thresholds} must be a named numeric vector with {.val {need}}.",
                   class = "vascimagR_error_input")
  }
  n <- common_length(list(aorta_hu, portal_hu))
  a <- rep_len(aorta_hu, n)
  p <- rep_len(portal_hu, n)
  phase <- ifelse(a < thresholds[["enhanced"]], "non_contrast",
           ifelse(a - p >= thresholds[["arterial_gap"]], "arterial",
           ifelse(p >= thresholds[["portal"]], "portal_venous", "delayed")))
  tibble::tibble(aorta_hu = a, portal_hu = p, difference = a - p,
                 phase = phase)
}

#' @rdname ct_phase
#' @export
ct_phase_thresholds <- function() {
  file <- system.file("extdata", "reference", "ct_phase_thresholds.csv",
                      package = "vascimagR", mustWork = TRUE)
  t <- readr::read_csv(file, show_col_types = FALSE, comment = "#")
  stats::setNames(t$value, t$threshold)
}

#' Detect Candidate Active Extravasation of Contrast
#'
#' Finds focal collections of vascular-density contrast outside the
#' vessels: candidates for active extravasation, pseudoaneurysms and
#' arteriovenous fistulas on contrast-enhanced CT. A voxel is a candidate
#' when
#'
#' - its attenuation is inside `window` (default 85-370 HU, the range of
#'   active extravasation quoted by Lubner et al. 2007, secondary source:
#'   the original table was not checked) and, when `aorta_hu` and
#'   `relative` are given, at least `relative * aorta_hu` (extravasated
#'   contrast is near arterial density: Willmann et al. 2002 measured a
#'   mean of 155 HU against 199 HU in the aorta);
#' - it is not in `exclude` (vessel masks, the renal collecting system and
#'   bladder with excreted contrast, enhancing bowel) dilated by
#'   `exclude_margin_mm`;
#' - it is not bone: voxels above `bone_hu`, with the cancellous bone they
#'   enclose in each axial slice, dilated by `bone_margin_mm`;
#' - it is inside `search` (e.g. the abdominal cavity) when given;
#' - inside an organ of `organs` (a label map, e.g. spleen, liver,
#'   kidneys), it exceeds the median attenuation of that organ by at least
#'   `organ_excess_hu`, so that enhancing parenchyma is not a candidate.
#'
#' Connected candidates (26-neighbourhood) of at least `min_volume_ml` are
#' kept. For each, the table also gives the area, perimeter and the
#' largest and smallest caliper width in its largest axial section, the
#' two-dimensional measures of active extravasation on which the
#' dynamics classes of Chomchalerm et al. (2025) are based (see
#' [avce_class()]).
#'
#' `organ_excess_hu`, `bone_hu`, the margins and `min_volume_ml` are
#' tuning constants of this detector, not clinical thresholds. No open CT
#' dataset has voxel masks of traumatic extravasation (December 2026): the
#' detector is checked on the phantoms, and the script
#' `validation/v7-rsna-extravasation.R` calibrates it against the
#' slice-level labels of the RSNA 2023 abdominal trauma data.
#'
#' @param image CT image (`vsc_image`, NIfTI path or array) in HU.
#' @param exclude Optional mask or label map (all non-zero voxels) to
#'   exclude, on the grid of `image`; or a list of them.
#' @param search Optional mask restricting the search.
#' @param organs Optional organ label map (see Details).
#' @param window Numeric vector of length 2. HU range. Default
#'   `c(85, 370)`.
#' @param aorta_hu Numeric or `NULL`. Aortic attenuation of this series
#'   (e.g. from [roi_hu()]).
#' @param relative Numeric or `NULL`. Lower bound as a fraction of
#'   `aorta_hu`.
#' @param organ_excess_hu Numeric. Default 40.
#' @param bone_hu Numeric. Default 700.
#' @param bone_margin_mm,exclude_margin_mm Numeric. Defaults 2 and 1 mm.
#' @param min_volume_ml Numeric. Default 0.05.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per candidate, largest first: `component`,
#'   `volume_ml`, `mean_hu`, `max_hu`, `organ` (label of the organ holding
#'   most of it, `NA` outside), `x`, `y`, `z` (centroid), and in the
#'   largest axial section `axial_area_mm2`, `axial_perimeter_mm`,
#'   `max_length_mm`, `min_length_mm`. Attribute `mask`: a `vsc_image` with
#'   the candidates numbered as in `component`.
#' @references Lubner M, Menias C, Rucker C, et al. (2007). Blood in the
#'   belly: CT findings of hemoperitoneum. *RadioGraphics* 27(1):109-125.
#'   \doi{10.1148/rg.271065042}
#'
#'   Willmann JK, Roos JE, Platz A, et al. (2002). Multidetector CT:
#'   detection of active hemorrhage in patients with blunt abdominal
#'   trauma. *American Journal of Roentgenology* 179(2):437-444.
#'   \doi{10.2214/ajr.179.2.1790437}
#'
#'   Chomchalerm G, et al. (2025). Rapid, moderate, or slow bleeding? CT
#'   analysis of abdominopelvic active vascular contrast extravasation
#'   classes and mortality outcomes. *European Radiology*
#'   35(11):6669-6681. \doi{10.1007/s00330-025-11693-z}
#' @seealso [extravasation_dynamics()], [bleed_containment()]
#' @export
#' @examples
#' ct <- vsc_example("spleen", phase = "portal")
#' ves <- read_image(vsc_example("spleen", "vessels"))
#' organs <- ves
#' organs$data[!organs$data %in% 4:6] <- 0L      # spleen, liver, kidney
#' vessels <- ves
#' vessels$data[!vessels$data %in% 1:3] <- 0L
#' ae <- detect_extravasation(ct, exclude = vessels, organs = organs)
#' ae
detect_extravasation <- function(image, exclude = NULL, search = NULL,
                                 organs = NULL, window = c(85, 370),
                                 aorta_hu = NULL, relative = NULL,
                                 organ_excess_hu = 40, bone_hu = 700,
                                 bone_margin_mm = 2, exclude_margin_mm = 1,
                                 min_volume_ml = 0.05, pixdim = NULL) {
  img <- resolve_image(image, pixdim)
  if (!is.numeric(window) || length(window) != 2L || any(!is.finite(window)) ||
        window[1] >= window[2]) {
    cli::cli_abort("{.arg window} must be two increasing HU values.",
                   class = "vascimagR_error_input")
  }
  check_number(aorta_hu, allow_null = TRUE)
  check_number(relative, lower = 0, upper = 2, allow_null = TRUE)
  check_number(organ_excess_hu)
  check_number(bone_hu)
  check_number(bone_margin_mm, lower = 0)
  check_number(exclude_margin_mm, lower = 0)
  check_number(min_volume_ml, lower = 0)
  cand_info <- extravasation_candidates(img, exclude, search, organs, window,
                                        aorta_hu, relative, organ_excess_hu,
                                        bone_hu, bone_margin_mm,
                                        exclude_margin_mm)
  cand <- cand_info$cand
  comp <- label_components(cand, 26L)
  vox <- voxel_volume_mm3(img)
  sizes <- tabulate(comp[comp > 0]) * vox / 1000
  keep <- which(sizes >= min_volume_ml)
  keep <- keep[order(-sizes[keep])]
  out_mask <- array(0L, dim(cand))
  rows <- lapply(seq_along(keep), function(r) {
    idx <- which(comp == keep[r])
    out_mask[idx] <<- r
    lesion_row(img, idx, organ_map = cand_info$organ_map, component = r)
  })
  res <- if (length(rows)) dplyr::bind_rows(rows) else empty_lesion_table()
  attr(res, "mask") <- new_vsc_image(out_mask, img$pixdim, img$affine, NA_character_)
  res
}

#' Multiphase Dynamics of Contrast Extravasation
#'
#' Separates active bleeding from contained vascular injuries
#' (pseudoaneurysm, arteriovenous fistula) on multiphase CT, following the
#' imaging definitions of the 2018 AAST organ injury scale (Kozar et al.
#' 2018, read via secondary sources): a contained vascular injury is a
#' focal collection of vascular contrast that *decreases* in attenuation on
#' later phases (it washes out with the blood pool), active bleeding is
#' vascular contrast that *increases* in size or attenuation on later
#' phases (it pools).
#'
#' Candidates are detected in every phase with [detect_extravasation()]
#' (all further arguments go there). Candidates of different phases that
#' overlap, after dilation by `match_mm`, are one lesion. For each lesion
#' the function reports, per phase, the detected volume and the mean
#' attenuation over the lesion's region (the union of its candidates over
#' all phases, so that the attenuation of the same place is compared). It
#' then compares the first with the last phase:
#'
#' - `"active_bleeding"`: the volume grows by at least `min_growth`
#'   (relative) or the attenuation rises by at least `min_hu_change` while
#'   the volume does not shrink;
#' - `"contained_vascular_injury"`: the attenuation falls by at least
#'   `min_hu_change` and the volume does not grow;
#' - `"indeterminate"`: neither.
#'
#' When phases named `"arterial"` and `"portal"` are present, the percent
#' change of the perimeter of the largest axial section from the arterial
#' to the portal venous phase and its class by [avce_class()] (Chomchalerm
#' et al. 2025) are added.
#'
#' The phases must be on the same grid (same acquisition, or registered
#' beforehand). `min_growth`, `min_hu_change` and `match_mm` are tolerances
#' of this method for measurement noise, not values from the literature.
#'
#' @param images Named list of CT images (`vsc_image`, NIfTI paths or
#'   arrays) in temporal order, e.g. `list(arterial = , portal = ,
#'   delayed = )`.
#' @param aorta_hu Numeric vector or `NULL`: aortic attenuation per phase,
#'   passed to [detect_extravasation()] with `relative`.
#' @param ... Further arguments to [detect_extravasation()] (e.g.
#'   `exclude`, `organs`, `relative`).
#' @param min_growth Numeric. Default 0.2 (20 %).
#' @param min_hu_change Numeric. Default 10 HU.
#' @param match_mm Numeric. Default 3.
#' @return Tibble with one row per lesion: `lesion`, `class`, per phase
#'   `volume_ml_<phase>` and `hu_<phase>`, `growth` (last over first
#'   volume), `hu_change` (last minus first), and when available
#'   `perimeter_change_pct` and `avce_class`. Attribute `mask`: lesion
#'   regions numbered as in `lesion`.
#' @references Kozar RA, Crandall M, Shanmuganathan K, et al. (2018).
#'   Organ injury scaling 2018 update: spleen, liver, and kidney. *Journal
#'   of Trauma and Acute Care Surgery* 85(6):1119-1122.
#'   \doi{10.1097/TA.0000000000002058}
#'
#'   Chomchalerm G, et al. (2025). Rapid, moderate, or slow bleeding? CT
#'   analysis of abdominopelvic active vascular contrast extravasation
#'   classes and mortality outcomes. *European Radiology*
#'   35(11):6669-6681. \doi{10.1007/s00330-025-11693-z}
#' @seealso [detect_extravasation()], [grade_aast_vascular()],
#'   [avce_class()]
#' @export
#' @examples
#' ph <- c("arterial", "portal", "delayed")
#' imgs <- stats::setNames(lapply(ph, function(p) vsc_example("spleen", phase = p)), ph)
#' ves <- read_image(vsc_example("spleen", "vessels"))
#' organs <- ves
#' organs$data[!organs$data %in% 4:6] <- 0L
#' vessels <- ves
#' vessels$data[!vessels$data %in% 1:3] <- 0L
#' dyn <- extravasation_dynamics(imgs, exclude = vessels, organs = organs)
#' dyn[, c("lesion", "class", "growth", "hu_change")]
#' vsc_example_truth("bleeding")
extravasation_dynamics <- function(images, aorta_hu = NULL, ...,
                                   min_growth = 0.2, min_hu_change = 10,
                                   match_mm = 3) {
  if (!is.list(images) || inherits(images, "vsc_image") || length(images) < 2L ||
        is.null(names(images)) || any(!nzchar(names(images))) ||
        anyDuplicated(names(images))) {
    cli::cli_abort("{.arg images} must be a named list of at least two phases.",
                   class = "vascimagR_error_input")
  }
  check_number(min_growth, lower = 0)
  check_number(min_hu_change, lower = 0)
  check_number(match_mm, lower = 0)
  if (!is.null(aorta_hu) && (length(aorta_hu) != length(images) || !is.numeric(aorta_hu))) {
    cli::cli_abort("{.arg aorta_hu} needs one value per phase.",
                   class = "vascimagR_error_input")
  }
  ph <- names(images)
  imgs <- lapply(images, resolve_image)
  ref <- imgs[[1]]
  for (i in seq_along(imgs)[-1]) assert_same_grid(ref, imgs[[i]], ph[i])
  det <- lapply(seq_along(imgs), function(i) {
    detect_extravasation(imgs[[i]], aorta_hu = if (!is.null(aorta_hu)) aorta_hu[i], ...)
  })
  masks <- lapply(det, function(x) attr(x, "mask")$data > 0)
  union <- Reduce(`|`, masks)
  dim(union) <- dim(ref$data)
  joined <- dilate_mm(union, match_mm, ref$pixdim)
  comp <- label_components(joined, 26L)
  comp[!union] <- 0L
  ids <- sort(unique(comp[comp > 0]))
  vox <- voxel_volume_mm3(ref)
  out_mask <- array(0L, dim(union))
  rows <- lapply(seq_along(ids), function(r) {
    region <- comp == ids[r]
    out_mask[region] <<- r
    vols <- vapply(masks, function(m) sum(m & region) * vox / 1000, numeric(1))
    hus <- vapply(imgs, function(im) mean(im$data[region], na.rm = TRUE), numeric(1))
    first <- which(vols > 0)[1]
    growth <- vols[length(vols)] / vols[first]
    huc <- hus[length(hus)] - hus[first]
    vol_up <- growth >= 1 + min_growth
    vol_down <- growth < 1
    cls <- if (vol_up || (huc >= min_hu_change && !vol_down)) {
      "active_bleeding"
    } else if (huc <= -min_hu_change && !vol_up) {
      "contained_vascular_injury"
    } else {
      "indeterminate"
    }
    row <- tibble::tibble(lesion = r, class = cls)
    for (i in seq_along(ph)) {
      row[[paste0("volume_ml_", ph[i])]] <- vols[i]
      row[[paste0("hu_", ph[i])]] <- hus[i]
    }
    row$growth <- growth
    row$hu_change <- huc
    if (all(c("arterial", "portal") %in% ph)) {
      ia <- match("arterial", ph)
      ip <- match("portal", ph)
      pa <- section_measures(ref, which(masks[[ia]] & region))$axial_perimeter_mm
      pp <- section_measures(ref, which(masks[[ip]] & region))$axial_perimeter_mm
      if (is.finite(pa) && pa > 0 && is.finite(pp)) {
        ac <- avce_class(pa, pp, measure = "perimeter")
        row$perimeter_change_pct <- ac$pct_change
        row$avce_class <- as.character(ac$class)
      } else {
        row$perimeter_change_pct <- NA_real_
        row$avce_class <- NA_character_
      }
    }
    row
  })
  res <- dplyr::bind_rows(rows)
  if (!nrow(res)) {
    res <- tibble::tibble(lesion = integer(), class = character())
  }
  attr(res, "mask") <- new_vsc_image(out_mask, ref$pixdim, ref$affine, NA_character_)
  res
}

#' Is a Bleed Contained Within an Organ?
#'
#' Measures how much of each bleeding lesion lies inside an organ (spleen,
#' liver, kidney) and whether it extends beyond it. In the 2018 AAST organ
#' injury scale this decides between grades: for the spleen, a vascular
#' injury or active bleeding confined within the capsule is grade IV and
#' active bleeding beyond the spleen into the peritoneum grade V; for the
#' liver, contained within the parenchyma is grade III and beyond it grade
#' IV; for the kidney, contained within Gerota's fascia is grade III and
#' beyond it grade IV (Kozar et al. 2018, via secondary sources; see
#' [grade_aast_vascular()]).
#'
#' The organ mask is dilated by `margin_mm` first, so that a lesion at the
#' capsule, whose voxels partly fall outside a tight organ mask, still
#' counts as inside. For the kidney, pass a mask of the perirenal space
#' (Gerota's fascia) rather than of the kidney if one is available; a
#' kidney mask with a margin is only an approximation of it.
#'
#' @param lesion Lesion mask or label map (each label, or each connected
#'   part when `by = "component"`, is one lesion), e.g. the `mask`
#'   attribute of [detect_extravasation()].
#' @param organ Organ mask on the same grid.
#' @param label Integer or `NULL`. Organ label(s) in a label map.
#' @param margin_mm Numeric. Default the largest voxel dimension.
#' @param min_outside_ml Numeric. Volume outside the dilated organ needed
#'   to call a lesion extending beyond it. Default 0.01 mL (10 mm^3).
#' @param by Character. `"label"` (default) or `"component"`.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per lesion: `lesion`, `volume_ml`,
#'   `inside_ml`, `outside_ml`, `fraction_inside` and `extends_beyond`.
#' @references Kozar RA, Crandall M, Shanmuganathan K, et al. (2018).
#'   Organ injury scaling 2018 update: spleen, liver, and kidney. *Journal
#'   of Trauma and Acute Care Surgery* 85(6):1119-1122.
#'   \doi{10.1097/TA.0000000000002058}
#' @export
#' @examples
#' ves <- vsc_example("spleen", "vessels")
#' inj <- vsc_example("spleen", "mask", phase = "delayed")
#' bleed_containment(inj, ves, label = 4)
bleed_containment <- function(lesion, organ, label = NULL, margin_mm = NULL,
                              min_outside_ml = 0.01,
                              by = c("label", "component"), pixdim = NULL) {
  by <- rlang::arg_match(by)
  les <- resolve_image(lesion, pixdim)
  org <- resolve_paired_image(organ, les, arg = "organ")
  osel <- mask_select(org$data, label)
  if (!any(osel)) {
    cli::cli_abort("{.arg organ} has no voxels with the chosen label.",
                   class = "vascimagR_error_input")
  }
  margin_mm <- margin_mm %||% max(les$pixdim)
  check_number(margin_mm, lower = 0)
  check_number(min_outside_ml, lower = 0)
  osel <- dilate_mm(osel, margin_mm, les$pixdim)
  lab <- les$data
  lab[is.na(lab)] <- 0
  if (by == "component") lab <- label_components(lab != 0, 26L)
  ids <- sort(unique(lab[lab != 0]))
  vox <- voxel_volume_mm3(les) / 1000
  rows <- lapply(ids, function(id) {
    sel <- lab == id
    v <- sum(sel) * vox
    inside <- sum(sel & osel) * vox
    tibble::tibble(lesion = as.integer(id), volume_ml = v, inside_ml = inside,
                   outside_ml = v - inside, fraction_inside = inside / v,
                   extends_beyond = (v - inside) >= min_outside_ml)
  })
  if (!length(rows)) {
    return(tibble::tibble(lesion = integer(), volume_ml = numeric(),
                          inside_ml = numeric(), outside_ml = numeric(),
                          fraction_inside = numeric(),
                          extends_beyond = logical()))
  }
  dplyr::bind_rows(rows)
}

#' Haematoma and Haemoperitoneum Volume
#'
#' `haematoma_volume()` segments a haematoma (pelvic, retroperitoneal,
#' perisplenic, mediastinal) by attenuation within a region and gives its
#' volume by voxel counting and by the ABC/2 ellipsoid estimate.
#' `haemoperitoneum_volume()` measures all free blood in the peritoneal
#' cavity.
#'
#' Blood is taken as voxels with attenuation in `window`: by default 30-70
#' HU, the range of unclotted (about 30-45 HU) and clotted (about 45-70
#' HU) blood quoted by Lubner et al. (2007; secondary source: the original
#' table was not checked). Simple fluid such as ascites or urine is below
#' it, unless mixed with contrast. Voxels of `exclude` (organs, bowel,
#' vessels) are left out; parts smaller than `min_volume_ml` are dropped.
#'
#' For `haematoma_volume()`, `region` restricts the search (e.g. a
#' manually drawn region of the pelvis, or the space around an organ); with
#' `seed` (world coordinates) only the connected part at (or nearest to)
#' the seed is kept. The ABC/2 estimate uses the largest axial section: A
#' its longest caliper width, B the width perpendicular to A, C the
#' craniocaudal extent; volume = A x B x C / 2. A volume above 500 mL of
#' pelvic haematoma signals a high risk of arterial injury, see
#' [pelvic_haematoma_risk()].
#'
#' `haemoperitoneum_volume()` needs a mask of the peritoneal (or
#' abdominal) cavity, e.g. TotalSegmentator's `abdominal_cavity` from the
#' `trunk_cavities` task, and works best with the solid organs and bowel
#' in `exclude`.
#'
#' @param image CT image (`vsc_image`, NIfTI path or array) in HU.
#' @param region,cavity Mask on the grid of `image` restricting the
#'   search.
#' @param seed Numeric vector of length 3 or `NULL` (world mm).
#' @param exclude Optional mask, label map or list of them to exclude.
#' @param window Numeric vector of length 2. Default `c(30, 70)`.
#' @param min_volume_ml Numeric. Smallest part kept. Default 0.5.
#' @param denoise Logical. Apply a 3 x 3 x 3 median filter before
#'   thresholding (default `TRUE`): image noise otherwise drops many blood
#'   voxels out of the narrow window and makes the mask ragged; the median
#'   keeps edges sharp. The reported `mean_hu` is from the original image.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per part (`haematoma_volume()`) or one row
#'   (`haemoperitoneum_volume()`): `volume_ml`, `mean_hu`, `n_components`
#'   (haemoperitoneum) or `component`, `abc2_ml`, `x`, `y`, `z`
#'   (haematoma). Attribute `mask` with the segmented blood.
#' @references Lubner M, Menias C, Rucker C, et al. (2007). Blood in the
#'   belly: CT findings of hemoperitoneum. *RadioGraphics* 27(1):109-125.
#'   \doi{10.1148/rg.271065042}
#'
#'   Blackmore CC, Jurkovich GJ, Linnau KF, Cummings P, Hoffer EK,
#'   Rivara FP (2003). Assessment of volume of hemorrhage and outcome from
#'   pelvic fracture. *Archives of Surgery* 138(5):504-508.
#'   \doi{10.1001/archsurg.138.5.504}
#'
#'   Dreizin D, Zhou Y, Fu S, et al. (2020). A multiscale deep learning
#'   method for quantitative visualization of traumatic hemoperitoneum at
#'   CT: assessment of feasibility and comparison with subjective
#'   categorical estimation. *Radiology: Artificial Intelligence*
#'   2(6):e190220. \doi{10.1148/ryai.2020190220}
#' @export
#' @examples
#' ct <- vsc_example("spleen", phase = "portal")
#' cav <- vsc_example("spleen", "cavity")
#' ves <- vsc_example("spleen", "vessels")
#' hp <- haemoperitoneum_volume(ct, cav, exclude = ves)
#' hp
#' vsc_example_truth("bleeding")
haematoma_volume <- function(image, region = NULL, seed = NULL, exclude = NULL,
                             window = c(30, 70), min_volume_ml = 0.5,
                             denoise = TRUE, pixdim = NULL) {
  img <- resolve_image(image, pixdim)
  check_window(window)
  check_number(min_volume_ml, lower = 0)
  sel <- blood_voxels(img, region, exclude, window, denoise)
  comp <- label_components(sel, 26L)
  vox <- voxel_volume_mm3(img)
  sizes <- tabulate(comp[comp > 0]) * vox / 1000
  keep <- which(sizes >= min_volume_ml)
  if (!is.null(seed) && length(keep)) {
    seed <- as_points(seed)
    ix <- round(world_to_voxel(img, seed))
    d <- dim(sel)
    at <- if (all(ix >= 1 & ix <= d)) comp[ix[1], ix[2], ix[3]] else 0L
    if (at %in% keep) {
      keep <- at
    } else {
      cents <- t(vapply(keep, function(k) {
        w <- voxel_to_world(img, arrayInd(which(comp == k), d))
        colMeans(w)
      }, numeric(3)))
      keep <- keep[which.min(colSums((t(cents) - as.vector(seed))^2))]
    }
  }
  keep <- keep[order(-sizes[keep])]
  out_mask <- array(0L, dim(sel))
  rows <- lapply(seq_along(keep), function(r) {
    idx <- which(comp == keep[r])
    out_mask[idx] <<- r
    w <- voxel_to_world(img, arrayInd(idx, dim(sel)))
    tibble::tibble(component = r, volume_ml = length(idx) * vox / 1000,
                   mean_hu = mean(img$data[idx]),
                   abc2_ml = abc2_volume(img, idx),
                   x = mean(w[, 1]), y = mean(w[, 2]), z = mean(w[, 3]))
  })
  res <- if (length(rows)) dplyr::bind_rows(rows) else
    tibble::tibble(component = integer(), volume_ml = numeric(),
                   mean_hu = numeric(), abc2_ml = numeric(), x = numeric(),
                   y = numeric(), z = numeric())
  attr(res, "mask") <- new_vsc_image(out_mask, img$pixdim, img$affine, NA_character_)
  res
}

#' @rdname haematoma_volume
#' @export
haemoperitoneum_volume <- function(image, cavity, exclude = NULL,
                                   window = c(30, 70), min_volume_ml = 0.5,
                                   denoise = TRUE, pixdim = NULL) {
  img <- resolve_image(image, pixdim)
  if (missing(cavity) || is.null(cavity)) {
    cli::cli_abort("{.arg cavity} (a mask of the peritoneal cavity) is needed.",
                   class = "vascimagR_error_input")
  }
  check_window(window)
  check_number(min_volume_ml, lower = 0)
  sel <- blood_voxels(img, cavity, exclude, window, denoise)
  comp <- label_components(sel, 26L)
  vox <- voxel_volume_mm3(img)
  sizes <- tabulate(comp[comp > 0]) * vox / 1000
  keep <- which(sizes >= min_volume_ml)
  final <- comp %in% keep
  dim(final) <- dim(sel)
  res <- tibble::tibble(volume_ml = sum(final) * vox / 1000,
                        mean_hu = if (any(final)) mean(img$data[final]) else NA_real_,
                        n_components = length(keep))
  attr(res, "mask") <- new_vsc_image(array(as.integer(final), dim(sel)),
                                     img$pixdim, img$affine, NA_character_)
  res
}

#' Locate the Sentinel Clot
#'
#' The sentinel clot is the collection of clotted blood with the highest
#' attenuation, next to the bleeding organ; it points to the source of a
#' haemoperitoneum (Orwig and Federle 1989: 84 % sensitive in their
#' series). `sentinel_clot()` splits the blood mask into clot (local mean
#' attenuation of at least `clot_hu`; 45 HU is the lower end of clotted
#' blood quoted by Lubner et al. 2007, secondary source) and unclotted
#' blood, ranks the clot collections by their mean attenuation and names
#' the nearest organ of `organs` for each.
#'
#' To suppress noise, the image is median filtered (3 x 3 x 3 voxels) and
#' then averaged over a 3 x 3 x 3 neighbourhood within the blood mask; the
#' reported `mean_hu` is from the original image.
#'
#' @param image CT image (`vsc_image`, NIfTI path or array) in HU.
#' @param blood Blood mask on the grid of `image`, e.g. the `mask`
#'   attribute of [haemoperitoneum_volume()].
#' @param organs Optional organ label map on the same grid.
#' @param organ_labels Tibble with `label` and `name` for `organs`.
#'   Default `vsc_labels("phantom")`.
#' @param clot_hu Numeric. Default 45.
#' @param min_volume_ml Numeric. Smallest clot collection. Default 0.5.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return Tibble with one row per clot collection, highest mean
#'   attenuation first (the first row is the sentinel clot):
#'   `rank`, `volume_ml`, `mean_hu`, `x`, `y`, `z`, `nearest_organ`,
#'   `distance_mm` (from the clot's nearest voxel to the organ).
#' @references Orwig D, Federle MP (1989). Localized clotted blood as
#'   evidence of visceral trauma on CT: the sentinel clot sign. *American
#'   Journal of Roentgenology* 153(4):747-749.
#'   \doi{10.2214/ajr.153.4.747}
#'
#'   Lubner M, Menias C, Rucker C, et al. (2007). Blood in the belly: CT
#'   findings of hemoperitoneum. *RadioGraphics* 27(1):109-125.
#'   \doi{10.1148/rg.271065042}
#' @export
#' @examples
#' ct <- vsc_example("spleen", phase = "portal")
#' cav <- vsc_example("spleen", "cavity")
#' ves <- vsc_example("spleen", "vessels")
#' hp <- haemoperitoneum_volume(ct, cav, exclude = ves)
#' sentinel_clot(ct, attr(hp, "mask"), organs = ves)
sentinel_clot <- function(image, blood, organs = NULL,
                          organ_labels = vsc_labels("phantom"),
                          clot_hu = 45, min_volume_ml = 0.5, pixdim = NULL) {
  img <- resolve_image(image, pixdim)
  bl <- resolve_paired_image(blood, img, arg = "blood")
  check_number(clot_hu)
  check_number(min_volume_ml, lower = 0)
  sel <- mask_select(bl$data)
  hu <- mmand::medianFilter(array(as.numeric(img$data), dim(img$data)),
                            mmand::shapeKernel(c(3, 3, 3), type = "box"))
  dim(hu) <- dim(sel)
  hu[!sel | is.na(hu)] <- 0
  num <- box_sum(hu)
  den <- box_sum(array(as.numeric(sel), dim(sel)))
  local <- ifelse(den > 0, num / den, NA_real_)
  clot <- sel & !is.na(local) & local >= clot_hu
  dim(clot) <- dim(sel)
  comp <- label_components(clot, 26L)
  vox <- voxel_volume_mm3(img)
  sizes <- tabulate(comp[comp > 0]) * vox / 1000
  keep <- which(sizes >= min_volume_ml)
  org <- NULL
  if (!is.null(organs)) {
    org <- resolve_paired_image(organs, img, arg = "organs")
    check_labels(organ_labels)
  }
  rows <- lapply(keep, function(k) {
    idx <- which(comp == k)
    w <- voxel_to_world(img, arrayInd(idx, dim(sel)))
    near <- NA_character_
    dist <- NA_real_
    if (!is.null(org)) {
      labs <- sort(unique(org$data[org$data != 0 & !is.na(org$data)]))
      dd <- vapply(labs, function(l) {
        ow <- voxel_to_world(img, arrayInd(which(org$data == l), dim(sel)))
        min(RANN::nn2(ow, w, k = 1)$nn.dists)
      }, numeric(1))
      if (length(dd)) {
        j <- which.min(dd)
        near <- as.character(organ_labels$name[match(labs[j], organ_labels$label)])
        if (is.na(near)) near <- as.character(labs[j])
        dist <- dd[j]
      }
    }
    tibble::tibble(volume_ml = length(idx) * vox / 1000,
                   mean_hu = mean(img$data[idx]),
                   x = mean(w[, 1]), y = mean(w[, 2]), z = mean(w[, 3]),
                   nearest_organ = near, distance_mm = dist)
  })
  res <- if (length(rows)) dplyr::bind_rows(rows) else
    tibble::tibble(volume_ml = numeric(), mean_hu = numeric(), x = numeric(),
                   y = numeric(), z = numeric(), nearest_organ = character(),
                   distance_mm = numeric())
  res <- res[order(-res$mean_hu), ]
  tibble::tibble(rank = seq_len(nrow(res)), res)
}

# Internal ------------------------------------------------------------------

check_window <- function(window, call = rlang::caller_env()) {
  if (!is.numeric(window) || length(window) != 2L || any(!is.finite(window)) ||
        window[1] >= window[2]) {
    cli::cli_abort("{.arg window} must be two increasing HU values.",
                   class = "vascimagR_error_input", call = call)
  }
  invisible(window)
}

# Union of optional masks (a mask or a list of masks) as logical array.
union_masks <- function(x, ref, arg) {
  if (is.null(x)) return(array(FALSE, dim(ref$data)))
  if (is.list(x) && !inherits(x, "vsc_image")) {
    out <- array(FALSE, dim(ref$data))
    for (m in x) out <- out | union_masks(m, ref, arg)
    return(out)
  }
  m <- resolve_paired_image(x, ref, arg = arg)
  mask_select(m$data)
}

blood_voxels <- function(img, region, exclude, window, denoise = TRUE) {
  hu <- img$data
  if (denoise) {
    k <- mmand::shapeKernel(c(3, 3, 3), type = "box")
    hu <- mmand::medianFilter(array(as.numeric(hu), dim(hu)), k)
    dim(hu) <- dim(img$data)
  }
  sel <- !is.na(hu) & hu >= window[1] & hu <= window[2]
  if (!is.null(region)) sel <- sel & union_masks(region, img, "region")
  if (!is.null(exclude)) sel <- sel & !union_masks(exclude, img, "exclude")
  dim(sel) <- dim(hu)
  sel
}

extravasation_candidates <- function(img, exclude, search, organs, window,
                                     aorta_hu, relative, organ_excess_hu,
                                     bone_hu, bone_margin_mm,
                                     exclude_margin_mm) {
  hu <- img$data
  lower <- window[1]
  if (!is.null(aorta_hu) && !is.null(relative)) {
    lower <- max(lower, relative * aorta_hu)
  }
  cand <- !is.na(hu) & hu >= lower & hu <= window[2]
  dim(cand) <- dim(hu)
  if (!is.null(exclude)) {
    ex <- union_masks(exclude, img, "exclude")
    cand <- cand & !dilate_mm(ex, exclude_margin_mm, img$pixdim)
  }
  bone <- !is.na(hu) & hu > bone_hu
  dim(bone) <- dim(hu)
  if (any(bone)) {
    bone <- fill_holes_axial(bone)
    cand <- cand & !dilate_mm(bone, bone_margin_mm, img$pixdim)
  }
  if (!is.null(search)) cand <- cand & union_masks(search, img, "search")
  organ_map <- NULL
  if (!is.null(organs)) {
    org <- resolve_paired_image(organs, img, arg = "organs")
    organ_map <- org$data
    organ_map[is.na(organ_map)] <- 0
    for (l in sort(unique(organ_map[organ_map != 0]))) {
      inl <- organ_map == l
      med <- stats::median(hu[inl], na.rm = TRUE)
      cand <- cand & !(inl & hu < med + organ_excess_hu)
    }
  }
  list(cand = cand, organ_map = organ_map)
}

# Fill the holes of a binary mask in each axial slice (cancellous bone
# inside cortical bone), on the bounding box of the mask.
fill_holes_axial <- function(sel) {
  d <- dim(sel)
  w <- which(sel, arr.ind = TRUE)
  r <- apply(w, 2, range)
  out <- sel
  for (k in seq(r[1, 3], r[2, 3])) {
    i <- seq(max(1, r[1, 1] - 1), min(d[1], r[2, 1] + 1))
    j <- seq(max(1, r[1, 2] - 1), min(d[2], r[2, 2] + 1))
    sl <- sel[i, j, k]
    if (!any(sl)) next
    bg <- label_components(array(!sl, c(length(i), length(j), 1L)), 6L)[, , 1]
    edge <- unique(c(bg[1, ], bg[nrow(bg), ], bg[, 1], bg[, ncol(bg)]))
    hole <- bg > 0 & !(bg %in% edge)
    dim(hole) <- dim(sl)
    out[i, j, k] <- sl | hole
  }
  out
}

# 3 x 3 x 3 box sum (zero padded).
box_sum <- function(a) {
  d <- dim(a)
  shift_sum <- function(x, axis) {
    out <- x
    n <- d[axis]
    if (n < 2L) return(out)
    idx_lo <- seq_len(n - 1L)
    idx_hi <- seq_len(n)[-1]
    if (axis == 1L) {
      out[idx_hi, , ] <- out[idx_hi, , , drop = FALSE] + x[idx_lo, , , drop = FALSE]
      out[idx_lo, , ] <- out[idx_lo, , , drop = FALSE] + x[idx_hi, , , drop = FALSE]
    } else if (axis == 2L) {
      out[, idx_hi, ] <- out[, idx_hi, , drop = FALSE] + x[, idx_lo, , drop = FALSE]
      out[, idx_lo, ] <- out[, idx_lo, , drop = FALSE] + x[, idx_hi, , drop = FALSE]
    } else {
      out[, , idx_hi] <- out[, , idx_hi, drop = FALSE] + x[, , idx_lo, drop = FALSE]
      out[, , idx_lo] <- out[, , idx_lo, drop = FALSE] + x[, , idx_hi, drop = FALSE]
    }
    out
  }
  shift_sum(shift_sum(shift_sum(a, 1L), 2L), 3L)
}

# Measures of the largest axial section of a set of voxels.
section_measures <- function(img, idx) {
  na <- list(axial_area_mm2 = NA_real_, axial_perimeter_mm = NA_real_,
             max_length_mm = NA_real_, min_length_mm = NA_real_,
             slices = 0L, k = NA_integer_)
  if (!length(idx)) return(na)
  d <- dim(img$data)
  ijk <- arrayInd(idx, d)
  ks <- table(ijk[, 3])
  k <- as.integer(names(ks)[which.max(ks)])
  sl <- ijk[ijk[, 3] == k, 1:2, drop = FALSE]
  px <- img$pixdim
  area <- nrow(sl) * px[1] * px[2]
  # perimeter: exposed pixel edges
  key <- paste(sl[, 1], sl[, 2])
  edges_x <- sum(!paste(sl[, 1] + 1, sl[, 2]) %in% key) +
    sum(!paste(sl[, 1] - 1, sl[, 2]) %in% key)
  edges_y <- sum(!paste(sl[, 1], sl[, 2] + 1) %in% key) +
    sum(!paste(sl[, 1], sl[, 2] - 1) %in% key)
  perim <- edges_x * px[2] + edges_y * px[1]
  pts <- cbind(sl[, 1] * px[1], sl[, 2] * px[2])
  th <- seq(0, pi, length.out = 37)[-37]
  w <- vapply(th, function(a) {
    pr <- pts[, 1] * cos(a) + pts[, 2] * sin(a)
    diff(range(pr)) + abs(px[1] * cos(a)) + abs(px[2] * sin(a))
  }, numeric(1))
  list(axial_area_mm2 = area, axial_perimeter_mm = perim,
       max_length_mm = max(w), min_length_mm = min(w),
       slices = length(ks), k = k, angle = th[which.max(w)],
       width_perp = w[((which.max(w) - 1 + 18) %% 36) + 1])
}

abc2_volume <- function(img, idx) {
  s <- section_measures(img, idx)
  if (!is.finite(s$max_length_mm)) return(NA_real_)
  ks <- range(arrayInd(idx, dim(img$data))[, 3])
  c_mm <- (diff(ks) + 1) * img$pixdim[3]
  s$max_length_mm * s$width_perp * c_mm / 2 / 1000
}

lesion_row <- function(img, idx, organ_map = NULL, component = 1L) {
  w <- voxel_to_world(img, arrayInd(idx, dim(img$data)))
  s <- section_measures(img, idx)
  org <- NA_integer_
  if (!is.null(organ_map)) {
    o <- organ_map[idx]
    o <- o[o != 0]
    if (length(o) && length(o) >= length(idx) / 2) {
      org <- as.integer(names(which.max(table(o))))
    }
  }
  tibble::tibble(component = as.integer(component),
                 volume_ml = length(idx) * voxel_volume_mm3(img) / 1000,
                 mean_hu = mean(img$data[idx]), max_hu = max(img$data[idx]),
                 organ = org, x = mean(w[, 1]), y = mean(w[, 2]),
                 z = mean(w[, 3]), axial_area_mm2 = s$axial_area_mm2,
                 axial_perimeter_mm = s$axial_perimeter_mm,
                 max_length_mm = s$max_length_mm,
                 min_length_mm = s$min_length_mm)
}

empty_lesion_table <- function() {
  tibble::tibble(component = integer(), volume_ml = numeric(),
                 mean_hu = numeric(), max_hu = numeric(), organ = integer(),
                 x = numeric(), y = numeric(), z = numeric(),
                 axial_area_mm2 = numeric(), axial_perimeter_mm = numeric(),
                 max_length_mm = numeric(), min_length_mm = numeric())
}
