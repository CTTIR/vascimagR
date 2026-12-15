# Cross-Walk Between Aortic Injury Grading Schemes

With findings, grades each case in all four schemes of
[`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md)
side by side. Without arguments, returns a reference table of the
typical lesion types and the grade each scheme gives them.

## Usage

``` r
btai_crosswalk(
  flap_length_mm,
  imh = FALSE,
  external_contour_abnormality = FALSE,
  free_extravasation = FALSE,
  haemothorax = FALSE
)
```

## Arguments

- flap_length_mm:

  Numeric. Length (or width, the larger) of the intimal flap, defect or
  thrombus in mm; 0 if none.

- imh:

  Logical. Intramural haematoma.

- external_contour_abnormality:

  Logical. Abnormal external contour of the aorta (pseudoaneurysm,
  contained rupture).

- free_extravasation:

  Logical. Free (active) extravasation of contrast.

- haemothorax:

  Logical. Haemothorax.

## Value

Tibble. With findings: the five findings and the columns `svs`,
`harborview2012`, `harborview2016` and `vancouver`. Without: one row per
lesion type with its defining findings and grades.

## References

Azizzadeh A, Keyhani K, Miller CC 3rd, Coogan SM, Safi HJ, Estrera AL
(2009). Blunt traumatic aortic injury: initial experience with
endovascular repair. *Journal of Vascular Surgery* 49(6):1403-1408.
[doi:10.1016/j.jvs.2009.02.234](https://doi.org/10.1016/j.jvs.2009.02.234)

Lee WA, Matsumura JS, Mitchell RS, et al. (2011). Endovascular repair of
traumatic thoracic aortic injury: clinical practice guidelines of the
Society for Vascular Surgery. *Journal of Vascular Surgery*
53(1):187-192.
[doi:10.1016/j.jvs.2010.08.027](https://doi.org/10.1016/j.jvs.2010.08.027)

Starnes BW, Lundgren RS, Gunn M, et al. (2012). A new classification
scheme for treating blunt aortic injury. *Journal of Vascular Surgery*
55(1):47-54.
[doi:10.1016/j.jvs.2011.07.073](https://doi.org/10.1016/j.jvs.2011.07.073)

Heneghan RE, Aarabi S, Quiroga E, Gunn ML, Singh N, Starnes BW (2016).
Call for a new classification system and treatment strategy in blunt
aortic injury. *Journal of Vascular Surgery* 64(1):171-176.
[doi:10.1016/j.jvs.2016.02.047](https://doi.org/10.1016/j.jvs.2016.02.047)

Lamarche Y, Berger FH, Nicolaou S, et al. (2012). Vancouver simplified
grading system with computed tomographic angiography for blunt aortic
injury. *Journal of Thoracic and Cardiovascular Surgery* 144(2):347-354.
[doi:10.1016/j.jtcvs.2011.10.011](https://doi.org/10.1016/j.jtcvs.2011.10.011)

Gunn ML, Lehnert BE, Lungren RS, et al. (2014). Minimal aortic injury of
the thoracic aorta: imaging appearances and outcome. *Emergency
Radiology* 21(3):227-233.
[doi:10.1007/s10140-013-1187-8](https://doi.org/10.1007/s10140-013-1187-8)

Shalhub S, Starnes BW, Tran NT, et al. (2012). Blunt abdominal aortic
injury. *Journal of Vascular Surgery* 55(5):1277-1285.
[doi:10.1016/j.jvs.2011.10.132](https://doi.org/10.1016/j.jvs.2011.10.132)

## Examples

``` r
btai_crosswalk()
#> # A tibble: 8 × 10
#>   lesion          flap_length_mm imh   external_contour_abn…¹ free_extravasation
#>   <chr>                    <dbl> <lgl> <lgl>                  <lgl>             
#> 1 no injury                    0 FALSE FALSE                  FALSE             
#> 2 intimal tear <…              5 FALSE FALSE                  FALSE             
#> 3 intimal flap 1…             10 FALSE FALSE                  FALSE             
#> 4 large intimal …             15 FALSE FALSE                  FALSE             
#> 5 intramural hae…              0 TRUE  FALSE                  FALSE             
#> 6 pseudoaneurysm               0 FALSE TRUE                   FALSE             
#> 7 rupture with h…              0 FALSE TRUE                   FALSE             
#> 8 active extrava…              0 FALSE TRUE                   TRUE              
#> # ℹ abbreviated name: ¹​external_contour_abnormality
#> # ℹ 5 more variables: haemothorax <lgl>, svs <int>, harborview2012 <int>,
#> #   harborview2016 <chr>, vancouver <int>
btai_crosswalk(flap_length_mm = c(5, 12), imh = c(TRUE, FALSE))
#> # A tibble: 2 × 9
#>   flap_length_mm imh   external_contour_abnorma…¹ free_extravasation haemothorax
#>            <dbl> <lgl> <lgl>                      <lgl>              <lgl>      
#> 1              5 TRUE  FALSE                      FALSE              FALSE      
#> 2             12 FALSE FALSE                      FALSE              FALSE      
#> # ℹ abbreviated name: ¹​external_contour_abnormality
#> # ℹ 4 more variables: svs <int>, harborview2012 <int>, harborview2016 <chr>,
#> #   vancouver <int>
```
