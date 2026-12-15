#' Read an NRRD Image
#'
#' Reads a NRRD file (`.nrrd`, or a detached header `.nhdr` with its data
#' file) in pure R and returns a `vsc_image` with RAS world coordinates in
#' mm, like [read_image()]. NRRD is the format of 3D Slicer and of several
#' open vascular datasets (e.g. the aortic vessel tree set of Radl et al.
#' 2022 and the Graz type B dissection set of Mayer et al. 2024).
#'
#' Supported: `raw` and `gzip` encodings; sample types from 8 to 32-bit
#' integers, `float` and `double`; little and big endian; `space
#' directions` with `space origin` in any of the three-letter anatomical
#' spaces (e.g. `left-posterior-superior`, the DICOM convention, which is
#' turned into RAS by flipping x and y), or plain `spacings` (then the
#' image is assumed to be stored in RAS). `byte skip` and `line skip` are
#' honoured.
#'
#' A 4D file whose extra axis is non-spatial (`kinds` `list`, `vector` or
#' similar, `space directions` `none`) is either a 3D Slicer segmentation
#' with overlapping layers, which is merged into one label map (see
#' below), or a multi-volume image, of which `volume` picks one.
#'
#' 3D Slicer segmentation files (`.seg.nrrd`) keep the segment names and
#' label values in `Segment<N>_Name`, `Segment<N>_LabelValue` and
#' `Segment<N>_Layer` keys. They are returned as the attribute
#' `"segments"`, a tibble with `segment` (0-based Slicer index), `name`,
#' `label` (the value of the segment in the returned label map) and
#' `layer`. With a single layer, `label` is the stored label value; with
#' several layers each segment is given its own label `segment + 1` and
#' where layers overlap the later segment wins (with a message).
#'
#' @param path Character. Path to a `.nrrd` or `.nhdr` file.
#' @param volume Integer or `NULL`. For a 4D multi-volume image (not a
#'   segmentation), the volume to read.
#' @return A `vsc_image` (see [read_image()]) with attributes `"nrrd"`
#'   (the header fields as a named list) and, for 3D Slicer segmentations,
#'   `"segments"`.
#' @references Radl L, Jin Y, Pepe A, et al. (2022). AVT: multicenter
#'   aortic vessel tree CTA dataset collection with ground truth
#'   segmentation masks. *Data in Brief* 40:107801.
#'   \doi{10.1016/j.dib.2022.107801}
#' @seealso [read_image()] for NIfTI, [read_dicom_series()] for DICOM.
#' @export
#' @examples
#' f <- tempfile(fileext = ".nrrd")
#' hdr <- c("NRRD0004", "type: short", "dimension: 3",
#'          "space: left-posterior-superior", "sizes: 4 3 2",
#'          "space directions: (0.8,0,0) (0,0.8,0) (0,0,2.5)",
#'          "space origin: (10,20,-50)", "endian: little",
#'          "encoding: raw", "")
#' con <- file(f, "wb")
#' writeLines(hdr, con, sep = "\n")
#' writeBin(as.integer(1:24), con, size = 2, endian = "little")
#' close(con)
#' img <- read_nrrd(f)
#' img
#' img$affine   # x and y flipped from LPS to RAS
#' unlink(f)
read_nrrd <- function(path, volume = NULL) {
  check_string(path)
  if (!file.exists(path)) {
    cli::cli_abort("File not found: {.path {path}}",
                   class = "vascimagR_error_input")
  }
  if (!is.null(volume) && (!is.numeric(volume) || length(volume) != 1L ||
      !is.finite(volume) || volume < 1 || volume != floor(volume))) {
    cli::cli_abort("{.arg volume} must be a positive integer.",
                   class = "vascimagR_error_input")
  }
  head <- nrrd_read_header(path)
  f <- head$fields
  dimension <- as.integer(nrrd_field(f, "dimension", path))
  sizes <- as.numeric(strsplit(trimws(nrrd_field(f, "sizes", path)), "\\s+")[[1]])
  if (length(sizes) != dimension || any(!is.finite(sizes)) || any(sizes < 1)) {
    cli::cli_abort("{.path {basename(path)}}: {.field sizes} does not match {.field dimension}.",
                   class = "vascimagR_error_input")
  }
  type <- nrrd_type(nrrd_field(f, "type", path))
  encoding <- tolower(f[["encoding"]] %||% "raw")
  if (!encoding %in% c("raw", "gzip", "gz")) {
    cli::cli_abort(c(
      "NRRD encoding {.val {encoding}} is not supported in R.",
      "i" = "Supported: raw and gzip. Re-save the file, e.g. in 3D Slicer."
    ), class = "vascimagR_error_input")
  }
  endian <- tolower(f[["endian"]] %||% "little")
  if (type$size == 1L) endian <- "little"
  if (!endian %in% c("little", "big")) {
    cli::cli_abort("NRRD {.field endian} must be little or big.",
                   class = "vascimagR_error_input")
  }
  n <- prod(sizes)
  bytes <- nrrd_data_bytes(path, head, f, encoding, n * type$size)
  values <- nrrd_decode(bytes, type, n, endian)

  # Spatial axes: those with a space direction (or all, without space info).
  geo <- nrrd_geometry(f, dimension, path)
  spatial <- geo$spatial
  if (sum(spatial) != 3L && !(sum(spatial) == 2L && dimension == 2L)) {
    cli::cli_abort("{.path {basename(path)}} has {sum(spatial)} spatial axes; 2 or 3 are supported.",
                   class = "vascimagR_error_input")
  }
  arr <- array(values, dim = sizes)
  segments <- nrrd_segments(f)
  if (dimension > 3L || any(!spatial)) {
    extra <- which(!spatial)
    if (length(extra) != 1L || dimension != 4L) {
      cli::cli_abort("Only one non-spatial axis is supported.",
                     class = "vascimagR_error_input")
    }
    perm <- c(which(spatial), extra)
    arr <- aperm(arr, perm)
    nv <- dim(arr)[4]
    if (!is.null(segments)) {
      res <- nrrd_merge_layers(arr, segments)
      arr <- res$data
      segments <- res$segments
    } else if (nv == 1L) {
      arr <- arr[, , , 1]
    } else if (!is.null(volume)) {
      if (volume > nv) {
        cli::cli_abort("{.arg volume} must be between 1 and {nv}.",
                       class = "vascimagR_error_input")
      }
      arr <- arr[, , , volume]
    } else {
      cli::cli_abort(c(
        "{.path {basename(path)}} holds {nv} volumes.",
        "i" = "Choose one with {.arg volume}."
      ), class = "vascimagR_error_input")
    }
  }
  if (length(dim(arr)) == 2L) dim(arr) <- c(dim(arr), 1L)
  affine <- geo$affine
  check_affine(affine)
  out <- new_vsc_image(arr, affine_pixdim(affine), affine, path)
  out$spatial_units_source <- geo$units
  attr(out, "nrrd") <- f
  if (!is.null(segments)) attr(out, "segments") <- segments
  out
}

