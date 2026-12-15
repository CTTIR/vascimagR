# Detect Candidate Active Extravasation of Contrast

Finds focal collections of vascular-density contrast outside the
vessels: candidates for active extravasation, pseudoaneurysms and
arteriovenous fistulas on contrast-enhanced CT. A voxel is a candidate
when

## Usage

``` r
detect_extravasation(
  image,
  exclude = NULL,
  search = NULL,
  organs = NULL,
  window = c(85, 370),
  aorta_hu = NULL,
  relative = NULL,
  organ_excess_hu = 40,
  bone_hu = 700,
  bone_margin_mm = 2,
  exclude_margin_mm = 1,
  min_volume_ml = 0.05,
  pixdim = NULL
)
```

## Arguments

- image:

  CT image (`vsc_image`, NIfTI path or array) in HU.

- exclude:

  Optional mask or label map (all non-zero voxels) to exclude, on the
  grid of `image`; or a list of them.

- search:

  Optional mask restricting the search.

- organs:

  Optional organ label map (see Details).

- window:

  Numeric vector of length 2. HU range. Default `c(85, 370)`.

- aorta_hu:

  Numeric or `NULL`. Aortic attenuation of this series (e.g. from
  [`roi_hu()`](https://cttir.github.io/vascimagR/reference/roi_hu.md)).

- relative:

  Numeric or `NULL`. Lower bound as a fraction of `aorta_hu`.

- organ_excess_hu:

  Numeric. Default 40.

- bone_hu:

  Numeric. Default 700.

- bone_margin_mm, exclude_margin_mm:

  Numeric. Defaults 2 and 1 mm.

- min_volume_ml:

  Numeric. Default 0.05.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per candidate, largest first: `component`,
`volume_ml`, `mean_hu`, `max_hu`, `organ` (label of the organ holding
most of it, `NA` outside), `x`, `y`, `z` (centroid), and in the largest
axial section `axial_area_mm2`, `axial_perimeter_mm`, `max_length_mm`,
`min_length_mm`. Attribute `mask`: a `vsc_image` with the candidates
numbered as in `component`.

## Details

- its attenuation is inside `window` (default 85-370 HU, the range of
  active extravasation quoted by Lubner et al. 2007, secondary source:
  the original table was not checked) and, when `aorta_hu` and
  `relative` are given, at least `relative * aorta_hu` (extravasated
  contrast is near arterial density: Willmann et al. 2002 measured a
  mean of 155 HU against 199 HU in the aorta);

- it is not in `exclude` (vessel masks, the renal collecting system and
  bladder with excreted contrast, enhancing bowel) dilated by
  `exclude_margin_mm`;

- it is not bone: voxels above `bone_hu`, with the cancellous bone they
  enclose in each axial slice, dilated by `bone_margin_mm`;

- it is inside `search` (e.g. the abdominal cavity) when given;

- inside an organ of `organs` (a label map, e.g. spleen, liver,
  kidneys), it exceeds the median attenuation of that organ by at least
  `organ_excess_hu`, so that enhancing parenchyma is not a candidate.

Connected candidates (26-neighbourhood) of at least `min_volume_ml` are
kept. For each, the table also gives the area, perimeter and the largest
and smallest caliper width in its largest axial section, the
two-dimensional measures of active extravasation on which the dynamics
classes of Chomchalerm et al. (2025) are based (see
[`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md)).

`organ_excess_hu`, `bone_hu`, the margins and `min_volume_ml` are tuning
constants of this detector, not clinical thresholds. No open CT dataset
has voxel masks of traumatic extravasation (December 2026): the detector
is checked on the phantoms, and the script
`validation/v7-rsna-extravasation.R` calibrates it against the
slice-level labels of the RSNA 2023 abdominal trauma data.

## References

Lubner M, Menias C, Rucker C, et al. (2007). Blood in the belly: CT
findings of hemoperitoneum. *RadioGraphics* 27(1):109-125.
[doi:10.1148/rg.271065042](https://doi.org/10.1148/rg.271065042)

Willmann JK, Roos JE, Platz A, et al. (2002). Multidetector CT:
detection of active hemorrhage in patients with blunt abdominal trauma.
*American Journal of Roentgenology* 179(2):437-444.
[doi:10.2214/ajr.179.2.1790437](https://doi.org/10.2214/ajr.179.2.1790437)

Chomchalerm G, et al. (2025). Rapid, moderate, or slow bleeding? CT
analysis of abdominopelvic active vascular contrast extravasation
classes and mortality outcomes. *European Radiology* 35(11):6669-6681.
[doi:10.1007/s00330-025-11693-z](https://doi.org/10.1007/s00330-025-11693-z)

## See also

[`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md),
[`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md)

## Examples

``` r
ct <- vsc_example("spleen", phase = "portal")
ves <- vsc_example("spleen", "vessels")
organs <- ves
organs$data[!organs$data %in% 4:6] <- 0L      # spleen, liver, kidney
#> Error in `*tmp*`$data: $ operator is invalid for atomic vectors
vessels <- ves
vessels$data[!vessels$data %in% 1:3] <- 0L
#> Error in `*tmp*`$data: $ operator is invalid for atomic vectors
ae <- detect_extravasation(ct, exclude = vessels, organs = organs)
ae
#> # A tibble: 1 × 12
#>   component volume_ml mean_hu max_hu organ     x     y     z axial_area_mm2
#>       <int>     <dbl>   <dbl>  <int> <int> <dbl> <dbl> <dbl>          <dbl>
#> 1         1      0.96    220.    248    NA -89.6 -26.2 -28.8            116
#> # ℹ 3 more variables: axial_perimeter_mm <dbl>, max_length_mm <dbl>,
#> #   min_length_mm <dbl>
```
