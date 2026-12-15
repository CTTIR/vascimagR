# Minimal writers of synthetic DICOM (CT slices, DICOM SEG) and NRRD files
# for the reader tests. Little endian only.

dcmw_le <- function(x, size) as.raw((x %/% 256^(seq_len(size) - 1)) %% 256)

dcmw_tag <- function(tag) {
  ge <- strtoi(substring(tag, c(2, 7), c(5, 10)), 16L)
  c(dcmw_le(ge[1], 2), dcmw_le(ge[2], 2))
}

dcmw_el <- function(tag, vr, value, explicit = TRUE) {
  if (length(value) %% 2L == 1L) value <- c(value, as.raw(0))
  long <- vr %in% c("OB", "OW", "SQ", "UN", "UT")
  head <- dcmw_tag(tag)
  if (explicit) {
    head <- c(head, charToRaw(vr),
              if (long) c(as.raw(c(0, 0)), dcmw_le(length(value), 4)) else
                dcmw_le(length(value), 2))
  } else {
    head <- c(head, dcmw_le(length(value), 4))
  }
  c(head, value)
}

dcmw_txt <- function(tag, vr, x, explicit = TRUE) {
  v <- charToRaw(x)
  if (length(v) %% 2L == 1L) v <- c(v, if (vr == "UI") as.raw(0) else charToRaw(" "))
  dcmw_el(tag, vr, v, explicit)
}

dcmw_us <- function(tag, x, explicit = TRUE) {
  dcmw_el(tag, "US", unlist(lapply(x, dcmw_le, 2)), explicit)
}

dcmw_num <- function(tag, x, explicit = TRUE) {
  dcmw_txt(tag, "DS", paste(format(x, trim = TRUE), collapse = "\\"), explicit)
}