# Internal ----------------------------------------------------------------

# Header lines up to the blank line; byte offset of the attached data.
nrrd_read_header <- function(path) {
  n <- min(file.size(path), 4e6)
  b <- readBin(path, "raw", n = n)
  if (length(b) < 4L || !identical(rawToChar(b[1:4]), "NRRD")) {
    cli::cli_abort("{.path {basename(path)}} is not a NRRD file.",
                   class = "vascimagR_error_input")
  }
  nl <- which(b == as.raw(10))
  # The header ends at the first empty line ("\n\n" or "\n\r\n").
  ends <- nl[c(FALSE, diff(nl) == 1L | (diff(nl) == 2L & b[nl[-1] - 1L] == as.raw(13)))]
  if (length(ends)) {
    offset <- ends[1]
  } else if (length(nl) && nl[length(nl)] == length(b)) {
    offset <- length(b)                       # detached header file
  } else {
    cli::cli_abort("NRRD header of {.path {basename(path)}} has no end.",
                   class = "vascimagR_error_input")
  }
  txt <- rawToChar(b[seq_len(offset)])
  lines <- sub("\r$", "", strsplit(txt, "\n")[[1]])
  lines <- lines[nzchar(lines)]
  body <- lines[-1]
  body <- body[!startsWith(body, "#")]
  fields <- list()
  for (ln in body) {
    if (grepl(":=", ln, fixed = TRUE)) {
      key <- sub(":=.*$", "", ln)
      val <- sub("^[^:]*:=", "", ln)
    } else if (grepl(": ", ln, fixed = TRUE)) {
      key <- tolower(trimws(sub(": .*$", "", ln)))
      val <- sub("^[^:]*: ", "", ln)
    } else {
      next
    }
    fields[[key]] <- trimws(val)
  }
  # Treat "datafile" and "data file" alike.
  if (!is.null(fields[["datafile"]])) fields[["data file"]] <- fields[["datafile"]]
  list(fields = fields, offset = offset, magic = lines[1])
}

