#' Read a DICOM CT Series or a DICOM Segmentation in R
#'
#' Pure-R readers for DICOM images, so that CT angiography and multiphase
#' CT can be analysed without dcm2niix or Python.
#'
#' - `dicom_series_table()` lists the series in a folder tree, one row per
#'   series, reading only the start of each file (the header before the
#'   pixel data).
#' - `read_dicom_series()` reads the slices of one series into a
#'   `vsc_image` in Hounsfield units (rescale slope and intercept applied
#'   per slice). Slices are sorted by their position along the slice
#'   normal; the voxel-to-world matrix is built from the image position,
#'   orientation and pixel spacing and turned from the DICOM patient
#'   coordinates (LPS) into RAS, as for NIfTI. The slice step is taken from
#'   the first to the last position, so a gantry tilt stays a shear of the
#'   affine (see [read_image()]).
#' - `read_dicom_seg()` reads a DICOM Segmentation object (binary or
#'   fractional) onto the grid of the image it was drawn on, as a label map
#'   whose values are the segment numbers.
#'
#' Supported transfer syntaxes: implicit and explicit VR little endian
#' (uncompressed) and RLE Lossless. JPEG, JPEG-LS, JPEG 2000 and deflated
#' files give an error; convert them with [convert_dcm2niix()] and read
#' the NIfTI with [read_image()]. Single-frame images with one sample per
#' pixel (CT, MR) are read; enhanced multi-frame CT is not supported.
#'
#' In `read_dicom_seg()` each frame is placed on the reference slice whose
#' position along the slice normal is nearest; a frame further than half a
#' slice from every slice, or with an orientation or in-plane position
#' other than the reference's, gives an error. Where segments overlap the
#' later segment wins and a message reports the number of voxels. A
#' fractional segmentation is thresholded at half its maximum value.
#'
#' @param dir Character. Folder searched recursively for DICOM files.
#' @param path Character. A folder (searched recursively) or a vector of
#'   DICOM file paths.
#' @param series_uid Character or `NULL`. The SeriesInstanceUID to read
#'   when `path` holds several series.
#' @param acquisition Integer or `NULL`. The AcquisitionNumber to read when
#'   the series holds several acquisitions of the same slices (e.g. two
#'   contrast phases stored in one series).
#' @param spacing_tolerance Numeric. Largest allowed deviation of a slice
#'   step from the median step, as a fraction of it. Default 0.01. Series
#'   with gaps or overlapping acquisitions give an error.
#' @param file Character. Path to a DICOM Segmentation file.
#' @param reference A `vsc_image` read with `read_dicom_series()` from the
#'   series the segmentation refers to.
#' @param match Character. How frames are placed: `"position"` (default)
#'   on the reference slice at the frame's position; `"source"` only frames
#'   derived from an image of `reference` (by the referenced SOP instance
#'   UID of each frame), placed by position. Use `"source"` when a series
#'   holds several acquisitions and the segmentation was drawn on images of
#'   more than one of them; frames of the other acquisitions then count as
#'   outside.
#' @param outside Character. What to do with segmentation frames that hold
#'   foreground but lie off the slices of `reference`: `"error"` (default)
#'   or `"drop"` (with a warning). Empty frames off the grid are ignored.
#' @return `dicom_series_table()`: tibble with `series_uid`, `study_uid`,
#'   `patient_id`, `modality`, `series_number`, `description`,
#'   `series_time`, `contrast` (ContrastBolusAgent), `n_files`,
#'   `n_acquisitions` (distinct AcquisitionNumber values), `acquisitions`
#'   (those values, comma-separated) and `folder`.
#'
#'   `read_dicom_series()`: a `vsc_image` with attribute `"series"` (a
#'   one-row tibble with `series_uid`, `description`, `series_time`,
#'   `contrast`, `n_slices`, `slice_spacing`, `acquisition` and
#'   `transfer_syntax`) and attribute `"slices"` (one row per slice:
#'   `slice`, `sop_uid`, `instance`, `acquisition`, `acquisition_time`
#'   (AcquisitionTime as stored, `HHMMSS.FFFFFF`), `position_mm` along the
#'   slice normal).
#'
#'   `read_dicom_seg()`: a label-map `vsc_image` on the grid of
#'   `reference` with attribute `"segments"`, a tibble with `segment`,
#'   `label` (value in the map), `name` (SegmentLabel), `description`,
#'   `property` (segmented property type), `algorithm_type` and `n_voxels`,
#'   and attribute `"referenced_series"`.
#' @seealso [read_dicom_header()], [convert_dcm2niix()], [read_image()]
#' @name read_dicom_series
#' @examples
#' f <- system.file("extdata", "dicom", "VSC001", "ses-01", "IM0001.dcm",
#'                  package = "vascimagR")
#' dicom_series_table(dirname(f))
#' \dontrun{
#' tab <- dicom_series_table("ct_study")
#' ct <- read_dicom_series("ct_study", series_uid = tab$series_uid[1])
#' seg <- read_dicom_seg("ct_study/seg.dcm", reference = ct)
#' attr(seg, "segments")
#' }
NULL

