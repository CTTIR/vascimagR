#' Label Schemes
#'
#' Label values and names used by `vascimagR`.
#'
#' - `"vascimagR"`: vascular injury and bleeding classes of the example
#'   phantoms and of manual segmentations made for the package. 1 PSA
#'   (pseudoaneurysm or other contained vascular injury, e.g. an
#'   arteriovenous fistula), 2 flap (intimal flap or intraluminal
#'   thrombus), 3 IMH (intramural haematoma), 4 AE (active extravasation of
#'   contrast), 5 haematoma (organ, retroperitoneal, pelvic or periaortic
#'   haematoma), 6 HP (haemoperitoneum, free intraperitoneal blood), 7 clot
#'   (sentinel clot).
#' - `"phantom"`: structures of the synthetic phantoms ([vsc_example()]):
#'   1 aorta, 2 carotid artery, 3 portal and splenic vein, 4 spleen,
#'   5 liver, 6 left kidney, 7 vertebra, 8 straight tube, 9 curved tube.
#' - `"anatomy"`: the vessels and landmarks of the real anatomy example
#'   ([vsc_example()] `"vessel_anatomy"`), built from TotalSegmentator
#'   masks; column `source` names the masks each label is built from,
#'   `group` the structure group and `colour` a display colour.
#'
#' Segmentations from other tools use their own values: pass a matching
#' tibble with columns `label` and `name` instead.
#'
#' @param scheme Character. `"vascimagR"` (default), `"phantom"` or
#'   `"anatomy"`.
#' @return Tibble with `label` (integer), `name` (short name) and
#'   `description` (`"anatomy"` also `group`, `colour` and `source`).
#' @export
#' @examples
#' vsc_labels()
#' vsc_labels("phantom")
#' vsc_labels("anatomy")
vsc_labels <- function(scheme = c("vascimagR", "phantom", "anatomy")) {
  scheme <- rlang::arg_match(scheme)
  switch(scheme,
    vascimagR = tibble::tibble(
      label = 1:7,
      name = c("PSA", "flap", "IMH", "AE", "haematoma", "HP", "clot"),
      description = c(
        "Pseudoaneurysm or other contained vascular injury",
        "Intimal flap or intraluminal thrombus",
        "Intramural haematoma",
        "Active extravasation of contrast",
        "Haematoma (organ, retroperitoneal, pelvic or periaortic)",
        "Haemoperitoneum (free intraperitoneal blood)",
        "Sentinel clot"
      )
    ),
    phantom = tibble::tibble(
      label = 1:9,
      name = c("aorta", "carotid", "portal vein", "spleen", "liver",
               "kidney L", "vertebra", "straight tube", "curved tube"),
      description = c("Aorta (lumen)", "Carotid artery (lumen)",
                      "Portal and splenic vein (lumen)", "Spleen", "Liver",
                      "Left kidney", "Vertebra",
                      "Straight test tube of known radius",
                      "Curved test tube of known radius")
    ),
    anatomy = anatomy_labels()
  )
}