# Sequence of undefined length with undefined-length items.
dcmw_sq <- function(tag, items, explicit = TRUE) {
  body <- unlist(lapply(items, function(it) {
    c(as.raw(c(0xFE, 0xFF, 0x00, 0xE0, 0xFF, 0xFF, 0xFF, 0xFF)), it,
      as.raw(c(0xFE, 0xFF, 0x0D, 0xE0, 0, 0, 0, 0)))
  }))
  head <- dcmw_tag(tag)
  head <- if (explicit) c(head, charToRaw("SQ"), as.raw(c(0, 0, 0xFF, 0xFF, 0xFF, 0xFF))) else
    c(head, as.raw(c(0xFF, 0xFF, 0xFF, 0xFF)))
  c(head, body, as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
}

dcmw_write <- function(path, body, ts = "1.2.840.10008.1.2.1") {
  meta <- c(dcmw_txt("(0002,0001)", "OB", "\x01"),
            dcmw_txt("(0002,0010)", "UI", ts))
  meta <- c(dcmw_el("(0002,0000)", "UL", dcmw_le(length(meta), 4)), meta)
  writeBin(c(raw(128), charToRaw("DICM"), meta, body), path)
  path
}

# PackBits encoder (runs of 3 or more become run packets).
dcmw_packbits <- function(v) {
  out <- list()
  i <- 1L
  n <- length(v)
  lit <- integer()
  flush <- function() {
    while (length(lit)) {
      chunk <- lit[seq_len(min(128L, length(lit)))]
      out[[length(out) + 1L]] <<- c(length(chunk) - 1L, chunk)
      lit <<- lit[-seq_along(chunk)]
    }
  }
  while (i <= n) {
    r <- 1L
    while (i + r <= n && v[i + r] == v[i] && r < 128L) r <- r + 1L
    if (r >= 3L) {
      flush()
      out[[length(out) + 1L]] <- c(257L - r, v[i])
      i <- i + r
    } else {
      lit <- c(lit, v[i])
      i <- i + 1L
    }
  }
  flush()
  b <- as.raw(unlist(out))
  if (length(b) %% 2L) b <- c(b, as.raw(128))   # no-op padding byte
  b
}

dcmw_rle_frame <- function(values16) {
  u <- values16 %% 65536
  segs <- list(dcmw_packbits(u %/% 256), dcmw_packbits(u %% 256))
  offs <- c(64, 64 + length(segs[[1]]))
  hdr <- c(dcmw_le(2, 4), dcmw_le(offs[1], 4), dcmw_le(offs[2], 4),
           unlist(lapply(1:13, function(i) dcmw_le(0, 4))))
  c(hdr, segs[[1]], segs[[2]])
}

# A small CT series: `values` is a cols x rows x n array of stored values.
write_test_ct <- function(dir, values, z = c(10, 12.5, 15), rle = FALSE,
                          explicit = TRUE, slope = 1, intercept = -1024,
                          series_uid = "1.2.3.4", acquisition = NULL,
                          order = rev(seq_along(z)), signed = TRUE,
                          sop_prefix = "1.2.3.4.5") {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  d <- dim(values)
  ts <- if (rle) "1.2.840.10008.1.2.5" else if (explicit) "1.2.840.10008.1.2.1" else
    "1.2.840.10008.1.2"
  files <- character()
  for (k in order) {
    v <- as.vector(values[, , k])
    px <- if (rle) {
      frag <- dcmw_rle_frame(v)
      c(dcmw_tag("(7FE0,0010)"), charToRaw("OB"), as.raw(c(0, 0, 0xFF, 0xFF, 0xFF, 0xFF)),
        as.raw(c(0xFE, 0xFF, 0x00, 0xE0)), dcmw_le(0, 4),
        as.raw(c(0xFE, 0xFF, 0x00, 0xE0)), dcmw_le(length(frag), 4), frag,
        as.raw(c(0xFE, 0xFF, 0xDD, 0xE0, 0, 0, 0, 0)))
    } else {
      dcmw_el("(7FE0,0010)", "OW", unlist(lapply(v %% 65536, dcmw_le, 2)), explicit)
    }
    e <- explicit || rle
    body <- c(
      dcmw_txt("(0008,0018)", "UI", paste0(sop_prefix, ".", k), e),
      dcmw_txt("(0008,0060)", "CS", "CT", e),
      dcmw_txt("(0008,103E)", "LO", "CTA test", e),
      dcmw_txt("(0020,000E)", "UI", series_uid, e),
      if (!is.null(acquisition)) dcmw_txt("(0020,0012)", "IS", as.character(acquisition), e),
      dcmw_txt("(0020,0013)", "IS", as.character(k), e),
      dcmw_num("(0020,0032)", c(-20, 30, z[k]), e),
      dcmw_num("(0020,0037)", c(1, 0, 0, 0, 1, 0), e),
      dcmw_us("(0028,0002)", 1, e),
      dcmw_txt("(0028,0004)", "CS", "MONOCHROME2", e),
      dcmw_us("(0028,0010)", d[2], e),
      dcmw_us("(0028,0011)", d[1], e),
      dcmw_num("(0028,0030)", c(0.5, 0.7), e),
      dcmw_us("(0028,0100)", 16, e),
      dcmw_us("(0028,0101)", 16, e),
      dcmw_us("(0028,0102)", 15, e),
      dcmw_us("(0028,0103)", as.integer(signed), e),
      dcmw_num("(0028,1052)", intercept, e),
      dcmw_num("(0028,1053)", slope, e),
      px
    )
    f <- file.path(dir, sprintf("IM%04d_%s_%s.dcm", k, series_uid, sop_prefix))
    dcmw_write(f, body, ts)
    files <- c(files, f)
  }
  invisible(files)
}

# A binary DICOM SEG on the grid of write_test_ct(): `frames` is a list of
# list(segment, z, mask (cols x rows logical), source = SOP UID or NULL).
write_test_seg <- function(path, frames, cols, rows, iop = c(1, 0, 0, 0, 1, 0),
                           origin_xy = c(-20, 30)) {
  seg_item <- function(n, label) {
    c(dcmw_us("(0062,0004)", n), dcmw_txt("(0062,0005)", "LO", label),
      dcmw_txt("(0062,0008)", "CS", "MANUAL"),
      dcmw_sq("(0062,000F)", list(dcmw_txt("(0008,0104)", "LO", label))))
  }
  per_frame <- lapply(frames, function(f) {
    c(if (!is.null(f$source))
      dcmw_sq("(0008,9124)", list(dcmw_sq("(0008,2112)", list(
        dcmw_txt("(0008,1155)", "UI", f$source))))),
      dcmw_sq("(0020,9113)", list(dcmw_num("(0020,0032)", c(origin_xy, f$z)))),
      dcmw_sq("(0062,000A)", list(dcmw_us("(0062,000B)", f$segment))))
  })
  bits <- unlist(lapply(frames, function(f) as.vector(f$mask)))
  bits <- c(bits, rep(FALSE, (-length(bits)) %% 8))
  px <- packBits(bits, type = "raw")
  body <- c(
    dcmw_txt("(0008,0060)", "CS", "SEG"),
    dcmw_sq("(0008,1115)", list(dcmw_txt("(0020,000E)", "UI", "1.2.3.4"))),
    dcmw_txt("(0020,000E)", "UI", "9.9.9"),
    dcmw_txt("(0028,0008)", "IS", as.character(length(frames))),
    dcmw_us("(0028,0010)", rows),
    dcmw_us("(0028,0011)", cols),
    dcmw_us("(0028,0100)", 1),
    dcmw_txt("(0062,0001)", "CS", "BINARY"),
    dcmw_sq("(0062,0002)", list(seg_item(1, "Aorta"), seg_item(2, "Portal vein"))),
    dcmw_sq("(5200,9229)", list(c(
      dcmw_sq("(0020,9116)", list(dcmw_num("(0020,0037)", iop))),
      dcmw_sq("(0028,9110)", list(dcmw_num("(0028,0030)", c(0.5, 0.7))))))),
    dcmw_sq("(5200,9230)", per_frame),
    dcmw_el("(7FE0,0010)", "OB", px)
  )
  dcmw_write(path, body)
}

# NRRD writer: `arr` in NRRD (fastest-first) order.
write_test_nrrd <- function(path, arr, type = "short", size = 2L,
                            fields = character(), encoding = "raw",
                            endian = "little", detached = FALSE,
                            what = "integer") {
  vals <- as.vector(arr)
  con <- rawConnection(raw(0), "wb")
  writeBin(if (what == "integer") as.integer(vals) else as.numeric(vals), con,
           size = size, endian = endian)
  data <- rawConnectionValue(con)
  close(con)
  if (encoding == "gzip") data <- memCompress(data, "gzip")
  hdr <- c("NRRD0004", "# test file", paste0("type: ", type),
           paste0("dimension: ", length(dim(arr))),
           paste0("sizes: ", paste(dim(arr), collapse = " ")),
           paste0("endian: ", endian), paste0("encoding: ", encoding), fields)
  if (encoding == "gzip") {
    # memCompress writes a zlib stream; write a real gzip member instead
    tmp <- tempfile()
    gz <- gzfile(tmp, "wb")
    con <- rawConnection(raw(0), "wb")
    writeBin(if (what == "integer") as.integer(vals) else as.numeric(vals), con,
             size = size, endian = endian)
    writeBin(rawConnectionValue(con), gz)
    close(con)
    close(gz)
    data <- readBin(tmp, "raw", file.size(tmp))
    unlink(tmp)
  }
  if (detached) {
    dfile <- sub("\\.nhdr$", ".raw", path)
    hdr <- c(hdr, paste0("data file: ", basename(dfile)))
    writeLines(hdr, path)
    writeBin(data, dfile)
  } else {
    writeBin(c(charToRaw(paste0(paste(hdr, collapse = "\n"), "\n\n")), data), path)
  }
  invisible(path)
}