#' @rdname read_dicom_series
#' @export
dicom_series_table <- function(dir) {
  check_string(dir)
  if (!dir.exists(dir)) {
    cli::cli_abort("Folder not found: {.path {dir}}",
                   class = "vascimagR_error_input")
  }
  files <- list.files(dir, recursive = TRUE, full.names = TRUE)
  rows <- lapply(files, function(f) {
    p <- tryCatch(dicom_parse_head(f), error = function(e) NULL)
    if (is.null(p)) return(NULL)
    g <- function(tag) dicom_get(p, tag)
    data.frame(series_uid = g("(0020,000E)"), study_uid = g("(0020,000D)"),
               patient_id = g("(0010,0020)"), modality = g("(0008,0060)"),
               series_number = g("(0020,0011)"),
               description = g("(0008,103E)"), series_time = g("(0008,0031)"),
               contrast = g("(0018,0010)"),
               acquisition = g("(0020,0012)"), file = f,
               stringsAsFactors = FALSE)
  })
  rows <- do.call(rbind, rows[!vapply(rows, is.null, logical(1))])
  empty <- tibble::tibble(series_uid = character(), study_uid = character(),
                          patient_id = character(), modality = character(),
                          series_number = integer(), description = character(),
                          series_time = character(), contrast = character(),
                          n_files = integer(), n_acquisitions = integer(),
                          acquisitions = character(), folder = character())
  if (is.null(rows) || !nrow(rows)) return(empty)
  rows$series_uid[is.na(rows$series_uid)] <- ""
  out <- lapply(split(rows, rows$series_uid), function(s) {
    tibble::tibble(
      series_uid = s$series_uid[1], study_uid = s$study_uid[1],
      patient_id = s$patient_id[1], modality = s$modality[1],
      series_number = suppressWarnings(as.integer(s$series_number[1])),
      description = s$description[1], series_time = s$series_time[1],
      contrast = s$contrast[1], n_files = nrow(s),
      n_acquisitions = length(unique(stats::na.omit(s$acquisition))),
      acquisitions = paste(sort(unique(suppressWarnings(
        as.integer(stats::na.omit(s$acquisition))))), collapse = ","),
      folder = common_dir(s$file)
    )
  })
  out <- do.call(rbind, out)
  out[order(out$patient_id, out$study_uid, out$series_number,
            out$series_uid), ]
}

