# Screening Criteria for Blunt Cerebrovascular Injury

`bcvi_criteria()` lists the findings of four sets of screening criteria
for blunt cerebrovascular injury (BCVI); `bcvi_screen()` tells for each
patient which criteria of one set are met.

## Usage

``` r
bcvi_criteria()

bcvi_screen(
  data,
  criteria = c("denver", "denver_expanded_2012", "denver_expanded_2016", "memphis")
)
```

## Arguments

- data:

  Data frame (or list) with one row per patient and logical (or 0/1,
  yes/no) columns named by the `id`s of `bcvi_criteria()`. Columns that
  are absent or `NA` count as not recorded. An optional numeric `age`
  column (years) restricts the bruit criterion of the expanded sets to
  patients younger than 50; without it a bruit counts.

- criteria:

  Character. One set: `"denver"`, `"denver_expanded_2012"`,
  `"denver_expanded_2016"` or `"memphis"`.

## Value

`bcvi_criteria()`: tibble with `id`, `type` (`"sign"` or
`"risk factor"`), `description` and one logical column per set.
`bcvi_screen()`: tibble with one row per patient: `criteria`,
`screen_positive` (`TRUE` if any criterion is met, `FALSE` if all are
recorded and none is met, otherwise `NA`), `n_fired`, `fired` (ids of
the criteria met, separated by `"; "`) and `not_recorded` (ids of the
set that are absent or `NA`).

## Details

- `"denver"`: the Denver criteria as printed in Table 1 of Burlew et al.
  (2012): signs and symptoms (arterial haemorrhage, cervical bruit,
  expanding cervical haematoma, focal neurological deficit, neurological
  examination incongruous with the head CT, stroke on secondary CT) and
  risk factors with a high-energy mechanism (LeFort II or III fracture;
  cervical spine subluxation, fracture extending into the transverse
  foramen or fracture of C1-C3; basilar skull fracture involving the
  carotid canal; petrous bone fracture; diffuse axonal injury with GCS
  below 6; near-hanging with anoxic brain injury).

- `"denver_expanded_2012"`: the expanded criteria of Burlew et al.
  (2012, algorithm figure), which add mandible fracture; complex skull,
  basilar skull or occipital condyle fracture; cervical ligamentous
  injury and any vertebral body fracture; clothesline-type injury or
  seat-belt abrasion with significant swelling, pain or altered mental
  status; traumatic brain injury with thoracic injuries; scalp
  degloving; thoracic vascular injury; and blunt cardiac rupture. A
  cervical bruit counts in patients younger than 50 years, and the focal
  deficit includes Horner syndrome. Basilar skull fractures involving
  the carotid canal or the petrous bone are kept as forms of basilar
  skull fracture.

- `"denver_expanded_2016"`: the 2012 set plus upper rib fractures, added
  by Geddes et al. (2016). Which ribs count as upper ribs (often ribs
  1-3) was not checked in the full text; code the finding as your
  protocol defines it.

- `"memphis"`: the criteria of Miller et al. (2002): cervical spine
  fracture, LeFort II or III fracture, Horner syndrome, skull base
  fracture involving the foramen lacerum, neck soft-tissue injury, and a
  neurological abnormality unexplained by intracranial injury.

Each criterion is its own column. Code every column that applies: a C2
fracture, for example, is both `c1_c3_fracture` and `cspine_fracture`.
Institutions use local versions (e.g. limiting mandible fractures to
complex ones); compare with the protocol in use.

## References

Burlew CC, Biffl WL, Moore EE, Barnett CC, Johnson JL, Bensard DD
(2012). Blunt cerebrovascular injuries: redefining screening criteria in
the era of noninvasive diagnosis. *Journal of Trauma and Acute Care
Surgery* 72(2):330-335.
[doi:10.1097/TA.0b013e31823de8a0](https://doi.org/10.1097/TA.0b013e31823de8a0)

Geddes AE, Burlew CC, Wagenaar AE, et al. (2016). Expanded screening
criteria for blunt cerebrovascular injury: a bigger impact than
anticipated. *American Journal of Surgery* 212(6):1167-1174.
[doi:10.1016/j.amjsurg.2016.09.016](https://doi.org/10.1016/j.amjsurg.2016.09.016)

Miller PR, Fabian TC, Croce MA, et al. (2002). Prospective screening for
blunt cerebrovascular injuries: analysis of diagnostic modalities and
outcomes. *Annals of Surgery* 236(3):386-395.
[doi:10.1097/01.SLA.0000027174.01008.A0](https://doi.org/10.1097/01.SLA.0000027174.01008.A0)

Kim DY, Biffl W, Bokhari F, et al. (2020). Evaluation and management of
blunt cerebrovascular injury: a practice management guideline from the
Eastern Association for the Surgery of Trauma. *Journal of Trauma and
Acute Care Surgery* 88(6):875-887.
[doi:10.1097/TA.0000000000002668](https://doi.org/10.1097/TA.0000000000002668)

## See also

[`grade_biffl()`](https://cttir.github.io/vascimagR/reference/grade_biffl.md)

## Examples

``` r
bcvi_criteria()[, c("id", "denver", "memphis")]
#> # A tibble: 30 × 3
#>    id                           denver memphis
#>    <chr>                        <lgl>  <lgl>  
#>  1 arterial_haemorrhage         TRUE   FALSE  
#>  2 cervical_bruit               TRUE   FALSE  
#>  3 expanding_cervical_haematoma TRUE   FALSE  
#>  4 focal_neuro_deficit          TRUE   FALSE  
#>  5 horner_syndrome              FALSE  TRUE   
#>  6 neuro_exam_incongruous       TRUE   TRUE   
#>  7 stroke_on_imaging            TRUE   FALSE  
#>  8 lefort_2_3                   TRUE   TRUE   
#>  9 mandible_fracture            FALSE  FALSE  
#> 10 cervical_subluxation         TRUE   FALSE  
#> # ℹ 20 more rows
pts <- data.frame(mandible_fracture = c(TRUE, FALSE),
                  lefort_2_3 = c(FALSE, TRUE),
                  cervical_bruit = c(TRUE, FALSE), age = c(62, 30))
bcvi_screen(pts, "denver_expanded_2012")
#> # A tibble: 2 × 5
#>   criteria             screen_positive n_fired fired             not_recorded   
#>   <chr>                <lgl>             <int> <chr>             <chr>          
#> 1 denver_expanded_2012 TRUE                  1 mandible_fracture arterial_haemo…
#> 2 denver_expanded_2012 TRUE                  1 lefort_2_3        arterial_haemo…
bcvi_screen(pts, "memphis")
#> # A tibble: 2 × 5
#>   criteria screen_positive n_fired fired        not_recorded                    
#>   <chr>    <lgl>             <int> <chr>        <chr>                           
#> 1 memphis  NA                    0 ""           horner_syndrome; neuro_exam_inc…
#> 2 memphis  TRUE                  1 "lefort_2_3" horner_syndrome; neuro_exam_inc…
```
