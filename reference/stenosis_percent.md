# Percent Luminal Narrowing

Finds the narrowest cross-section of a vessel in a profile from
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
and expresses its narrowing relative to a reference. The definition of
the reference matters, and the Denver (Biffl) grading scale does not
state one, so three are offered:

## Usage

``` r
stenosis_percent(
  profile,
  branch = 1,
  method = c("nascet_like", "local_reference", "area"),
  diameter = c("equivalent", "min"),
  ref_offset_mm = 10,
  ref_length_mm = 10,
  distal = c("increasing", "decreasing"),
  trim_mm = 5,
  at_mm = NULL
)
```

## Arguments

- profile:

  Tibble from
  [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md).

- branch:

  Integer. Branch to analyse. Default 1.

- method:

  Character. `"nascet_like"` (default), `"local_reference"` or `"area"`.

- diameter:

  Character. `"equivalent"` (default) or `"min"`.

- ref_offset_mm, ref_length_mm:

  Numeric. Start (distance from the narrowest point) and length of the
  reference segment(s). Defaults 10 and 10 mm.

- distal:

  Character. Direction of blood flow along the arc length:
  `"increasing"` (default; the centerline starts proximally) or
  `"decreasing"`.

- trim_mm:

  Numeric. Length excluded at both ends. Default 5.

- at_mm:

  Numeric or `NULL`. Arc length to measure at.

## Value

One-row tibble: `branch`, `method`, `at_mm`, `x`, `y`, `z`, `minimum`
(diameter in mm or area in mm^2), `reference`, `percent` (negative
values mean the section is wider than the reference) and `n_reference`
(sections in the reference).

## Details

- `"nascet_like"`: \\(1 - d\_{min} / d\_{distal}) \times 100\\, with the
  reference diameter the median diameter of a segment of normal vessel
  distal to the narrowing (from `ref_offset_mm` to
  `ref_offset_mm + ref_length_mm` beyond it), as in the NASCET method
  for the carotid artery (North American Symptomatic Carotid
  Endarterectomy Trial Collaborators 1991; on CTA see Bartlett et al.
  2006).

- `"local_reference"`: the reference is the median diameter of the
  segments on both sides (proximal and distal) at the same distance.

- `"area"`: \\(1 - A\_{min} / A\_{ref}) \times 100\\ with
  cross-sectional areas and the two-sided reference.

Diameters are equivalent-circle diameters by default; `diameter = "min"`
uses the minimum caliper width, closer to a minimal lumen diameter on an
angiographic projection but noisier. The first and last `trim_mm` of the
branch are not searched (sections at the ends of a mask are unreliable).
Give `at_mm` to measure at a chosen position instead of the narrowest
one.

## References

North American Symptomatic Carotid Endarterectomy Trial Collaborators
(1991). Beneficial effect of carotid endarterectomy in symptomatic
patients with high-grade carotid stenosis. *New England Journal of
Medicine* 325(7):445-453.
[doi:10.1056/NEJM199108153250701](https://doi.org/10.1056/NEJM199108153250701)

Bartlett ES, Walters TD, Symons SP, Fox AJ (2006). Quantification of
carotid stenosis on CT angiography. *American Journal of Neuroradiology*
27(1):13-19.

Biffl WL, Moore EE, Offner PJ, et al. (1999). Blunt carotid arterial
injuries: implications of a new grading scale. *Journal of Trauma*
47(5):845-853.
[doi:10.1097/00005373-199911000-00004](https://doi.org/10.1097/00005373-199911000-00004)

## See also

[`grade_biffl()`](https://cttir.github.io/vascimagR/reference/grade_biffl.md)

## Examples

``` r
car <- vsc_example("carotid", "vessels")
cl <- vessel_centerline(car, label = 2)
prof <- vessel_profile(car, cl, label = 2)
stenosis_percent(prof)
#> # A tibble: 1 × 10
#>   branch method      at_mm      x        y     z minimum reference percent
#>    <int> <chr>       <dbl>  <dbl>    <dbl> <dbl>   <dbl>     <dbl>   <dbl>
#> 1      1 nascet_like  46.1 -0.780 8.58e-59 -9.98    3.61      5.91    38.9
#> # ℹ 1 more variable: n_reference <int>
stenosis_percent(prof, method = "area")
#> # A tibble: 1 × 10
#>   branch method at_mm      x        y     z minimum reference percent
#>    <int> <chr>  <dbl>  <dbl>    <dbl> <dbl>   <dbl>     <dbl>   <dbl>
#> 1      1 area    46.1 -0.780 8.58e-59 -9.98    10.2      27.5    62.7
#> # ℹ 1 more variable: n_reference <int>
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
