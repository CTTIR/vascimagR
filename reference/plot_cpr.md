# Plot a Curved Planar Reformation or a Maximum Intensity Projection

`plot_cpr()` draws a reformation from
[`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md)
with a CT window. `plot_mip()` draws a maximum intensity projection
(MIP) of a CT angiogram along one axis, the overview image of CTA,
optionally with a mask outline and the projected centerline.

## Usage

``` r
plot_cpr(cpr, window = "angio", marks = NULL)

plot_mip(
  image,
  axis = c("coronal", "sagittal", "axial"),
  window = "angio",
  mask = NULL,
  centerline = NULL,
  slab = NULL,
  pixdim = NULL
)
```

## Arguments

- cpr:

  A `vsc_cpr` from
  [`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md).

- window:

  Numeric vector `c(level, width)` in HU, or a preset: `"angio"` (level
  200, width 700; a common display setting for CT angiography),
  `"soft_tissue"` (level 50, width 400) or `"bone"` (level 500, width
  2000).

- marks:

  Numeric or `NULL`. Row positions (arc length in mm for a straightened
  CPR) to mark, e.g. the narrowest point.

- image:

  CT image (`vsc_image`, NIfTI path or array).

- axis:

  Character. Projection direction: `"coronal"` (default, along
  anterior-posterior), `"sagittal"` or `"axial"`.

- mask:

  Optional label map on the grid of `image`; its projected outline is
  drawn.

- centerline:

  Optional `vsc_centerline` on the grid of `image`, drawn as projected
  lines (one colour per branch).

- slab:

  Integer vector of length 2 or `NULL`. Range of slices (in RAS order
  along the projection axis) to project; `NULL` uses all.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot.

## Examples

``` r
ct <- vsc_example("aorta")
cl <- vessel_centerline(vsc_example("aorta", "vessels"), label = 1)
plot_cpr(vessel_cpr(ct, cl))

plot_mip(ct, centerline = cl)
```
