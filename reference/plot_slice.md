# Plot an Image Slice with an Optional Lesion Mask

Draws one slice of a CT with ggplot2, optionally with a lesion label map
on top. CT is shown in a display window: `"angio"` (width 700, level 200
HU), for contrast-enhanced vessels and extravasated contrast,
`"soft_tissue"` (width 400, level 40 HU), for haematoma and organs, or
`"bone"` (width 2800, level 600 HU). These are display conventions, not
measurement thresholds. Images are shown in radiological convention: the
patient's right on the left of the picture, anterior at the top (axial)
and superior at the top (coronal, sagittal).

## Usage

``` r
plot_slice(
  img,
  mask = NULL,
  slice = NULL,
  plane = c("axial", "coronal", "sagittal"),
  window = c("angio", "soft_tissue", "bone", "none"),
  labels = vsc_labels("vascimagR"),
  alpha = 0.5,
  pixdim = NULL
)
```

## Arguments

- img:

  The image: a `vsc_image`, a NIfTI path, or an array (then `pixdim` is
  needed).

- mask:

  Optional label map of the same size (same forms as `img`).

- slice:

  Integer. Slice index along the plane's axis of the image in RAS order
  (see
  [`reorient_ras()`](https://cttir.github.io/vascimagR/reference/reorient_ras.md);
  for RAS files the same as the file's index). Default: the slice with
  the largest lesion area if `mask` is given, else the middle slice.

- plane:

  Character. `"axial"` (default), `"coronal"` or `"sagittal"`. Images in
  any storage orientation are first put in RAS order with
  [`reorient_ras()`](https://cttir.github.io/vascimagR/reference/reorient_ras.md),
  so the patient's right is always on the left of the picture; letters
  at the edges show the orientation.

- window:

  Character. CT window: `"angio"` (default), `"soft_tissue"`, `"bone"`,
  or `"none"` for the full intensity range.

- labels:

  Tibble with `label` and `name` for the mask legend. Default
  `vsc_labels("vascimagR")`.

- alpha:

  Numeric. Opacity of the mask. Default 0.5.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Examples

``` r
ct <- vsc_example("spleen", "image", phase = "portal")
mask <- vsc_example("spleen", "mask", phase = "portal")
plot_slice(ct)

plot_slice(ct, mask, window = "soft_tissue")
```
