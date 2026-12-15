# Denver (Biffl) Grade of Blunt Cerebrovascular Injury

Grades an injury of the carotid or vertebral artery on the Denver
grading scale of Biffl et al. (1999), with the wording of the scale as
printed in Table 2 of Burlew et al. (2012):

## Usage

``` r
grade_biffl(
  irregularity = FALSE,
  dissection = FALSE,
  narrowing_pct = NA_real_,
  thrombus = FALSE,
  flap = FALSE,
  pseudoaneurysm = FALSE,
  occlusion = FALSE,
  transection = FALSE
)
```

## Arguments

- irregularity:

  Logical. Irregularity of the vessel wall.

- dissection:

  Logical. Dissection or intramural haematoma.

- narrowing_pct:

  Numeric. Luminal narrowing in percent (0-100) caused by the
  dissection, haematoma or irregularity.

- thrombus:

  Logical. Intraluminal thrombus.

- flap:

  Logical. Raised intimal flap.

- pseudoaneurysm:

  Logical. Pseudoaneurysm.

- occlusion:

  Logical. Vessel occlusion.

- transection:

  Logical. Vessel transection.

## Value

Integer vector, 0 (no injury feature) to 5 (grade V); `NA` where the
grade cannot be decided.

## Details

- **I**: irregularity of the vessel wall, or a dissection or intramural
  haematoma with less than 25 % luminal narrowing;

- **II**: intraluminal thrombus or a raised intimal flap, or a
  dissection or intramural haematoma with 25 % or more luminal
  narrowing;

- **III**: pseudoaneurysm;

- **IV**: occlusion;

- **V**: transection (the 1999 original adds free extravasation; that
  text was not checked for this package).

The highest applicable grade is returned, so several lesions of one
vessel give the grade of the worst one (grade each vessel separately). A
wall irregularity with 25 % or more narrowing is graded II, as the
narrowing criterion of grade II applies to any intimal lesion here. A
dissection or intramural haematoma with unknown narrowing and no feature
of a higher grade gives `NA`; an irregularity alone gives I.

The scale does not say how the narrowing is measured (diameter or area,
which reference segment).
[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md)
offers a NASCET-like diameter ratio, a local reference and an area
ratio; report the method with the grade. The 2002 follow-up of Biffl et
al. labels the grades in short form without the 25 % threshold.

## References

Biffl WL, Moore EE, Offner PJ, Brega KE, Franciose RJ, Burch JM (1999).
Blunt carotid arterial injuries: implications of a new grading scale.
*Journal of Trauma* 47(5):845-853.
[doi:10.1097/00005373-199911000-00004](https://doi.org/10.1097/00005373-199911000-00004)

Biffl WL, Ray CE Jr, Moore EE, et al. (2002). Treatment-related outcomes
from blunt cerebrovascular injuries: importance of routine follow-up
arteriography. *Annals of Surgery* 235(5):699-707.
[doi:10.1097/00000658-200205000-00012](https://doi.org/10.1097/00000658-200205000-00012)

Burlew CC, Biffl WL, Moore EE, Barnett CC, Johnson JL, Bensard DD
(2012). Blunt cerebrovascular injuries: redefining screening criteria in
the era of noninvasive diagnosis. *Journal of Trauma and Acute Care
Surgery* 72(2):330-335.
[doi:10.1097/TA.0b013e31823de8a0](https://doi.org/10.1097/TA.0b013e31823de8a0)

## See also

[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md),
[`bcvi_screen()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)

## Examples

``` r
grade_biffl(dissection = TRUE, narrowing_pct = c(10, 25, 60))
#> [1] 1 2 2
grade_biffl(pseudoaneurysm = TRUE, flap = TRUE)
#> [1] 3
grade_biffl(occlusion = c(FALSE, TRUE))
#> [1] 0 4
```