#' @rdname read_dicom_series
#' @export
read_dicom_series <- function(path, series_uid = NULL, acquisition = NULL,
                              spacing_tolerance = 0.01) {
  if (!is.character(path) || !length(path) || anyNA(path)) {
    cli::cli_abort("{.arg path} must be a folder or DICOM file paths.",
                   class = "vascimagR_error_input")
  }
  if (!is.numeric(spacing_tolerance) || length(spacing_tolerance) != 1L ||
      !is.finite(spacing_tolerance) || spacing_tolerance < 0) {
    cli::cli_abort("{.arg spacing_tolerance} must be one number >= 0.",
                   class = "vascimagR_error_input")
  }
  files <- if (length(path) == 1L && dir.exists(path)) {
    list.files(path, recursive = TRUE, full.names = TRUE)
  } else {
    path
  }
  missing <- !file.exists(files)
  if (any(missing)) {
    cli::cli_abort("File not found: {.path {files[missing][1]}}",
                   class = "vascimagR_error_input")
  }
  heads <- lapply(files, function(f) tryCatch(dicom_parse_head(f),
                                              error = function(e) NULL))
  ok <- !vapply(heads, is.null, logical(1))
  files <- files[ok]
  heads <- heads[ok]
  if (!length(files)) {
    cli::cli_abort("No readable DICOM file in {.arg path}.",
                   class = "vascimagR_error_dicom")
  }
  uids <- vapply(heads, dicom_get, character(1), tag = "(0020,000E)")
  has_pixels <- vapply(heads, function(p) p$has_pixels, logical(1))
  modality <- vapply(heads, dicom_get, character(1), tag = "(0008,0060)")
  image <- has_pixels & !modality %in% c("SEG", "RTSTRUCT", "SR", "PR")
  if (!is.null(series_uid)) {
    check_string(series_uid)
    sel <- image & uids %in% series_uid
    if (!any(sel)) {
      cli::cli_abort("No image of series {.val {series_uid}} in {.arg path}.",
                     class = "vascimagR_error_input")
    }
  } else {
    found <- unique(uids[image])
    if (length(found) != 1L) {
      cli::cli_abort(c(
        "{.arg path} holds {length(found)} image series.",
        "i" = "Choose one with {.arg series_uid}; see {.fn dicom_series_table}."
      ), class = "vascimagR_error_input")
    }
    sel <- image & uids == found
  }
  acq <- vapply(heads[sel], dicom_get, character(1), tag = "(0020,0012)")
  files <- files[sel]
  acq_found <- sort(unique(suppressWarnings(as.integer(acq))))
  if (!is.null(acquisition)) {
    if (!is.numeric(acquisition) || length(acquisition) != 1L ||
        !acquisition %in% acq_found) {
      cli::cli_abort("{.arg acquisition} must be one of {.val {acq_found}}.",
                     class = "vascimagR_error_input")
    }
    files <- files[suppressWarnings(as.integer(acq)) %in% acquisition]
  }
  slices <- lapply(files, dicom_read_slice)
  iop <- do.call(rbind, lapply(slices, `[[`, "iop"))
  if (max(abs(sweep(iop, 2, iop[1, ]))) > 1e-4) {
    cli::cli_abort("The slices of the series have different orientations.",
                   class = "vascimagR_error_dicom")
  }
  dims <- do.call(rbind, lapply(slices, function(s) dim(s$pixels)))
  if (any(dims[, 1] != dims[1, 1] | dims[, 2] != dims[1, 2])) {
    cli::cli_abort("The slices of the series have different sizes.",
                   class = "vascimagR_error_dicom")
  }
  r <- iop[1, 1:3]
  cc <- iop[1, 4:6]
  nrm <- c(r[2] * cc[3] - r[3] * cc[2], r[3] * cc[1] - r[1] * cc[3],
           r[1] * cc[2] - r[2] * cc[1])
  ipp <- do.call(rbind, lapply(slices, `[[`, "ipp"))
  proj <- as.vector(ipp %*% nrm)
  o <- order(proj)
  slices <- slices[o]
  ipp <- ipp[o, , drop = FALSE]
  proj <- proj[o]
  n <- length(slices)
  step <- diff(proj)
  if (n > 1L) {
    if (any(step < 1e-4)) {
      hint <- if (is.null(acquisition) && length(acq_found) > 1L)
        "The series holds acquisitions {.val {acq_found}}; choose one with {.arg acquisition}." else
        "The series may hold several acquisitions or phases; select its files explicitly."
      cli::cli_abort(c("Several slices share one position.", "i" = hint),
                     class = "vascimagR_error_dicom")
    }
    med <- stats::median(step)
    if (max(abs(step - med)) > spacing_tolerance * med + 1e-6) {
      cli::cli_abort(c(
        "The slice spacing is not uniform ({format(min(step), digits = 4)} to {format(max(step), digits = 4)} mm).",
        "i" = "Missing slices? Increase {.arg spacing_tolerance} only if the deviation is acceptable."
      ), class = "vascimagR_error_dicom")
    }
  }
  ps <- slices[[1]]$spacing             # (row spacing, column spacing)
  third <- if (n > 1L) (ipp[n, ] - ipp[1, ]) / (n - 1) else
    nrm * (slices[[1]]$thickness %||% 1)
  aff <- diag(4)
  aff[1:3, 1] <- r * ps[2]
  aff[1:3, 2] <- cc * ps[1]
  aff[1:3, 3] <- third
  aff[1:3, 4] <- ipp[1, ]
  aff[1:2, ] <- -aff[1:2, ]               # LPS -> RAS
  data <- array(0, c(dims[1, 1], dims[1, 2], n))
  integral <- TRUE
  for (k in seq_len(n)) {
    v <- slices[[k]]$pixels * slices[[k]]$slope + slices[[k]]$intercept
    data[, , k] <- v
    integral <- integral && slices[[k]]$slope == round(slices[[k]]$slope) &&
      slices[[k]]$intercept == round(slices[[k]]$intercept)
  }
  if (integral && all(abs(range(data)) < .Machine$integer.max)) {
    storage.mode(data) <- "integer"
  }
  check_affine(aff)
  out <- new_vsc_image(data, affine_pixdim(aff), aff, NA_character_)
  out$spatial_units_source <- "mm"
  s1 <- slices[[1]]
  attr(out, "slices") <- tibble::tibble(
    slice = seq_len(n),
    sop_uid = vapply(slices, `[[`, "", "sop_uid"),
    instance = vapply(slices, `[[`, 0L, "instance"),
    acquisition = vapply(slices, `[[`, 0L, "acquisition"),
    acquisition_time = vapply(slices, function(x) x$acquisition_time %|NA|% NA_character_, ""),
    position_mm = proj
  )
  attr(out, "series") <- tibble::tibble(
    series_uid = s1$series_uid, description = s1$description,
    series_time = s1$series_time, contrast = s1$contrast, n_slices = n,
    slice_spacing = if (n > 1L) stats::median(step) else NA_real_,
    acquisition = if (is.null(acquisition)) NA_integer_ else as.integer(acquisition),
    transfer_syntax = s1$ts
  )
  out
}

