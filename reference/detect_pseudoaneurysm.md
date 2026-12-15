# Detect Pseudoaneurysms and Other Outpouchings of a Vessel

Finds saccular pseudoaneurysms, contained ruptures and other
outpouchings of a vessel lumen and estimates their volume.

## Usage

``` r
detect_pseudoaneurysm(
  mask,
  centerline,
  profile = NULL,
  label = NULL,
  branch = NULL,
  z_threshold = 3,
  min_extent_mm = 2,
  min_volume_mm3 = 0,
  pixdim = NULL
)
```

## Arguments

- mask:

  Vessel lumen mask (`vsc_image`, NIfTI path or array) including the
  pseudoaneurysm sac.

- centerline:

  A `vsc_centerline` of the vessel.

- profile:

  Optional profile from
  [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md);
  computed when `NULL`.

- label:

  Integer or `NULL`. Label(s) of the vessel in a label map.

- branch:

  Integer vector or `NULL` (all branches).

- z_threshold, min_extent_mm:

  Passed to
  [`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md).
  Defaults 3 and 2 mm.

- min_volume_mm3:

  Numeric. Smallest outpouching reported. Default 0.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per candidate, largest first: `component`, `branch`,
`start_mm`, `end_mm`, `arc_mm` (section with the largest excess),
`volume_mm3`, `volume_ml`, `max_z`, `max_diameter_mm`,
`expected_diameter_mm` (at `arc_mm`), `x`, `y`, `z` (centerline point at
`arc_mm`). Attribute `mask`, a `vsc_image` with the candidate voxels
numbered as in `component`.

## Details

Outpouchings are the segments flagged by
[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md)
(taper reference): sections whose equivalent diameter or ellipticity is
well above the robust fit of the vessel's own course. Each segment is
widened on both sides as long as the section area stays above the
expected area, and its volume is the integral of the excess
cross-sectional area (measured minus expected area) over the arc length.
This volume does not depend on where exactly the centerline runs through
the sac (a large sac pulls the centerline towards it).

The `mask` attribute marks, for visual checks, the lumen voxels within
each segment that lie beyond the expected radius from the centerline;
near a large sac it is approximate for the reason above. Side branches
that are not part of the centerline (pruned stubs) and branch origins
are also outpouchings by this definition: compare the candidates with
the image.

## See also

[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md),
[`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)
for pseudoaneurysms of solid organs on multiphase CT

## Examples

``` r
ves <- vsc_example("carotid", "vessels")
cl <- vessel_centerline(ves, label = 2)
detect_pseudoaneurysm(ves, cl, label = 2)
#> # A tibble: 1 × 13
#>   component branch start_mm end_mm arc_mm volume_mm3 volume_ml max_z
#>       <int>  <int>    <dbl>  <dbl>  <dbl>      <dbl>     <dbl> <dbl>
#> 1         1      1     16.8   25.3   20.3       134.     0.134  12.5
#> # ℹ 5 more variables: max_diameter_mm <dbl>, expected_diameter_mm <dbl>,
#> #   x <dbl>, y <dbl>, z <dbl>
vsc_example_truth("geometry")
#> # A tibble: 20 × 6
#>    phantom structure            quantity              value unit    note        
#>    <chr>   <chr>                <chr>                 <dbl> <chr>   <chr>       
#>  1 tubes   straight tube        radius                  3   mm      NA          
#>  2 tubes   straight tube        length                 70   mm      NA          
#>  3 tubes   curved tube          radius                  4   mm      NA          
#>  4 tubes   curved tube          length                 83.8 mm      arc of 120 …
#>  5 tubes   curved tube          radius_of_curvature    40   mm      NA          
#>  6 carotid carotid              radius                  3   mm      outside the…
#>  7 carotid narrowing            minimum_radius          1.8 mm      NA          
#>  8 carotid narrowing            diameter_stenosis      40   percent concentric;…
#>  9 carotid narrowing            area_stenosis          64   percent NA          
#> 10 carotid narrowing            position_z            -10   mm      NA          
#> 11 carotid pseudoaneurysm       volume                173.  mm3     sac voxels …
#> 12 carotid pseudoaneurysm       position_z             15   mm      NA          
#> 13 carotid intramural haematoma volume                134.  mm3     NA          
#> 14 aorta   aorta                radius_proximal        15   mm      tapers line…
#> 15 aorta   aorta                radius_distal          11   mm      NA          
#> 16 aorta   aorta                length                246.  mm      centreline …
#> 17 aorta   intimal flap         length                 15   mm      z from -7 t…
#> 18 aorta   pseudoaneurysm       volume               1644   mm3     sac voxels …
#> 19 aorta   pseudoaneurysm       position_z             25   mm      NA          
#> 20 aorta   periaortic haematoma volume              16060   mm3     NA          
```