#' Lesion Volumes from a Label Map
#'
#' Counts the voxels of each lesion class and converts them to millilitres
#' with the voxel volume of the image (the determinant of its voxel-to-world
#' matrix, so anisotropic and oblique voxels are handled). For each class it
#' also reports the number of separate lesions (connected components) and
#' the volume of the largest one.
#'
#' Every class of `labels` appears in the result, with volume 0 if it is
#' absent. Values in the mask that are not in `labels` are reported with a
#' message and `name = NA`.
#'
#' @param mask A label map: a `vsc_image`, a NIfTI path, or an integer array
#'   (then `pixdim` is needed). 0 is background.
#' @param labels Tibble with columns `label` and `name`, e.g. from
#'   [vsc_labels()]. Default `vsc_labels("vascimagR")`.
#' @param pixdim Numeric vector of length 3 (mm). Only for a plain array.
#' @param min_voxels Integer. Components smaller than this are not counted
#'   as lesions (their voxels still count towards the volume). Default 1.
#' @param connectivity Integer. 26 (default), 18 or 6; see
#'   [label_components()].
#' @param components Logical. Count connected components (default `TRUE`).
#'   Set `FALSE` for fast volume-only cohort analysis; component columns
#'   are then `NA`, while voxel counts and volumes remain exact.
#' @return Tibble with one row per class: `label`, `name`, `n_voxels`,
#'   `volume_ml`, `n_components` and `largest_ml`.
#' @export
#' @examples
#' mask <- array(0L, c(40, 40, 10))
#' mask[5:14, 5:14, 2:6] <- 5L   # one haematoma
#' mask[25:30, 25:30, 2:3] <- 4L # two foci of active extravasation
#' mask[25:30, 25:30, 8:9] <- 4L
#' lesion_volumes(mask, pixdim = c(0.5, 0.5, 5))
lesion_volumes <- function(mask, labels = vsc_labels("vascimagR"),
                           pixdim = NULL, min_voxels = 1L,
                           connectivity = 26L, components = TRUE) {
  img <- resolve_image(mask, pixdim)
  check_labels(labels)
  check_label_map(img$data, "mask")
  if (!is.logical(components) || length(components) != 1L || is.na(components) ||
      !is.numeric(min_voxels) || length(min_voxels) != 1L ||
      !is.finite(min_voxels) || min_voxels < 1 || min_voxels != floor(min_voxels)) {
    cli::cli_abort("Use one logical {.arg components} and a positive integer {.arg min_voxels}.",
                   class = "vascimagR_error_input")
  }
  data <- img$data
  voxel_ml <- voxel_volume_mm3(img) / 1000

  counts <- NULL
  if (!components) {
    largest_label <- max(0, data, na.rm = TRUE)
    # Bounded label IDs permit one native counting pass. Sparse large IDs
    # retain the general path instead of allocating an enormous histogram.
    if (largest_label <= 1000000) counts <- tabulate(data, nbins = largest_label)
  }
  present <- if (!is.null(counts)) which(counts > 0) else
    sort(unique(as.vector(data[!is.na(data) & data != 0])))
  if (any(present != round(present))) {
    cli::cli_abort(c(
      "The mask holds non-integer values ({.val {utils::head(present[present != round(present)], 3)}}).",
      "i" = "Masks must hold whole-number labels; resample masks with nearest-neighbour interpolation."
    ), class = "vascimagR_error_input")
  }
  extra <- setdiff(present, labels$label)
  if (length(extra) > 0) {
    cli::cli_inform(
      "Mask values not in {.arg labels}: {.val {extra}}.",
      class = "vascimagR_message_labels"
    )
  }
  all_labels <- c(labels$label, extra)
  names_all <- c(as.character(labels$name), rep(NA_character_, length(extra)))

  rows <- lapply(seq_along(all_labels), function(i) {
    if (!is.null(counts)) {
      n <- if (all_labels[i] <= length(counts)) counts[all_labels[i]] else 0L
      return(list(n = n, comp = NA_integer_, largest = NA_real_))
    }
    in_label <- !is.na(data) & data == all_labels[i]
    n <- sum(in_label)
    if (!components) return(list(n = n, comp = NA_integer_, largest = NA_real_))
    if (n == 0L) {
      return(list(n = 0L, comp = 0L, largest = 0))
    }
    comp <- label_components(in_label, connectivity = connectivity)
    sizes <- tabulate(comp[comp > 0])
    sizes <- sizes[sizes >= min_voxels]
    list(n = n, comp = length(sizes),
         largest = if (length(sizes)) max(sizes) * voxel_ml else 0)
  })

  tibble::tibble(
    label = as.integer(all_labels),
    name = names_all,
    n_voxels = vapply(rows, function(r) as.integer(r$n), integer(1)),
    volume_ml = vapply(rows, function(r) r$n * voxel_ml, numeric(1)),
    n_components = vapply(rows, function(r) as.integer(r$comp), integer(1)),
    largest_ml = vapply(rows, function(r) r$largest, numeric(1))
  )
}

#' Label Connected Components
#'
#' Finds the separate objects (connected components) of a binary 3D mask,
#' e.g. to count fracture sites or separate air collections.
#'
#' @param x Logical or numeric array (non-zero = foreground), 2D or 3D.
#' @param connectivity Integer. Voxels touching by a face (6), a face or an
#'   edge (18), or a face, edge or corner (26, the default).
#' @return Integer array of the same dimensions: 0 for background, 1, 2, ...
#'   for the components, numbered by their first voxel in array order.
#' @export
#' @examples
#' x <- array(FALSE, c(5, 5, 1))
#' x[1:2, 1:2, 1] <- TRUE
#' x[4:5, 4:5, 1] <- TRUE
#' label_components(x)[, , 1]
#' max(label_components(x))
label_components <- function(x, connectivity = 26L) {
  if (length(connectivity) != 1L || is.na(connectivity) || !connectivity %in% c(6L, 18L, 26L)) {
    cli::cli_abort("{.arg connectivity} must be 6, 18 or 26.",
                   class = "vascimagR_error_input")
  }
  d <- dim(x)
  if (is.null(d) || !length(d) %in% 2:3 ||
      !(is.numeric(x) || is.logical(x)) || any(!is.finite(x) & !is.na(x))) {
    cli::cli_abort("{.arg x} must be an array.", class = "vascimagR_error_input")
  }
  if (length(d) == 2L) d <- c(d, 1L)
  fg <- as.vector(x != 0 & !is.na(x))
  out <- array(0L, dim(x))
  lin <- which(fg)
  n <- length(lin)
  if (n == 0L) {
    return(out)
  }
  ijk <- arrayInd(lin, d)

  # Forward half of the neighbourhood: every edge is listed once.
  off <- as.matrix(expand.grid(di = -1:1, dj = -1:1, dk = -1:1))
  dist <- rowSums(abs(off))
  keep <- switch(as.character(connectivity),
                 "6" = dist == 1, "18" = dist %in% 1:2, "26" = dist >= 1)
  off <- off[keep, , drop = FALSE]
  forward <- off[, 3] > 0 | (off[, 3] == 0 & off[, 2] > 0) |
    (off[, 3] == 0 & off[, 2] == 0 & off[, 1] > 0)
  off <- off[forward, , drop = FALSE]

  from <- integer(0)
  to <- integer(0)
  for (r in seq_len(nrow(off))) {
    nb <- sweep(ijk, 2, off[r, ], `+`)
    ok <- nb[, 1] >= 1 & nb[, 1] <= d[1] & nb[, 2] >= 1 & nb[, 2] <= d[2] &
      nb[, 3] >= 1 & nb[, 3] <= d[3]
    nb_lin <- nb[ok, 1] + (nb[ok, 2] - 1) * d[1] + (nb[ok, 3] - 1) * d[1] * d[2]
    pos <- match(nb_lin, lin)
    hit <- !is.na(pos)
    from <- c(from, which(ok)[hit])
    to <- c(to, pos[hit])
  }

  comp <- union_find(n, from, to)
  out[lin] <- match(comp, unique(comp))
  out
}