#' @rdname read_dicom_series
#' @export
read_dicom_seg <- function(file, reference, match = c("position", "source"),
                           outside = c("error", "drop")) {
  match <- rlang::arg_match(match)
  outside <- rlang::arg_match(outside)
  check_string(file)
  if (!file.exists(file)) {
    cli::cli_abort("File not found: {.path {file}}",
                   class = "vascimagR_error_input")
  }
  if (!inherits(reference, "vsc_image")) {
    cli::cli_abort("{.arg reference} must be a {.cls vsc_image} from {.fn read_dicom_series}.",
                   class = "vascimagR_error_input")
  }
  p <- dicom_parse(file)
  b <- p$bytes
  top <- dicom_dataset(p)
  g <- function(ds, tag) dicom_ds_value(b, ds, tag)
  if (!identical(g(top, "(0008,0060)"), "SEG")) {
    cli::cli_abort("{.path {basename(file)}} is not a DICOM Segmentation.",
                   class = "vascimagR_error_dicom")
  }
  ts <- dicom_transfer_syntax(p)
  if (!ts %in% c("1.2.840.10008.1.2", "1.2.840.10008.1.2.1")) {
    cli::cli_abort(c(
      "Transfer syntax {ts} of the segmentation is not supported in R.",
      "i" = "Only uncompressed little-endian segmentations are read."
    ), class = "vascimagR_error_dicom")
  }
  seg_type <- toupper(g(top, "(0062,0001)"))
  rows <- as.integer(g(top, "(0028,0010)"))
  cols <- as.integer(g(top, "(0028,0011)"))
  nframes <- as.integer(g(top, "(0028,0008)") %|NA|% "1")
  # Segments
  segs <- dicom_ds_items(b, top, "(0062,0002)")
  seg_tab <- tibble::tibble(
    segment = vapply(segs, function(s) as.integer(g(s, "(0062,0004)")), integer(1)),
    name = vapply(segs, g, character(1), tag = "(0062,0005)"),
    description = vapply(segs, g, character(1), tag = "(0062,0006)"),
    property = vapply(segs, function(s) {
      it <- dicom_ds_items(b, s, "(0062,000F)")
      if (length(it)) g(it[[1]], "(0008,0104)") else NA_character_
    }, character(1)),
    algorithm_type = vapply(segs, g, character(1), tag = "(0062,0008)")
  )
  # Functional groups
  shared <- dicom_ds_items(b, top, "(5200,9229)")
  per_frame <- dicom_ds_items(b, top, "(5200,9230)")
  if (length(per_frame) != nframes) {
    cli::cli_abort("The segmentation lists {length(per_frame)} frame group{?s} for {nframes} frame{?s}.",
                   class = "vascimagR_error_dicom")
  }
  fg_value <- function(frame, seq_tag, tag) {
    for (grp in c(list(frame), shared)) {
      it <- dicom_ds_items(b, grp, seq_tag)
      if (length(it)) {
        v <- g(it[[1]], tag)
        if (!is.na(v)) return(v)
      }
    }
    NA_character_
  }
  ipp <- t(vapply(per_frame, function(f) {
    dicom_num(fg_value(f, "(0020,9113)", "(0020,0032)"), 3L)
  }, numeric(3)))
  source_sop <- vapply(per_frame, function(f) {
    d <- dicom_ds_items(b, f, "(0008,9124)")
    if (!length(d)) return(NA_character_)
    src <- dicom_ds_items(b, d[[1]], "(0008,2112)")
    if (!length(src)) return(NA_character_)
    dicom_ds_value(b, src[[1]], "(0008,1155)")
  }, character(1))
  seg_no <- vapply(per_frame, function(f) {
    as.integer(fg_value(f, "(0062,000A)", "(0062,000B)"))
  }, integer(1))
  iop <- dicom_num(fg_value(per_frame[[1]], "(0020,9116)", "(0020,0037)"), 6L)
  if (anyNA(ipp) || anyNA(seg_no) || anyNA(iop)) {
    cli::cli_abort("The segmentation lacks frame positions, orientation or segment numbers.",
                   class = "vascimagR_error_dicom")
  }
  ps <- dicom_num(fg_value(per_frame[[1]], "(0028,9110)", "(0028,0030)"), 2L)
  if (anyNA(ps)) ps <- reference$pixdim[2:1]
  # Each frame's pixel axes on the reference voxel grid: they must run
  # along reference axes (flips and swaps allowed) with the same spacing.
  lps2ras <- function(v) cbind(-v[, 1], -v[, 2], v[, 3])
  inv <- solve(reference$affine)[1:3, 1:3]
  di <- as.vector(inv %*% (c(-1, -1, 1) * iop[1:3] * ps[2]))
  dj <- as.vector(inv %*% (c(-1, -1, 1) * iop[4:6] * ps[1]))
  axis_ok <- function(v) {
    a <- round(v)
    sum(abs(a)) == 1 && max(abs(v - a)) < 0.02
  }
  if (!axis_ok(di) || !axis_ok(dj) || which(round(di) != 0) == which(round(dj) != 0)) {
    cli::cli_abort(c(
      "The segmentation frames do not lie on the voxel grid of {.arg reference}.",
      "i" = "Read the series the segmentation refers to; resampled segmentations are not supported."
    ), class = "vascimagR_error_dicom")
  }
  di <- round(di)
  dj <- round(dj)
  normal_axis <- setdiff(1:3, c(which(di != 0), which(dj != 0)))
  vox <- world_to_voxel(reference, lps2ras(ipp))
  k <- round(vox)
  bad <- abs(vox[, normal_axis] - k[, normal_axis]) > 0.5 + 1e-6 |
    rowSums(abs(vox[, -normal_axis, drop = FALSE] -
                  k[, -normal_axis, drop = FALSE])) > 0.1
  ii <- rep(0:(cols - 1), times = rows)
  jj <- rep(0:(rows - 1), each = cols)
  dref <- dim(reference$data)
  ends <- rbind(k, k + matrix((cols - 1) * di + (rows - 1) * dj, nrow(k), 3, byrow = TRUE))
  off_grid <- rowSums(ends < 1 | ends > matrix(dref, nrow(ends), 3, byrow = TRUE)) > 0
  bad <- bad | off_grid[seq_len(nrow(k))] | off_grid[nrow(k) + seq_len(nrow(k))]
  # Linear index offsets of the frame pixels relative to the frame origin.
  stride <- c(1, dref[1], dref[1] * dref[2])
  pix_off <- ii * sum(di * stride) + jj * sum(dj * stride)
  # Pixel data
  px <- p$elements[p$elements$tag == "(7FE0,0010)", , drop = FALSE]
  if (!nrow(px)) {
    cli::cli_abort("The segmentation has no pixel data.",
                   class = "vascimagR_error_dicom")
  }
  raw_px <- b[px$value_start[1]:(px$value_start[1] + px$length[1] - 1)]
  npix <- rows * cols
  if (seg_type == "BINARY") {
    bits <- rawToBits(raw_px)
    if (length(bits) < npix * nframes) {
      cli::cli_abort("The segmentation pixel data are truncated.",
                     class = "vascimagR_error_dicom")
    }
    on <- as.logical(as.integer(bits[seq_len(npix * nframes)]))
  } else if (seg_type == "FRACTIONAL") {
    maxv <- as.numeric(g(top, "(0062,000E)") %|NA|% "255")
    v <- as.integer(raw_px[seq_len(npix * nframes)])
    on <- v >= 0.5 * maxv & v > 0
  } else {
    cli::cli_abort("Segmentation type {.val {seg_type}} is not supported.",
                   class = "vascimagR_error_dicom")
  }
  if (match == "source") {
    ref_sop <- attr(reference, "slices")$sop_uid
    if (is.null(ref_sop)) {
      cli::cli_abort("{.code match = \"source\"} needs a {.arg reference} read with {.fn read_dicom_series}.",
                     class = "vascimagR_error_input")
    }
    bad <- bad | !source_sop %in% ref_sop
  }
  # Frames off the reference grid: empty ones are ignored; frames with
  # foreground are an error unless `outside = "drop"`.
  if (any(bad)) {
    fg <- vapply(which(bad), function(f) sum(on[(f - 1) * npix + seq_len(npix)]),
                 numeric(1))
    if (any(fg > 0) && outside == "error" && match == "position") {
      cli::cli_abort(c(
        "{sum(fg > 0)} segmentation frame{?s} with foreground {?does/do} not fall on a slice of {.arg reference}.",
        "i" = "Read the series the segmentation refers to (and the right {.arg acquisition}), or use {.code outside = \"drop\"}."
      ), class = "vascimagR_error_dicom")
    }
    if (any(fg > 0)) {
      cli::cli_warn("Dropped {sum(fg > 0)} frame{?s} ({sum(fg)} foreground pixel{?s}) outside {.arg reference}.",
                    class = "vascimagR_warning_dicom")
    }
  }
  out <- array(0L, dim(reference$data))
  overlap <- 0
  for (f in setdiff(order(match(seg_no, seg_tab$segment), seq_len(nframes)), which(bad))) {
    fr <- on[(f - 1) * npix + seq_len(npix)]
    if (!any(fr)) next
    origin <- sum((k[f, ] - 1) * stride) + 1
    idx <- origin + pix_off[fr]
    overlap <- overlap + sum(out[idx] != 0L & out[idx] != seg_no[f])
    out[idx] <- seg_no[f]
  }
  if (overlap > 0) {
    cli::cli_inform("Segments overlap in {overlap} voxel{?s}; the later segment was kept.",
                    class = "vascimagR_message_overlap")
  }
  seg_tab$label <- seg_tab$segment
  seg_tab$n_voxels <- vapply(seg_tab$segment, function(s) sum(out == s), numeric(1))
  seg_tab <- seg_tab[, c("segment", "label", "name", "description", "property",
                         "algorithm_type", "n_voxels")]
  img <- new_vsc_image(out, reference$pixdim, reference$affine, file)
  attr(img, "segments") <- seg_tab
  ref_series <- dicom_ds_items(b, top, "(0008,1115)")
  attr(img, "referenced_series") <- if (length(ref_series))
    g(ref_series[[1]], "(0020,000E)") else NA_character_
  img
}

