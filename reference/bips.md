# Bowel Injury Prediction Score

The Bowel Injury Prediction Score (BIPS) of McNutt et al. (2015): one
point each for a white blood cell count of 17.0 x 10^9/L or more,
abdominal tenderness, and a CT grade of mesenteric injury of 4 or more.
A score of 2 or more was associated with blunt bowel and mesenteric
injury needing surgery (odds ratio 19.2).

## Usage

``` r
bips(wbc, tenderness, mesenteric_ct_grade)
```

## Arguments

- wbc:

  Numeric. White blood cell count (10^9/L, i.e. 10^3/µL).

- tenderness:

  Logical. Abdominal tenderness on examination.

- mesenteric_ct_grade:

  Integer 0-5. CT grade of mesenteric injury.

## Value

Integer vector, 0 to 3.

## Details

The CT mesenteric injury grade (1-5) is defined in an earlier paper
cited by McNutt et al.; its definition was not verified for this
package, so grade the CT as that source describes.

## References

McNutt MK, Chinapuvvula NR, Beckmann NM, et al. (2015). Early surgical
intervention for blunt bowel injury: the Bowel Injury Prediction Score
(BIPS). *Journal of Trauma and Acute Care Surgery* 78(1):105-111.
[doi:10.1097/TA.0000000000000471](https://doi.org/10.1097/TA.0000000000000471)

## Examples

``` r
bips(wbc = c(12, 18), tenderness = c(TRUE, TRUE),
     mesenteric_ct_grade = c(2, 4))
#> [1] 1 3
```
