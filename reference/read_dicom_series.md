# Read a DICOM CT Series or a DICOM Segmentation in R

Pure-R readers for DICOM images, so that CT angiography and multiphase
CT can be analysed without dcm2niix or Python.

## Usage

``` r
dicom_series_table(dir)

read_dicom_series(
  path,
  series_uid = NULL,
  acquisition = NULL,
  spacing_tolerance = 0.01
)

read_dicom_seg(
  file,
  reference,
  match = c("position", "source"),
  outside = c("error", "drop")
)
```

## Arguments

- dir:

  Character. Folder searched recursively for DICOM files.

- path:

  Character. A folder (searched recursively) or a vector of DICOM file
  paths.

- series_uid:

  Character or `NULL`. The SeriesInstanceUID to read when `path` holds
  several series.

- acquisition:

  Integer or `NULL`. The AcquisitionNumber to read when the series holds
  several acquisitions of the same slices (e.g. two contrast phases
  stored in one series).

- spacing_tolerance:

  Numeric. Largest allowed deviation of a slice step from the median
  step, as a fraction of it. Default 0.01. Series with gaps or
  overlapping acquisitions give an error.

- file:

  Character. Path to a DICOM Segmentation file.

- reference:

  A `vsc_image` read with `read_dicom_series()` from the series the
  segmentation refers to.

- match:

  Character. How frames are placed: `"position"` (default) on the
  reference slice at the frame's position; `"source"` only frames
  derived from an image of `reference` (by the referenced SOP instance
  UID of each frame), placed by position. Use `"source"` when a series
  holds several acquisitions and the segmentation was drawn on images of
  more than one of them; frames of the other acquisitions then count as
  outside.

- outside:

  Character. What to do with segmentation frames that hold foreground
  but lie off the slices of `reference`: `"error"` (default) or `"drop"`
  (with a warning). Empty frames off the grid are ignored.

## Value

`dicom_series_table()`: tibble with `series_uid`, `study_uid`,
`patient_id`, `modality`, `series_number`, `description`, `series_time`,
`contrast` (ContrastBolusAgent), `n_files`, `n_acquisitions` (distinct
AcquisitionNumber values), `acquisitions` (those values,
comma-separated) and `folder`.

`read_dicom_series()`: a `vsc_image` with attribute `"series"` (a
one-row tibble with `series_uid`, `description`, `series_time`,
`contrast`, `n_slices`, `slice_spacing`, `acquisition` and
`transfer_syntax`) and attribute `"slices"` (one row per slice: `slice`,
`sop_uid`, `instance`, `acquisition`, `acquisition_time`
(AcquisitionTime as stored, `HHMMSS.FFFFFF`), `position_mm` along the
slice normal).

`read_dicom_seg()`: a label-map `vsc_image` on the grid of `reference`
with attribute `"segments"`, a tibble with `segment`, `label` (value in
the map), `name` (SegmentLabel), `description`, `property` (segmented
property type), `algorithm_type` and `n_voxels`, and attribute
`"referenced_series"`.

## Details

- `dicom_series_table()` lists the series in a folder tree, one row per
  series, reading only the start of each file (the header before the
  pixel data).

- `read_dicom_series()` reads the slices of one series into a
  `vsc_image` in Hounsfield units (rescale slope and intercept applied
  per slice). Slices are sorted by their position along the slice
  normal; the voxel-to-world matrix is built from the image position,
  orientation and pixel spacing and turned from the DICOM patient
  coordinates (LPS) into RAS, as for NIfTI. The slice step is taken from
  the first to the last position, so a gantry tilt stays a shear of the
  affine (see
  [`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)).

- `read_dicom_seg()` reads a DICOM Segmentation object (binary or
  fractional) onto the grid of the image it was drawn on, as a label map
  whose values are the segment numbers.

Supported transfer syntaxes: implicit and explicit VR little endian
(uncompressed) and RLE Lossless. JPEG, JPEG-LS, JPEG 2000 and deflated
files give an error; convert them with
[`convert_dcm2niix()`](https://cttir.github.io/vascimagR/reference/convert_dcm2niix.md)
and read the NIfTI with
[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md).
Single-frame images with one sample per pixel (CT, MR) are read;
enhanced multi-frame CT is not supported.

In `read_dicom_seg()` each frame is placed on the reference slice whose
position along the slice normal is nearest; a frame further than half a
slice from every slice, or with an orientation or in-plane position
other than the reference's, gives an error. Where segments overlap the
later segment wins and a message reports the number of voxels. A
fractional segmentation is thresholded at half its maximum value.

## See also

[`read_dicom_header()`](https://cttir.github.io/vascimagR/reference/read_dicom_header.md),
[`convert_dcm2niix()`](https://cttir.github.io/vascimagR/reference/convert_dcm2niix.md),
[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)

## Examples

``` r
f <- system.file("extdata", "dicom", "VSC001", "ses-01", "IM0001.dcm",
                 package = "vascimagR")
dicom_series_table(dirname(f))
#> # A tibble: 1 × 12
#>   series_uid study_uid patient_id modality series_number description series_time
#>   <chr>      <chr>     <chr>      <chr>            <int> <chr>       <chr>      
#> 1 1.2.826.0… 1.2.826.… SYNTH-0001 MR                   1 T2w_sag     NA         
#> # ℹ 5 more variables: contrast <chr>, n_files <int>, n_acquisitions <int>,
#> #   acquisitions <chr>, folder <chr>
if (FALSE) { # \dontrun{
tab <- dicom_series_table("ct_study")
ct <- read_dicom_series("ct_study", series_uid = tab$series_uid[1])
seg <- read_dicom_seg("ct_study/seg.dcm", reference = ct)
attr(seg, "segments")
} # }
```