# Internal ----------------------------------------------------------------

`%|NA|%` <- function(x, y) if (is.null(x) || length(x) == 0L || is.na(x)) y else x

common_dir <- function(files) {
  d <- unique(dirname(files))
  if (length(d) == 1L) return(d)
  parts <- strsplit(d, "/", fixed = TRUE)
  m <- min(lengths(parts))
  keep <- 0L
  for (i in seq_len(m)) {
    if (length(unique(vapply(parts, `[`, "", i))) == 1L) keep <- i else break
  }
  paste(parts[[1]][seq_len(keep)], collapse = "/")
}

dicom_transfer_syntax <- function(p) {
  i <- match("(0002,0010)", p$elements$tag)
  if (is.na(i)) return("1.2.840.10008.1.2")
  ts <- dicom_decode(p$bytes, p$elements$value_start[i], p$elements$length[i], "UI")
  sub("[^0-9.].*$", "", ts)
}

# Decoded value of a top-level tag of a parsed file, NA if absent.
dicom_get <- function(p, tag) {
  i <- match(tag, p$elements$tag)
  if (is.na(i)) return(NA_character_)
  dicom_decode(p$bytes, p$elements$value_start[i], p$elements$length[i],
               p$elements$vr[i])
}

dicom_num <- function(x, n = NULL) {
  if (is.na(x)) return(rep(NA_real_, n %||% 1L))
  v <- suppressWarnings(as.numeric(strsplit(x, "\\", fixed = TRUE)[[1]]))
  if (!is.null(n) && length(v) != n) return(rep(NA_real_, n))
  v
}

