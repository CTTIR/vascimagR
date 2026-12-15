# Read an NRRD Image

Reads a NRRD file (`.nrrd`, or a detached header `.nhdr` with its data
file) in pure R and returns a `vsc_image` with RAS world coordinates in
mm, like
[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md).
NRRD is the format of 3D Slicer and of several open vascular datasets
(e.g. the aortic vessel tree set of Radl et al. 2022 and the Graz type B
dissection set of Mayer et al. 2024).

## Usage

``` r
read_nrrd(path, volume = NULL)
```

## Arguments

- path:

  Character. Path to a `.nrrd` or `.nhdr` file.

- volume:

  Integer or `NULL`. For a 4D multi-volume image (not a segmentation),
  the volume to read.

## Value

A `vsc_image` (see
[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md))
with attributes `"nrrd"` (the header fields as a named list) and, for 3D
Slicer segmentations, `"segments"`.

## Details

Supported: `raw` and `gzip` encodings; sample types from 8 to 32-bit
integers, `float` and `double`; little and big endian;
`space directions` with `space origin` in any of the three-letter
anatomical spaces (e.g. `left-posterior-superior`, the DICOM convention,
which is turned into RAS by flipping x and y), or plain `spacings` (then
the image is assumed to be stored in RAS). `byte skip` and `line skip`
are honoured.

A 4D file whose extra axis is non-spatial (`kinds` `list`, `vector` or
similar, `space directions` `none`) is either a 3D Slicer segmentation
with overlapping layers, which is merged into one label map (see below),
or a multi-volume image, of which `volume` picks one.

3D Slicer segmentation files (`.seg.nrrd`) keep the segment names and
label values in `Segment<N>_Name`, `Segment<N>_LabelValue` and
`Segment<N>_Layer` keys. They are returned as the attribute
`"segments"`, a tibble with `segment` (0-based Slicer index), `name`,
`label` (the value of the segment in the returned label map) and
`layer`. With a single layer, `label` is the stored label value; with
several layers each segment is given its own label `segment + 1` and
where layers overlap the later segment wins (with a message).

## References

Radl L, Jin Y, Pepe A, et al. (2022). AVT: multicenter aortic vessel
tree CTA dataset collection with ground truth segmentation masks. *Data
in Brief* 40:107801.
[doi:10.1016/j.dib.2022.107801](https://doi.org/10.1016/j.dib.2022.107801)

## See also

[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)
for NIfTI,
[`read_dicom_series()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
for DICOM.

## Examples

``` r
f <- tempfile(fileext = ".nrrd")
hdr <- c("NRRD0004", "type: short", "dimension: 3",
         "space: left-posterior-superior", "sizes: 4 3 2",
         "space directions: (0.8,0,0) (0,0.8,0) (0,0,2.5)",
         "space origin: (10,20,-50)", "endian: little",
         "encoding: raw", "")
con <- file(f, "wb")
writeLines(hdr, con, sep = "\n")
writeBin(as.integer(1:24), con, size = 2, endian = "little")
close(con)
img <- read_nrrd(f)
img
#> <vsc_image> 4 x 3 x 2 voxels of 0.8 x 0.8 x 2.5 mm; values 1 to 24
#> File: /tmp/RtmpnCFOEo/file1c6d724bdc0a.nrrd
img$affine   # x and y flipped from LPS to RAS
#>      [,1] [,2] [,3] [,4]
#> [1,] -0.8  0.0  0.0  -10
#> [2,]  0.0 -0.8  0.0  -20
#> [3,]  0.0  0.0  2.5  -50
#> [4,]  0.0  0.0  0.0    1
unlink(f)
```
