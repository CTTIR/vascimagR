# WSES Classification of Spleen, Liver, Kidney and Pelvic Trauma

The World Society of Emergency Surgery (WSES) classes combine the
anatomical grade with the haemodynamic status: WSES I minor, II and III
moderate, IV severe.

## Usage

``` r
wses_class(
  organ,
  aast_grade = NA_integer_,
  unstable,
  segmental_vascular = FALSE,
  main_vessel_lesion = FALSE,
  pelvic_pattern = NA_character_
)
```

## Arguments

- organ:

  Character. `"spleen"`, `"liver"`, `"kidney"` or `"pelvis"`.

- aast_grade:

  Integer 1-5 (liver up to 6 is accepted, as in the WSES table). Not
  used for the pelvis.

- unstable:

  Logical. Haemodynamically unstable.

- segmental_vascular:

  Logical. Kidney: segmental vascular injury.

- main_vessel_lesion:

  Logical. Kidney: dissection or occlusion of a main renal vessel.

- pelvic_pattern:

  Character. Pelvis: `"APC-I"`, `"LC-I"`, `"LC-II"`, `"LC-III"`,
  `"APC-II"`, `"APC-III"`, `"VS"` or `"CM"`.

## Value

Integer vector, 1 to 4 (WSES I-IV); `NA` where it cannot be decided.

## Details

- Spleen (Coccolini et al. 2017) and liver (Coccolini et al. 2020): I =
  AAST grade I-II, II = AAST III, III = AAST IV-V, in haemodynamically
  stable patients; IV = any AAST grade in an unstable patient.

- Kidney (Coccolini et al. 2019): I = AAST I-II; II = AAST III or a
  segmental vascular injury; III = AAST IV-V or a parenchymal lesion of
  any grade with dissection or occlusion of a main vessel; all in stable
  patients; IV = unstable, any grade.

- Pelvis (Coccolini et al. 2017): I = APC-I or LC-I pattern; II = LC-II,
  LC-III, APC-II or APC-III; III = vertical shear (VS) or combined
  mechanism (CM); in haemodynamically stable patients (II and III with
  or without mechanical instability); IV = haemodynamically unstable,
  any pattern. The pelvic class uses the Young-Burgess pattern instead
  of an AAST grade.

Haemodynamic instability follows the WSES definition, see
[`wses_instability()`](https://cttir.github.io/vascimagR/reference/wses_instability.md).
Transient responders count as unstable.

## References

Coccolini F, Montori G, Catena F, et al. (2017). Splenic trauma: WSES
classification and guidelines for adult and paediatric patients. *World
Journal of Emergency Surgery* 12:40.
[doi:10.1186/s13017-017-0151-4](https://doi.org/10.1186/s13017-017-0151-4)

Coccolini F, Coimbra R, Ordonez C, et al. (2020). Liver trauma: WSES
2020 guidelines. *World Journal of Emergency Surgery* 15:24.
[doi:10.1186/s13017-020-00302-7](https://doi.org/10.1186/s13017-020-00302-7)

Coccolini F, Moore EE, Kluger Y, et al. (2019). Kidney and uro-trauma:
WSES-AAST guidelines. *World Journal of Emergency Surgery* 14:54.
[doi:10.1186/s13017-019-0274-x](https://doi.org/10.1186/s13017-019-0274-x)

Coccolini F, Stahel PF, Montori G, et al. (2017). Pelvic trauma: WSES
classification and guidelines. *World Journal of Emergency Surgery*
12:5.
[doi:10.1186/s13017-017-0117-6](https://doi.org/10.1186/s13017-017-0117-6)

## See also

[`wses_instability()`](https://cttir.github.io/vascimagR/reference/wses_instability.md),
[`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md)

## Examples

``` r
wses_class("spleen", aast_grade = 1:5, unstable = FALSE)
#> [1] 1 1 2 3 3
wses_class("kidney", aast_grade = 2, unstable = FALSE,
           segmental_vascular = TRUE)
#> [1] 2
wses_class("pelvis", pelvic_pattern = c("LC-I", "APC-III", "VS"),
           unstable = c(FALSE, FALSE, TRUE))
#> [1] 1 2 4
```