# Parse the header only (up to the pixel data): reads the first bytes of
# the file and falls back to the whole file when the header is longer.
dicom_parse_head <- function(file, max_bytes = 262144) {
  size <- file.size(file)
  if (is.na(size) || size < 8) {
    cli::cli_abort("{.path {file}} is not a DICOM file.",
                   class = "vascimagR_error_dicom")
  }
  if (size <= max_bytes) {
    p <- dicom_parse(file)
    p$has_pixels <- "(7FE0,0010)" %in% p$elements$tag
    return(p)
  }
  b <- readBin(file, "raw", n = max_bytes)
  if (!identical(b[129:132], charToRaw("DICM"))) {
    # Without a preamble the transfer syntax is guessed by dicom_parse.
    p <- dicom_parse(file)
    p$has_pixels <- "(7FE0,0010)" %in% p$elements$tag
    return(p)
  }
  meta <- dicom_walk(b, 133, explicit = TRUE, only_group = 2L)
  pos <- if (nrow(meta)) max(meta$end) + 1 else 133
  ts <- "1.2.840.10008.1.2"
  i <- match("(0002,0010)", meta$tag)
  if (!is.na(i)) {
    ts <- sub("[^0-9.].*$", "", dicom_decode(b, meta$value_start[i], meta$length[i], "UI"))
  }
  if (ts %in% c("1.2.840.10008.1.2.2", "1.2.840.10008.1.2.1.99")) {
    return(dicom_parse(file))          # gives the informative error
  }
  vr_bytes <- b[pos + 4:5]
  explicit <- all(vr_bytes >= as.raw(0x41) & vr_bytes <= as.raw(0x5A))
  els <- list()
  has_pixels <- FALSE
  n <- length(b)
  repeat {
    if (pos + 11 > n) return(dicom_full_head(file))
    group <- dicom_u16(b, pos)
    if (group == 0x7FE0) {
      has_pixels <- TRUE
      break
    }
    el <- tryCatch(dicom_element(b, pos, explicit && group != 0xFFFE),
                   error = function(e) NULL)
    if (is.null(el)) return(dicom_full_head(file))
    els[[length(els) + 1L]] <- el
    pos <- el$end + 1
    if (pos > size) break
  }
  body <- data.frame(
    tag = vapply(els, `[[`, "", "tag"), vr = vapply(els, `[[`, "", "vr"),
    start = vapply(els, `[[`, 0, "start"), end = vapply(els, `[[`, 0, "end"),
    value_start = vapply(els, `[[`, 0, "value_start"),
    length = vapply(els, `[[`, 0, "length"), stringsAsFactors = FALSE
  )
  list(bytes = b, explicit = explicit, elements = rbind(meta, body),
       has_pixels = has_pixels)
}

dicom_full_head <- function(file) {
  p <- dicom_parse(file)
  p$has_pixels <- "(7FE0,0010)" %in% p$elements$tag
  p
}