nrrd_field <- function(f, key, path) {
  v <- f[[key]]
  if (is.null(v)) {
    cli::cli_abort("NRRD header of {.path {basename(path)}} lacks {.field {key}}.",
                   class = "vascimagR_error_input")
  }
  v
}

nrrd_type <- function(type) {
  t <- tolower(trimws(type))
  map <- list(
    int8 = c("signed char", "int8", "int8_t"),
    uint8 = c("uchar", "unsigned char", "uint8", "uint8_t"),
    int16 = c("short", "short int", "signed short", "signed short int",
              "int16", "int16_t"),
    uint16 = c("ushort", "unsigned short", "unsigned short int", "uint16",
               "uint16_t"),
    int32 = c("int", "signed int", "int32", "int32_t"),
    uint32 = c("uint", "unsigned int", "uint32", "uint32_t"),
    float = "float",
    double = "double"
  )
  hit <- names(map)[vapply(map, function(m) t %in% m, logical(1))]
  if (!length(hit)) {
    cli::cli_abort("NRRD type {.val {type}} is not supported.",
                   class = "vascimagR_error_input")
  }
  switch(hit,
    int8 = list(what = "integer", size = 1L, signed = TRUE),
    uint8 = list(what = "integer", size = 1L, signed = FALSE),
    int16 = list(what = "integer", size = 2L, signed = TRUE),
    uint16 = list(what = "integer", size = 2L, signed = FALSE),
    int32 = list(what = "integer", size = 4L, signed = TRUE),
    uint32 = list(what = "integer", size = 4L, signed = FALSE),
    float = list(what = "double", size = 4L, signed = TRUE),
    double = list(what = "double", size = 8L, signed = TRUE)
  )
}

