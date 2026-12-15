# Multiphase Dynamics of Contrast Extravasation

Separates active bleeding from contained vascular injuries
(pseudoaneurysm, arteriovenous fistula) on multiphase CT, following the
imaging definitions of the 2018 AAST organ injury scale (Kozar et al.
2018, read via secondary sources): a contained vascular injury is a
focal collection of vascular contrast that *decreases* in attenuation on
later phases (it washes out with the blood pool), active bleeding is
vascular contrast that *increases* in size or attenuation on later
phases (it pools).

## Usage

``` r
extravasation_dynamics(
  images,
  aorta_hu = NULL,
  ...,
  min_growth = 0.2,
  min_hu_change = 10,
  match_mm = 3
)
```

## Arguments

- images:

  Named list of CT images (`vsc_image`, NIfTI paths or arrays) in
  temporal order, e.g. `list(arterial = , portal = , delayed = )`.

- aorta_hu:

  Numeric vector or `NULL`: aortic attenuation per phase, passed to
  [`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
  with `relative`.

- ...:

  Further arguments to
  [`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
  (e.g. `exclude`, `organs`, `relative`).

- min_growth:

  Numeric. Default 0.2 (20 %).

- min_hu_change:

  Numeric. Default 10 HU.

- match_mm:

  Numeric. Default 3.

## Value

Tibble with one row per lesion: `lesion`, `class`, per phase
`volume_ml_<phase>` and `hu_<phase>`, `growth` (last over first volume),
`hu_change` (last minus first), and when available
`perimeter_change_pct` and `avce_class`. Attribute `mask`: lesion
regions numbered as in `lesion`.

## Details

Candidates are detected in every phase with
[`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
(all further arguments go there). Candidates of different phases that
overlap, after dilation by `match_mm`, are one lesion. For each lesion
the function reports, per phase, the detected volume and the mean
attenuation over the lesion's region (the union of its candidates over
all phases, so that the attenuation of the same place is compared). It
then compares the first with the last phase:

- `"active_bleeding"`: the volume grows by at least `min_growth`
  (relative) or the attenuation rises by at least `min_hu_change` while
  the volume does not shrink;

- `"contained_vascular_injury"`: the attenuation falls by at least
  `min_hu_change` and the volume does not grow;

- `"indeterminate"`: neither.

When phases named `"arterial"` and `"portal"` are present, the percent
change of the perimeter of the largest axial section from the arterial
to the portal venous phase and its class by
[`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md)
(Chomchalerm et al. 2025) are added.

The phases must be on the same grid (same acquisition, or registered
beforehand). `min_growth`, `min_hu_change` and `match_mm` are tolerances
of this method for measurement noise, not values from the literature.

## References

Kozar RA, Crandall M, Shanmuganathan K, et al. (2018). Organ injury
scaling 2018 update: spleen, liver, and kidney. *Journal of Trauma and
Acute Care Surgery* 85(6):1119-1122.
[doi:10.1097/TA.0000000000002058](https://doi.org/10.1097/TA.0000000000002058)

Chomchalerm G, et al. (2025). Rapid, moderate, or slow bleeding? CT
analysis of abdominopelvic active vascular contrast extravasation
classes and mortality outcomes. *European Radiology* 35(11):6669-6681.
[doi:10.1007/s00330-025-11693-z](https://doi.org/10.1007/s00330-025-11693-z)

## See also

[`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md),
[`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md),
[`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md)

## Examples

``` r
ph <- c("arterial", "portal", "delayed")
imgs <- stats::setNames(lapply(ph, function(p) vsc_example("spleen", phase = p)), ph)
ves <- vsc_example("spleen", "vessels")
organs <- ves
organs$data[!organs$data %in% 4:6] <- 0L
#> Error in `*tmp*`$data: $ operator is invalid for atomic vectors
vessels <- ves
vessels$data[!vessels$data %in% 1:3] <- 0L
#> Error in `*tmp*`$data: $ operator is invalid for atomic vectors
dyn <- extravasation_dynamics(imgs, exclude = vessels, organs = organs)
dyn[, c("lesion", "class", "growth", "hu_change")]
#> # A tibble: 1 × 4
#>   lesion class           growth hu_change
#>    <int> <chr>            <dbl>     <dbl>
#> 1      1 active_bleeding   13.2      135.
vsc_example_truth("bleeding")
#> # A tibble: 12 × 6
#>    phase    lesion          volume_ml    hu inside_spleen_ml class              
#>    <chr>    <chr>               <dbl> <dbl>            <dbl> <chr>              
#>  1 arterial pseudoaneurysm      0.88    300            0.88  contained_vascular…
#>  2 arterial active bleeding     0.264   250            0.064 active_bleeding    
#>  3 arterial haemoperitoneum    74.0      40           NA     NA                 
#>  4 arterial sentinel clot       1.50     62           NA     NA                 
#>  5 portal   pseudoaneurysm      0.88    165            0.88  contained_vascular…
#>  6 portal   active bleeding     1.43    220            0.472 active_bleeding    
#>  7 portal   haemoperitoneum    73.3      40           NA     NA                 
#>  8 portal   sentinel clot       1.50     62           NA     NA                 
#>  9 delayed  pseudoaneurysm      0.88    115            0.88  contained_vascular…
#> 10 delayed  active bleeding     4.12    190            1.49  active_bleeding    
#> 11 delayed  haemoperitoneum    71.7      40           NA     NA                 
#> 12 delayed  sentinel clot       1.50     62           NA     NA                 
```