# Pixels and geometry of one single-frame image file.
dicom_read_slice <- function(file) {
  p <- dicom_parse(file)
  g <- function(tag) dicom_get(p, tag)
  ts <- dicom_transfer_syntax(p)
  supported <- c("1.2.840.10008.1.2", "1.2.840.10008.1.2.1",
                 "1.2.840.10008.1.2.5")
  if (!ts %in% supported) {
    cli::cli_abort(c(
      "Transfer syntax {ts} of {.path {basename(file)}} is not supported in R.",
      "i" = "Convert the series with {.fn convert_dcm2niix} and read it with {.fn read_image}."
    ), class = "vascimagR_error_dicom")
  }
  rows <- as.integer(g("(0028,0010)"))
  cols <- as.integer(g("(0028,0011)"))
  bits <- as.integer(g("(0028,0100)"))
  stored <- as.integer(g("(0028,0101)") %|NA|% as.character(bits))
  signed <- identical(g("(0028,0103)"), "1")
  spp <- as.integer(g("(0028,0002)") %|NA|% "1")
  frames <- as.integer(g("(0028,0008)") %|NA|% "1")
  if (anyNA(c(rows, cols, bits)) || spp != 1L || frames > 1L ||
      !bits %in% c(8L, 16L)) {
    cli::cli_abort(c(
      "{.path {basename(file)}} is not a single-frame greyscale image with 8 or 16 bits.",
      "i" = "Convert it with {.fn convert_dcm2niix}."
    ), class = "vascimagR_error_dicom")
  }
  px <- p$elements[p$elements$tag == "(7FE0,0010)", , drop = FALSE]
  if (!nrow(px)) {
    cli::cli_abort("{.path {basename(file)}} has no pixel data.",
                   class = "vascimagR_error_dicom")
  }
  start <- px$value_start[1]
  len <- px$length[1]
  npix <- rows * cols
  if (ts == "1.2.840.10008.1.2.5") {
    frag <- dicom_fragments(p$bytes, start, start + len - 1)
    v <- dicom_rle_frame(frag, npix, bits)
    if (signed && bits == 16L) v[v >= 32768] <- v[v >= 32768] - 65536
    if (signed && bits == 8L) v[v >= 128] <- v[v >= 128] - 256
  } else {
    need <- npix * bits / 8
    if (len < need) {
      cli::cli_abort("Pixel data of {.path {basename(file)}} are truncated.",
                     class = "vascimagR_error_dicom")
    }
    raw_px <- p$bytes[start:(start + need - 1)]
    v <- readBin(raw_px, "integer", n = npix, size = bits / 8,
                 signed = signed && bits == 16L, endian = "little")
    if (signed && bits == 8L) v[v >= 128] <- v[v >= 128] - 256
  }
  if (!is.na(stored) && stored < bits) {
    v <- v %% 2^stored
    if (signed) v[v >= 2^(stored - 1)] <- v[v >= 2^(stored - 1)] - 2^stored
  }
  iop <- dicom_num(g("(0020,0037)"), 6L)
  ipp <- dicom_num(g("(0020,0032)"), 3L)
  ps <- dicom_num(g("(0028,0030)"), 2L)
  if (anyNA(iop) || anyNA(ipp) || anyNA(ps)) {
    cli::cli_abort("{.path {basename(file)}} lacks image position, orientation or pixel spacing.",
                   class = "vascimagR_error_dicom")
  }
  list(
    pixels = matrix(v, nrow = cols, ncol = rows),
    iop = iop, ipp = ipp, spacing = ps,
    slope = as.numeric(g("(0028,1053)") %|NA|% "1"),
    intercept = as.numeric(g("(0028,1052)") %|NA|% "0"),
    thickness = suppressWarnings(as.numeric(g("(0018,0050)"))),
    sop_uid = g("(0008,0018)"),
    instance = suppressWarnings(as.integer(g("(0020,0013)"))),
    acquisition = suppressWarnings(as.integer(g("(0020,0012)"))),
    acquisition_time = g("(0008,0032)"),
    series_uid = g("(0020,000E)"), description = g("(0008,103E)"),
    series_time = g("(0008,0031)"), contrast = g("(0018,0010)"), ts = ts
  )
}

# Fragments of encapsulated pixel data (after the basic offset table),
# concatenated: one frame per file.
dicom_fragments <- function(b, start, end) {
  pos <- start
  parts <- list()
  first <- TRUE
  while (pos + 7 <= end) {
    group <- dicom_u16(b, pos)
    elem <- dicom_u16(b, pos + 2)
    len <- dicom_u32(b, pos + 4)
    if (group == 0xFFFE && elem == 0xE0DD) break
    if (group != 0xFFFE || elem != 0xE000) {
      cli::cli_abort("Malformed encapsulated pixel data.",
                     class = "vascimagR_error_dicom")
    }
    if (!first && len > 0) parts[[length(parts) + 1L]] <- b[(pos + 8):(pos + 7 + len)]
    first <- FALSE
    pos <- pos + 8 + len
  }
  if (!length(parts)) {
    cli::cli_abort("Encapsulated pixel data without fragments.",
                   class = "vascimagR_error_dicom")
  }
  unlist(parts)
}