# The (decompressed) data bytes, attached or from a detached data file.
nrrd_data_bytes <- function(path, head, f, encoding, n_bytes) {
  datafile <- f[["data file"]]
  line_skip <- as.numeric(f[["line skip"]] %||% 0)
  byte_skip <- as.numeric(f[["byte skip"]] %||% 0)
  if (!is.null(datafile)) {
    if (grepl("^LIST", datafile) || grepl("%", datafile) ||
        grepl("\\s", trimws(datafile))) {
      cli::cli_abort("Detached NRRD headers with several data files are not supported.",
                     class = "vascimagR_error_input")
    }
    dfile <- if (grepl("^(/|[A-Za-z]:)", datafile)) datafile else
      file.path(dirname(path), datafile)
    # A detached header may only point to a data file in its own folder or
    # below it, so that a header from elsewhere cannot read arbitrary files.
    if (file.exists(dfile)) {
      home <- normalizePath(dirname(path), winslash = "/", mustWork = TRUE)
      real <- normalizePath(dfile, winslash = "/", mustWork = TRUE)
      if (!startsWith(real, paste0(sub("/$", "", home), "/")) ||
          !utils::file_test("-f", real)) {
        cli::cli_abort(c("NRRD data file lies outside the header folder: {.path {datafile}}",
                         "i" = "Move the data file next to the header."),
                       class = "vascimagR_error_input")
      }
      dfile <- real
    }
    if (!file.exists(dfile)) {
      cli::cli_abort("NRRD data file not found: {.path {dfile}}",
                     class = "vascimagR_error_input")
    }
    b <- readBin(dfile, "raw", n = file.size(dfile))
  } else {
    all <- readBin(path, "raw", n = file.size(path))
    b <- if (head$offset < length(all)) all[(head$offset + 1):length(all)] else raw(0)
  }
  if (line_skip > 0) {
    nl <- which(b == as.raw(10))
    if (length(nl) < line_skip) {
      cli::cli_abort("NRRD {.field line skip} runs past the data.",
                     class = "vascimagR_error_input")
    }
    b <- b[-seq_len(nl[line_skip])]
  }
  if (encoding %in% c("gzip", "gz")) {
    if (byte_skip > 0) b <- b[-seq_len(byte_skip)]
    b <- tryCatch(memDecompress(b, type = "gzip"),
                  error = function(e) {
                    cli::cli_abort("Cannot decompress the NRRD data: {conditionMessage(e)}",
                                   class = "vascimagR_error_input")
                  })
  } else if (byte_skip == -1) {
    b <- utils::tail(b, n_bytes)
  } else if (byte_skip > 0) {
    b <- b[-seq_len(byte_skip)]
  }
  if (length(b) < n_bytes) {
    cli::cli_abort("NRRD data are truncated: {length(b)} of {n_bytes} bytes.",
                   class = "vascimagR_error_input")
  }
  b[seq_len(n_bytes)]
}

nrrd_decode <- function(b, type, n, endian) {
  if (type$what == "double") {
    return(readBin(b, "double", n = n, size = type$size, endian = endian))
  }
  if (type$size == 4L) {
    v <- readBin(b, "integer", n = n, size = 4L, endian = endian)
    if (!type$signed) {
      v <- as.numeric(v)
      v[v < 0] <- v[v < 0] + 2^32
    }
    return(v)
  }
  readBin(b, "integer", n = n, size = type$size, signed = type$signed,
          endian = endian)
}

# Affine (0-based voxel -> RAS mm) and which axes are spatial.
nrrd_geometry <- function(f, dimension, path) {
  units <- "mm"
  su <- f[["space units"]]
  scale <- 1
  if (!is.null(su)) {
    u <- unique(gsub("\"", "", strsplit(trimws(su), "\\s+")[[1]]))
    if (length(u) == 1L && u %in% c("m", "cm", "mm", "um", "microns")) {
      scale <- c(m = 1000, cm = 10, mm = 1, um = .001, microns = .001)[[u]]
      units <- if (u == "mm") "mm" else u
    }
  } else {
    units <- "unknown_assumed_mm"
  }
  space <- f[["space"]]
  sdir <- f[["space directions"]]
  if (!is.null(sdir)) {
    tokens <- regmatches(sdir, gregexpr("\\([^)]*\\)|none", sdir))[[1]]
    if (length(tokens) != dimension) {
      cli::cli_abort("{.field space directions} of {.path {basename(path)}} do not match {.field dimension}.",
                     class = "vascimagR_error_input")
    }
    spatial <- tokens != "none"
    vecs <- lapply(tokens[spatial], function(t) {
      as.numeric(strsplit(gsub("[()]", "", t), ",")[[1]])
    })
    if (any(lengths(vecs) != 3L) || any(!is.finite(unlist(vecs)))) {
      cli::cli_abort("Only 3D {.field space directions} are supported.",
                     class = "vascimagR_error_input")
    }
    m <- do.call(cbind, vecs) * scale
    if (ncol(m) == 2L) m <- cbind(m, c(0, 0, 1))
    origin <- f[["space origin"]]
    o <- if (is.null(origin)) c(0, 0, 0) else
      as.numeric(strsplit(gsub("[()]", "", origin), ",")[[1]]) * scale
    sign <- nrrd_space_sign(space, path)
    aff <- diag(4)
    aff[1:3, 1:3] <- m * sign
    aff[1:3, 4] <- o * sign
    return(list(affine = aff, spatial = spatial, units = units))
  }
  kinds <- f[["kinds"]]
  spatial <- rep(TRUE, dimension)
  if (!is.null(kinds)) {
    k <- strsplit(trimws(kinds), "\\s+")[[1]]
    if (length(k) == dimension) {
      spatial <- k %in% c("domain", "space")
    }
  }
  sp <- f[["spacings"]]
  s <- if (is.null(sp)) rep(1, dimension) else
    suppressWarnings(as.numeric(strsplit(trimws(sp), "\\s+")[[1]]))
  s <- s[spatial]
  s[!is.finite(s)] <- 1
  if (length(s) == 2L) s <- c(s, 1)
  aff <- diag(c(s[1:3] * scale, 1))
  list(affine = aff, spatial = spatial, units = "unknown_assumed_mm")
}

