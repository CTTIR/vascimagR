# Is a Bleed Contained Within an Organ?

Measures how much of each bleeding lesion lies inside an organ (spleen,
liver, kidney) and whether it extends beyond it. In the 2018 AAST organ
injury scale this decides between grades: for the spleen, a vascular
injury or active bleeding confined within the capsule is grade IV and
active bleeding beyond the spleen into the peritoneum grade V; for the
liver, contained within the parenchyma is grade III and beyond it grade
IV; for the kidney, contained within Gerota's fascia is grade III and
beyond it grade IV (Kozar et al. 2018, via secondary sources; see
[`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md)).

## Usage

``` r
bleed_containment(
  lesion,
  organ,
  label = NULL,
  margin_mm = NULL,
  min_outside_ml = 0.01,
  by = c("label", "component"),
  pixdim = NULL
)
```

## Arguments

- lesion:

  Lesion mask or label map (each label, or each connected part when
  `by = "component"`, is one lesion), e.g. the `mask` attribute of
  [`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md).

- organ:

  Organ mask on the same grid.

- label:

  Integer or `NULL`. Organ label(s) in a label map.

- margin_mm:

  Numeric. Default the largest voxel dimension.

- min_outside_ml:

  Numeric. Volume outside the dilated organ needed to call a lesion
  extending beyond it. Default 0.01 mL (10 mm^3).

- by:

  Character. `"label"` (default) or `"component"`.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per lesion: `lesion`, `volume_ml`, `inside_ml`,
`outside_ml`, `fraction_inside` and `extends_beyond`.

## Details

The organ mask is dilated by `margin_mm` first, so that a lesion at the
capsule, whose voxels partly fall outside a tight organ mask, still
counts as inside. For the kidney, pass a mask of the perirenal space
(Gerota's fascia) rather than of the kidney if one is available; a
kidney mask with a margin is only an approximation of it.

## References

Kozar RA, Crandall M, Shanmuganathan K, et al. (2018). Organ injury
scaling 2018 update: spleen, liver, and kidney. *Journal of Trauma and
Acute Care Surgery* 85(6):1119-1122.
[doi:10.1097/TA.0000000000002058](https://doi.org/10.1097/TA.0000000000002058)

## Examples

``` r
ves <- vsc_example("spleen", "vessels")
inj <- vsc_example("spleen", "mask", phase = "delayed")
bleed_containment(inj, ves, label = 4)
#> # A tibble: 4 × 6
#>   lesion volume_ml inside_ml outside_ml fraction_inside extends_beyond
#>    <int>     <dbl>     <dbl>      <dbl>           <dbl> <lgl>         
#> 1      1      0.88     0.88        0              1     FALSE         
#> 2      4      4.12     2.01        2.11           0.487 TRUE          
#> 3      6     71.7     13.0        58.7            0.181 TRUE          
#> 4      7      1.50     0.304       1.2            0.202 TRUE          
```