# Decode one RLE Lossless frame (PS3.5 Annex G) to unsigned pixel values.
dicom_rle_frame <- function(frag, npix, bits) {
  if (length(frag) < 64) {
    cli::cli_abort("RLE frame header is truncated.",
                   class = "vascimagR_error_dicom")
  }
  hdr <- vapply(0:15, function(i) dicom_u32(frag, 1 + 4 * i), numeric(1))
  nseg <- hdr[1]
  if (nseg != bits / 8) {
    cli::cli_abort("RLE frame with {nseg} segment{?s} for {bits}-bit pixels is not supported.",
                   class = "vascimagR_error_dicom")
  }
  offs <- c(hdr[1 + seq_len(nseg)], length(frag))
  segs <- lapply(seq_len(nseg), function(s) {
    dicom_packbits(frag[(offs[s] + 1):offs[s + 1]], npix)
  })
  if (nseg == 1L) segs[[1]] else segs[[1]] * 256L + segs[[2]]
}

# PackBits decoding: the control-byte scan is a loop over integers, the
# output is assembled in one vectorised step.
dicom_packbits <- function(seg, n_out) {
  v <- as.integer(seg)
  L <- length(v)
  starts <- integer(L)
  lens <- integer(L)
  by <- integer(L)
  m <- 0L
  pos <- 1L
  total <- 0L
  while (pos <= L && total < n_out) {
    ctl <- v[pos]
    if (ctl < 128L) {
      m <- m + 1L
      starts[m] <- pos + 1L
      lens[m] <- ctl + 1L
      by[m] <- 1L
      pos <- pos + ctl + 2L
      total <- total + ctl + 1L
    } else if (ctl > 128L) {
      m <- m + 1L
      starts[m] <- pos + 1L
      lens[m] <- 257L - ctl
      by[m] <- 0L
      pos <- pos + 2L
      total <- total + 257L - ctl
    } else {
      pos <- pos + 1L
    }
  }
  idx <- sequence(lens[seq_len(m)], from = starts[seq_len(m)], by = by[seq_len(m)])
  if (length(idx) < n_out || max(idx) > L) {
    cli::cli_abort("RLE segment is truncated.", class = "vascimagR_error_dicom")
  }
  v[idx[seq_len(n_out)]]
}

# Nested data sets ----------------------------------------------------------

# Top level of a parsed file as a data set (list of element records).
dicom_dataset <- function(p) {
  els <- p$elements
  lapply(seq_len(nrow(els)), function(i) {
    list(tag = els$tag[i], vr = els$vr[i], value_start = els$value_start[i],
         length = els$length[i], end = els$end[i],
         explicit = p$explicit || startsWith(els$tag[i], "(0002,"))
  }) |> stats::setNames(els$tag)
}

# Items of a sequence element of data set `ds` (each item a data set).
dicom_ds_items <- function(b, ds, tag) {
  el <- ds[[tag]]
  if (is.null(el) || el$vr != "SQ" || el$length == 0) return(list())
  pos <- el$value_start
  stop <- el$end
  explicit <- isTRUE(el$explicit)
  items <- list()
  while (pos + 7 <= stop) {
    group <- dicom_u16(b, pos)
    elem <- dicom_u16(b, pos + 2)
    len <- dicom_u32(b, pos + 4)
    if (group == 0xFFFE && elem == 0xE0DD) break
    if (group != 0xFFFE || elem != 0xE000) {
      cli::cli_abort("Unexpected tag inside a DICOM sequence.",
                     class = "vascimagR_error_dicom")
    }
    p <- pos + 8
    item <- list()
    item_end <- if (len == dicom_undefined) Inf else pos + 7 + len
    while (p <= item_end && p + 7 <= stop) {
      if (dicom_u16(b, p) == 0xFFFE && dicom_u16(b, p + 2) == 0xE00D) {
        item_end <- p + 7
        break
      }
      e <- dicom_element(b, p, explicit)
      item[[e$tag]] <- list(tag = e$tag, vr = e$vr, value_start = e$value_start,
                            length = e$length, end = e$end,
                            explicit = e$value_explicit)
      p <- e$end + 1
    }
    items[[length(items) + 1L]] <- item
    pos <- if (is.finite(item_end)) item_end + 1 else p
  }
  items
}

dicom_ds_value <- function(b, ds, tag) {
  el <- ds[[tag]]
  if (is.null(el)) return(NA_character_)
  vr <- el$vr
  if (vr == "UN") {
    known <- dicom_dict$vr[match(tag, dicom_dict$tag)]
    if (!is.na(known)) vr <- known
  }
  dicom_decode(b, el$value_start, el$length, vr)
}
