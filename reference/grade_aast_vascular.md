# Vascular Component of the AAST 2018 Organ Injury Scale

The 2018 update of the American Association for the Surgery of Trauma
(AAST) organ injury scale for spleen, liver and kidney (Kozar et al.
2018) grades vascular injuries and active bleeding seen on CT. This
function derives the grade that these vascular findings alone give and
combines it with a parenchymal grade supplied by the user.

## Usage

``` r
grade_aast_vascular(
  organ,
  vascular_injury = FALSE,
  active_bleeding = FALSE,
  bleeding_beyond = FALSE,
  parenchymal_grade = NA_integer_,
  segmental_vessel_injury = FALSE,
  main_vessel_injury = FALSE,
  devascularised = FALSE
)
```

## Arguments

- organ:

  Character. `"spleen"`, `"liver"` or `"kidney"`.

- vascular_injury:

  Logical. Pseudoaneurysm or arteriovenous fistula.

- active_bleeding:

  Logical. Active bleeding.

- bleeding_beyond:

  Logical. The active bleeding extends beyond the splenic capsule, the
  liver parenchyma or Gerota's fascia (see
  [`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md)).
  Only used when there is active bleeding.

- parenchymal_grade:

  Integer 0-5. Grade from the parenchymal criteria, or `NA` if not
  graded.

- segmental_vessel_injury:

  Logical. Kidney only: segmental renal artery or vein injury.

- main_vessel_injury:

  Logical. Kidney only: laceration of the main renal artery or vein, or
  hilar avulsion.

- devascularised:

  Logical. Kidney only: devascularised kidney (used with active
  bleeding).

## Value

Tibble with `organ`, `vascular_grade` (0 if no vascular finding),
`parenchymal_grade`, `grade` (the higher of both) and `complete`
(`FALSE` when the parenchymal grade is missing, so `grade` is only the
vascular component).

## Details

Definitions used (imaging criteria; the logic is paraphrased here, the
AAST tables are not reproduced). A *vascular injury* is a pseudoaneurysm
or arteriovenous fistula: a focal collection of vascular contrast that
fades on delayed images. *Active bleeding* is vascular contrast, focal
or diffuse, that grows or becomes denser on the delayed phase
([`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)
separates the two).

- Spleen: a vascular injury, or active bleeding confined within the
  splenic capsule, gives grade IV; active bleeding extending beyond the
  spleen into the peritoneum gives grade V.

- Liver: a vascular injury, or active bleeding contained within the
  liver parenchyma, gives grade III; active bleeding extending beyond
  the parenchyma into the peritoneum gives grade IV.

- Kidney: a vascular injury, or active bleeding contained within
  Gerota's fascia, gives grade III; active bleeding beyond Gerota's
  fascia, or an injury of a segmental renal artery or vein, gives grade
  IV; a laceration of the main renal artery or vein or hilar avulsion,
  or a devascularised kidney with active bleeding, gives grade V.

The parenchymal criteria (haematoma, laceration, devascularisation) and
the rules that advance a grade for multiple or bilateral injuries are
not derived here: grade them by reading the original publication and
pass the result as `parenchymal_grade`. The final grade is the higher of
the two components.

Source note: the full text of Kozar et al. (2018) was not accessible
when this function was written; the definitions follow secondary sources
citing it (teaching references and reviews). A correction was published
in 2019 whose content was not verified. Check against the original
before clinical or research use.

## References

Kozar RA, Crandall M, Shanmuganathan K, et al. (2018). Organ injury
scaling 2018 update: spleen, liver, and kidney. *Journal of Trauma and
Acute Care Surgery* 85(6):1119-1122.
[doi:10.1097/TA.0000000000002058](https://doi.org/10.1097/TA.0000000000002058)
. Correction: 87(2):512 (2019),
[doi:10.1097/TA.0000000000002419](https://doi.org/10.1097/TA.0000000000002419)
.

## See also

[`wses_class()`](https://cttir.github.io/vascimagR/reference/wses_class.md),
[`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md),
[`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md)

## Examples

``` r
grade_aast_vascular("spleen", active_bleeding = TRUE,
                    bleeding_beyond = c(FALSE, TRUE))
#> # A tibble: 2 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 spleen              4                NA     4 FALSE   
#> 2 spleen              5                NA     5 FALSE   
grade_aast_vascular(c("liver", "kidney"), vascular_injury = TRUE,
                    parenchymal_grade = c(2, 4))
#> # A tibble: 2 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 liver               3                 2     3 TRUE    
#> 2 kidney              3                 4     4 TRUE    
```
