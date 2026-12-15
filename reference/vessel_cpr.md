# Curved Planar Reformation Along a Vessel

Resamples a CT image along a vessel centerline so that the whole vessel
appears in one image, the standard way to read CT angiography of a
tortuous artery.

## Usage

``` r
vessel_cpr(
  image,
  centerline,
  branch = 1,
  type = c("straightened", "projected"),
  width_mm = NULL,
  resolution_mm = NULL,
  angle = 0,
  view = c(0, -1, 0),
  pixdim = NULL
)
```

## Arguments

- image:

  CT image (`vsc_image`, NIfTI path or array).

- centerline:

  A `vsc_centerline` on the grid of `image`.

- branch:

  Integer. Branch to reformat. Default 1.

- type:

  Character. `"straightened"` (default) or `"projected"`.

- width_mm:

  Numeric. Width of the image across the vessel. Default six times the
  largest radius of the branch, at least 20 mm.

- resolution_mm:

  Numeric. Pixel size of the reformation. Default the smallest voxel
  dimension.

- angle:

  Numeric. Rotation of the sampling line about the tangent, in degrees
  (straightened only). Default 0.

- view:

  Numeric vector of length 3. Viewing direction for `"projected"` (world
  RAS). Default `c(0, -1, 0)` (from anterior).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A `vsc_cpr`: list with `data` (matrix: rows along the vessel, columns
across), `row_mm`, `col_mm` (coordinates in mm), `type` and, for
straightened images, `arc_mm` per row.

## Details

- `type = "straightened"`: each row of the image is a line through a
  centerline point, orthogonal to the vessel, in the direction of the
  rotation-minimising normal of the centerline turned by `angle` degrees
  about the tangent. The vessel becomes a straight band; rows are spaced
  by the arc length, so lengths along the vessel are true. Turn `angle`
  (e.g. 0, 45, 90, 135) to look at the wall from other sides.

- `type = "projected"`: the classic curved planar reformation with a
  fixed viewing direction (`view`, default anterior to posterior). Each
  centerline point is projected onto the screen plane and a line through
  it, parallel to the screen's horizontal axis, is sampled. The vessel
  keeps its course as seen from the viewing direction; lengths along it
  are foreshortened where it runs towards the viewer.

Values are interpolated trilinearly; samples outside the image are `NA`.

## References

Kanitsar A, Fleischmann D, Wegenkittl R, Felkel P, Gröller ME (2002).
CPR - curved planar reformation. *Proceedings of IEEE Visualization
2002*, 37-44.
[doi:10.1109/VISUAL.2002.1183754](https://doi.org/10.1109/VISUAL.2002.1183754)

## See also

[`plot_cpr()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md),
[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)

## Examples

``` r
ct <- vsc_example("carotid")
cl <- vessel_centerline(vsc_example("carotid", "vessels"), label = 2)
cpr <- vessel_cpr(ct, cl)
plot_cpr(cpr)
```
