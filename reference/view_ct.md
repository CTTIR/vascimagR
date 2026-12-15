# Explore Linked Slices and 3D Surfaces Offline

A self-contained HTML widget with linked axial, coronal and sagittal
planes of a CT (e.g. a CT angiogram), a rotatable surface of the
labelled injuries or structures, class toggles, window/level and
labelled keyboard controls. Clicking a plane moves the crosshair in the
other two. It uses Canvas 2D, needs no WebGL, and uploads no images. A
static mesh preview and volume table are included outside the canvas.

## Usage

``` r
view_ct(
  img,
  mask,
  labels = vsc_labels(),
  select = NULL,
  pixdim = NULL,
  window = c("angio", "soft_tissue", "bone", "none"),
  max_voxels = 2000000L,
  max_triangles = 200000L,
  width = NULL,
  height = "auto"
)
```

## Arguments

- img:

  Image as a `vsc_image`, NIfTI path, or array.

- mask:

  Label map on exactly the same physical grid.

- labels:

  Label/name data frame, as in
  [`injury_mesh()`](https://cttir.github.io/vascimagR/reference/injury_mesh.md).
  Default
  [`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md).

- select:

  Selected positive labels; default all foreground labels.

- pixdim:

  Voxel size in mm for plain arrays.

- window:

  Initial CT display window (`"angio"`, width 700 / level 200 HU;
  `"soft_tissue"`, 400 / 40; `"bone"`, 2800 / 600) or `"none"` for the
  full finite intensity range (e.g. for a label map). Window width and
  level can be changed in the viewer.

- max_voxels:

  Payload guard, default two million voxels. Larger volumes fail
  explicitly; crop/resample separately if appropriate.

- max_triangles:

  Explicit surface budget, passed to
  [`injury_mesh()`](https://cttir.github.io/vascimagR/reference/injury_mesh.md).

- width, height:

  Widget size; the four panels stack on narrow screens.

## Value

An `htmlwidget`. Save it offline with
[`htmlwidgets::saveWidget()`](https://rdrr.io/pkg/htmlwidgets/man/saveWidget.html).

## Details

Images are permuted/flipped to nearest RAS storage, not resampled. For
oblique or sheared acquisitions these remain native acquisition planes,
not true orthogonal anatomical reslices. The displayed world crosshair
uses the full affine; the in-plane parallelogram preserves shear. Slice
display uses radiological convention. Mesh vertices use world RAS mm.
Only the displayed intensities are linearly quantized to 16 bits; the
quantization interval is recorded in the widget. Original image data and
source-mask volumes are unchanged.

## Examples

``` r
if (requireNamespace("htmlwidgets", quietly = TRUE) &&
    requireNamespace("htmltools", quietly = TRUE) &&
    requireNamespace("jsonlite", quietly = TRUE)) {
  view_ct(vsc_example("aorta"), vsc_example("aorta", "mask"))
}
Static surface preview and source-mask volumes
Source-mask measurements; camera and window controls do not change these values.
    
Class
```
