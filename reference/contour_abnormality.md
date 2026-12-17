# External Contour Abnormality Along a Vessel

Flags sections of a vessel whose diameter bulges beyond what its own
course predicts: the CT sign of an external contour abnormality
(pseudoaneurysm, contained rupture) that separates minimal aortic injury
and intimal flaps from pseudoaneurysm in the blunt aortic injury grades
(Starnes et al. 2012; Gunn et al. 2014; see
[`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md)).

## Usage

``` r
contour_abnormality(
  profile,
  branch = 1,
  reference = c("taper", "aorta"),
  z_threshold = 3,
  degree = 2L,
  sd_floor_mm = NULL,
  min_extent_mm = 2,
  scale = TRUE
)
```

## Arguments

- profile:

  Tibble from
  [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md).

- branch:

  Integer. Branch to analyse. Default 1.

- reference:

  Character. `"taper"` (default) or `"aorta"`.

- z_threshold:

  Numeric. Default 3.

- degree:

  Integer. Polynomial degree of the taper fit. Default 2.

- sd_floor_mm:

  Numeric. Smallest residual scale (mm). Default the sampling resolution
  of the profile, at least 0.25 mm.

- min_extent_mm:

  Numeric. Shortest abnormal segment. Default 2.

- scale:

  Logical. Scale the aortic reference to the patient. Default `TRUE`.

## Value

The rows of `profile` for the branch with added columns `expected_mm`,
`z`, `ellipticity_z` and `abnormal`. Attributes: `segments` (tibble with
`start_mm`, `end_mm`, `extent_mm`, `max_z`, `max_diameter_mm`) and
`external_contour_abnormality` (logical: any segment).

## Details

The expected diameter at each section comes from

- `reference = "taper"` (default): a robust polynomial fit (Tukey
  bisquare, `degree` 2 by default) of the equivalent diameter against
  arc length of the same branch. Arteries taper smoothly, so a focal
  bulge stands out from the fit while the bulge itself hardly moves it.
  The residual scale is the median absolute deviation of the residuals,
  at least `sd_floor_mm`.

- `reference = "aorta"`: the normal aortic diameter along the aorta from
  [`vsc_aorta_reference()`](https://cttir.github.io/vascimagR/reference/vsc_aorta_reference.md),
  scaled to the patient (by the median ratio of measured to reference
  diameter, when `scale = TRUE`), with the reference standard deviation.
  The branch must run along the whole aorta from the root to the
  bifurcation, as the TotalSegmentator `aorta` mask does.

A section is abnormal when its diameter z-score exceeds `z_threshold` or
its ellipticity exceeds its robust baseline by `z_threshold` residual
scales (an eccentric bulge widens one diameter only). Runs of abnormal
sections at least `min_extent_mm` long form the segments. Branch ends
and bifurcations can also bulge (the mask flares at a branch origin), so
look at the flagged positions on a CPR before calling them injuries.

The z-threshold, the residual-scale floor and the minimum extent are
tuning constants of this method, not values from the clinical
literature, and should be reported with results.

## References

Starnes BW, Lundgren RS, Gunn M, et al. (2012). A new classification
scheme for treating blunt aortic injury. *Journal of Vascular Surgery*
55(1):47-54.
[doi:10.1016/j.jvs.2011.07.073](https://doi.org/10.1016/j.jvs.2011.07.073)

Gunn ML, Lehnert BE, Lungren RS, et al. (2014). Minimal aortic injury of
the thoracic aorta: imaging appearances and outcome. *Emergency
Radiology* 21(3):227-233.
[doi:10.1007/s10140-013-1187-8](https://doi.org/10.1007/s10140-013-1187-8)

## See also

[`vsc_aorta_reference()`](https://cttir.github.io/vascimagR/reference/vsc_aorta_reference.md),
[`detect_pseudoaneurysm()`](https://cttir.github.io/vascimagR/reference/detect_pseudoaneurysm.md),
[`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md)

## Examples

``` r
ves <- vsc_example("aorta", "vessels")
cl <- vessel_centerline(ves, label = 1)
prof <- vessel_profile(ves, cl, label = 1, resolution_mm = 1)
ca <- contour_abnormality(prof)
attr(ca, "segments")
#> # A tibble: 1 × 5
#>   start_mm end_mm extent_mm max_z max_diameter_mm
#>      <dbl>  <dbl>     <dbl> <dbl>           <dbl>
#> 1     146.   158.      11.9  3.44            33.3
plot_vessel_profile(ca)
```