# Row signs that turn the NRRD space into RAS.
nrrd_space_sign <- function(space, path) {
  if (is.null(space)) return(c(1, 1, 1))
  s <- tolower(trimws(space))
  abbrev <- c(ras = "right-anterior-superior", las = "left-anterior-superior",
              lps = "left-posterior-superior")
  if (s %in% names(abbrev)) s <- abbrev[[s]]
  if (s %in% c("scanner-xyz", "3d-right-handed")) {
    # DICOM scanner coordinates are LPS.
    return(c(-1, -1, 1))
  }
  w <- strsplit(s, "-")[[1]]
  if (length(w) != 3L) {
    cli::cli_abort("NRRD space {.val {space}} of {.path {basename(path)}} is not supported.",
                   class = "vascimagR_error_input")
  }
  v <- c(c(right = 1, left = -1)[w[1]], c(anterior = 1, posterior = -1)[w[2]],
         c(superior = 1, inferior = -1)[w[3]])
  if (anyNA(v)) {
    cli::cli_abort("NRRD space {.val {space}} is not supported.",
                   class = "vascimagR_error_input")
  }
  unname(v)
}

# 3D Slicer segment metadata, or NULL.
nrrd_segments <- function(f) {
  keys <- grep("^Segment[0-9]+_Name$", names(f), value = TRUE)
  if (!length(keys)) return(NULL)
  idx <- sort(as.integer(sub("^Segment([0-9]+)_Name$", "\\1", keys)))
  get <- function(i, k) f[[paste0("Segment", i, "_", k)]] %||% NA_character_
  tibble::tibble(
    segment = idx,
    name = vapply(idx, get, character(1), k = "Name"),
    label = as.integer(vapply(idx, get, character(1), k = "LabelValue")),
    layer = as.integer(vapply(idx, get, character(1), k = "Layer"))
  )
}

# Merge the layers of a 4D Slicer segmentation into one label map.
nrrd_merge_layers <- function(arr, segments) {
  d <- dim(arr)[1:3]
  out <- array(0L, d)
  seg <- segments
  seg$layer[is.na(seg$layer)] <- 0L
  seg$label[is.na(seg$label)] <- 1L
  seg$new <- seg$segment + 1L
  overlap <- 0
  for (r in seq_len(nrow(seg))) {
    l <- seg$layer[r] + 1L
    if (l > dim(arr)[4]) next
    hit <- arr[, , , l] == seg$label[r]
    overlap <- overlap + sum(hit & out != 0L)
    out[hit] <- seg$new[r]
  }
  if (overlap > 0) {
    cli::cli_inform(
      "Segments overlap in {overlap} voxel{?s}; the later segment was kept.",
      class = "vascimagR_message_overlap"
    )
  }
  seg$label <- seg$new
  seg$new <- NULL
  list(data = out, segments = seg)
}
