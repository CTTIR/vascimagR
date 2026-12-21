# Diameter and Area Profile Along a Vessel

Measures the vessel lumen on planes orthogonal to the centerline at
every centerline point: cross-sectional area, the diameter of the circle
with the same area, the minimum and maximum diameter (minimum and
maximum caliper width over 36 directions) and the ellipticity (maximum
over minimum diameter). With a CT image it also gives the mean
attenuation of the cross-section.

## Usage

``` r
vessel_profile(
  mask,
  centerline,
  image = NULL,
  label = NULL,
  branch = NULL,
  plane_mm = NULL,
  resolution_mm = NULL,
  pixdim = NULL
)
```

## Arguments

- mask:

  Vessel lumen mask (`vsc_image`, NIfTI path or array), on the grid the
  centerline was computed from.

- centerline:

  A `vsc_centerline` from
  [`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md).

- image:

  Optional CT image on the same grid, for `mean_hu`.

- label:

  Integer or `NULL`. Label(s) of the vessel in a label map.

- branch:

  Integer vector or `NULL` (all branches).

- plane_mm:

  Numeric. Side length of the sampling plane. Default four times the
  largest centerline radius plus 4 voxels.

- resolution_mm:

  Numeric. Sampling step in the plane. Default half the smallest voxel
  dimension.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per centerline point: `branch`, `index`, `arc_mm`,
`x`, `y`, `z`, `area_mm2`, `eq_diameter_mm`, `min_diameter_mm`,
`max_diameter_mm`, `ellipticity`, `mean_hu` (`NA` without image) and
`truncated`. Attribute `resolution_mm`.

## Details

Each plane is a square grid of `plane_mm` x `plane_mm` sampled every
`resolution_mm`; the mask is interpolated trilinearly and thresholded at
0.5, which places the boundary between voxel centres as in the voxel
mask itself. Only the connected part of the section that contains the
centerline point (or the part nearest to it) is measured, so a
neighbouring vessel cut by the same plane does not count. A section with
no lumen at all has area 0 (an occlusion); a section that touches the
edge of the plane is flagged in `truncated` (enlarge `plane_mm`).
Sections near a bifurcation are oblique to the side branch and are best
ignored there.

## See also

[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md),
[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md),
[`plot_vessel_profile()`](https://cttir.github.io/vascimagR/reference/plot_vessel_profile.md)

## Examples

``` r
car <- vsc_example("carotid", "vessels")
cl <- vessel_centerline(car, label = 2)
prof <- vessel_profile(car, cl, label = 2)
prof[, c("arc_mm", "eq_diameter_mm", "ellipticity")]
#> # A tibble: 77 × 3
#>    arc_mm eq_diameter_mm ellipticity
#>     <dbl>          <dbl>       <dbl>
#>  1   0              6.02        1.11
#>  2   1.13           6.04        1.11
#>  3   2.01           6.01        1.11
#>  4   3.00           5.98        1.11
#>  5   4.00           5.97        1.11
#>  6   5.00           5.93        1.08
#>  7   6.00           5.98        1.10
#>  8   6.99           5.94        1.10
#>  9   7.99           5.98        1.10
#> 10   8.98           5.91        1.08
#> # ℹ 67 more rows
plot_vessel_profile(prof)
```
