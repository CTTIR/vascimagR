# Intimal Flap or Intraluminal Filling Defect

Finds low-attenuation structures inside an opacified vessel lumen, the
CT appearance of an intimal flap, a dissection membrane or an
intraluminal thrombus, and measures their length. The length separates
an intimal tear (\< 10 mm) from a large intimal flap (\>= 10 mm) in the
Harborview grades and grade I from grade II in the Vancouver grades (\>
1 cm), see
[`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md).

## Usage

``` r
flap_length(
  image,
  lumen,
  centerline = NULL,
  label = NULL,
  k = 3,
  rim_mm = NULL,
  min_voxels = 5L,
  close_mm = 0,
  pixdim = NULL
)
```

## Arguments

- image:

  CT angiogram (`vsc_image`, NIfTI path or array).

- lumen:

  Lumen mask on the grid of `image`.

- centerline:

  Optional `vsc_centerline` of the lumen.

- label:

  Integer or `NULL`. Label(s) of the lumen in a label map.

- k:

  Numeric. Default 3.

- rim_mm:

  Numeric. Default the largest voxel dimension.

- min_voxels:

  Integer. Default 5.

- close_mm:

  Numeric. Closing radius for the lumen mask. Default 0.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per candidate, largest first: `component`,
`n_voxels`, `volume_mm3`, `length_mm`, `arc_extent_mm`, `arc_start_mm`,
`arc_end_mm`, `branch`, `mean_hu`, `x`, `y`, `z` (centroid). Attributes
`lumen_hu` (median) and `lumen_sd` (robust SD), and `mask`, a
`vsc_image` with the candidates numbered as in `component`.

## Details

Voxels of the lumen mask are candidates when their attenuation is more
than `k` robust standard deviations (scaled median absolute deviation)
below the median attenuation of the lumen. Voxels within `rim_mm` of the
lumen edge are ignored, because partial volume with the vessel wall
darkens them everywhere. Candidate voxels are grouped into connected
parts (26-neighbourhood); parts with fewer than `min_voxels` voxels are
noise. Segmentations often leave the flap out of the lumen mask; then
close the mask first with `close_mm` (a ball of that radius), which
fills thin gaps such as the membrane between true and false lumen.

Each part is measured by its largest dimension (`length_mm`: the extent
along its first principal axis plus one voxel) and by its extent along
the centerline (`arc_extent_mm`, when a centerline is given). The
Harborview definition reads "length or width", so `length_mm` is the
value to grade with.

The constants `k`, `rim_mm` and `min_voxels` are tuning values of this
detector, not clinical thresholds; report them with results.

## References

Starnes BW, Lundgren RS, Gunn M, et al. (2012). A new classification
scheme for treating blunt aortic injury. *Journal of Vascular Surgery*
55(1):47-54.
[doi:10.1016/j.jvs.2011.07.073](https://doi.org/10.1016/j.jvs.2011.07.073)

Lamarche Y, Berger FH, Nicolaou S, et al. (2012). Vancouver simplified
grading system with computed tomographic angiography for blunt aortic
injury. *Journal of Thoracic and Cardiovascular Surgery* 144(2):347-354.
[doi:10.1016/j.jtcvs.2011.10.011](https://doi.org/10.1016/j.jtcvs.2011.10.011)

## Examples

``` r
ct <- vsc_example("aorta")
ves <- vsc_example("aorta", "vessels")
cl <- vessel_centerline(ves, label = 1)
fl <- flap_length(ct, ves, cl, label = 1)
fl
#> # A tibble: 1 × 12
#>   component n_voxels volume_mm3 length_mm arc_extent_mm arc_start_mm arc_end_mm
#>       <int>    <int>      <dbl>     <dbl>         <dbl>        <dbl>      <dbl>
#> 1         1      197        197      15.4          15.0         171.       185.
#> # ℹ 5 more variables: branch <int>, mean_hu <dbl>, x <dbl>, y <dbl>, z <dbl>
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