# Component representative (smallest index) for n nodes and edge lists,
# by repeated min-label propagation with pointer jumping.
union_find <- function(n, from, to) {
  lab <- seq_len(n)
  if (length(from) == 0L) {
    return(lab)
  }
  repeat {
    m <- pmin(lab[from], lab[to])
    pos <- c(lab[from], lab[to])
    val <- c(m, m)
    o <- order(pos, val)
    first <- !duplicated(pos[o])
    root_min <- val[o][first]
    roots <- pos[o][first]
    new <- lab
    new[roots] <- pmin(new[roots], root_min)
    new <- new[new]
    while (!identical(new, new[new])) new <- new[new]
    if (identical(new, lab)) break
    lab <- new
  }
  lab
}

# Volume of one voxel in mm^3 from the voxel-to-world matrix.
voxel_volume_mm3 <- function(img) {
  abs(det(img$affine[1:3, 1:3]))
}

check_labels <- function(labels, call = rlang::caller_env()) {
  if (!is.data.frame(labels) || !all(c("label", "name") %in% names(labels))) {
    cli::cli_abort(
      "{.arg labels} must be a data frame with columns {.field label} and {.field name}.",
      class = "vascimagR_error_input", call = call
    )
  }
  if (!is.numeric(labels$label) || anyNA(labels$label) ||
      any(!is.finite(labels$label) | labels$label <= 0 | labels$label != floor(labels$label)) ||
      anyDuplicated(labels$label) || anyNA(labels$name) || any(!nzchar(as.character(labels$name)))) {
    cli::cli_abort("{.arg labels} needs distinct positive integer labels and nonempty names.",
                   class = "vascimagR_error_input", call = call)
  }
  invisible(labels)
}

anatomy_labels <- function() {
  tibble::tibble(
    label = 1:14,
    name = c("aorta", "brachiocephalic trunk", "subclavian R",
             "subclavian L", "common carotid R", "common carotid L",
             "common iliac artery R", "common iliac artery L", "IVC",
             "portal vein", "heart", "kidney R", "kidney L", "spine"),
    description = c("Aorta", "Brachiocephalic trunk",
                    "Right subclavian artery", "Left subclavian artery",
                    "Right common carotid artery",
                    "Left common carotid artery",
                    "Right common iliac artery", "Left common iliac artery",
                    "Inferior vena cava", "Portal and splenic vein", "Heart",
                    "Right kidney", "Left kidney", "Vertebrae"),
    group = c(rep("artery", 8), rep("vein", 2), "heart", "kidney", "kidney",
              "spine"),
    colour = c("#C8463C", "#D9604A", "#E07A5F", "#E07A5F", "#E8927C",
               "#E8927C", "#D9604A", "#D9604A", "#4A6FA5", "#6C8EBF",
               "#B03A48", "#C9A27E", "#C9A27E", "#E6DAC0"),
    source = c("aorta", "brachiocephalic_trunk", "subclavian_artery_right",
               "subclavian_artery_left", "common_carotid_artery_right",
               "common_carotid_artery_left", "iliac_artery_right",
               "iliac_artery_left", "inferior_vena_cava",
               "portal_vein_and_splenic_vein", "heart", "kidney_right",
               "kidney_left", "vertebrae_*")
  )
}
