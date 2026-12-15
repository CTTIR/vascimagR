# Mangled Extremity Severity Score

The Mangled Extremity Severity Score (MESS) of Johansen et al. (1990)
sums four components: skeletal and soft-tissue injury, limb ischaemia,
shock and age. In the derivation study a score of 7 or more predicted
amputation (abstract of the original paper).

## Usage

``` r
mess(skeletal, ischaemia, ischaemia_hours = NA_real_, shock, age)
```

## Arguments

- skeletal:

  Integer 1-4 or `"low"`, `"medium"`, `"high"`, `"very_high"`.

- ischaemia:

  Integer 0-3 or `"none"`, `"reduced_pulse"`, `"pulseless"`,
  `"cool_insensate"`.

- ischaemia_hours:

  Numeric. Duration of ischaemia in hours; above 6 doubles the ischaemia
  points. `NA` (default) gives `NA` when there is ischaemia.

- shock:

  Integer 0-2 or `"normotensive"`, `"transient"`, `"persistent"`.

- age:

  Numeric. Age in years.

## Value

Integer vector (1 to 14); `NA` where an input is missing.

## Details

Component points used here:

|  |  |
|----|----|
| Component | Points |
| Skeletal / soft-tissue injury | low energy 1, medium 2, high 3, very high (with contamination or avulsion) 4 |
| Limb ischaemia | none 0, pulse reduced or absent but perfusion normal 1, pulseless with paraesthesias and slow capillary refill 2, cool, paralysed and insensate 3; doubled if ischaemia lasts more than 6 hours |
| Shock | systolic pressure always above 90 mmHg 0, transient hypotension 1, persistent hypotension 2 |
| Age | below 30 years 0, 30-50 years 1, above 50 years 2 |

Source note: the full text of the original was not accessible; these
points follow the widely used secondary reproductions of the MESS table
and should be checked against Johansen et al. (1990) before use.

## References

Johansen K, Daines M, Howey T, Helfet D, Hansen ST Jr (1990). Objective
criteria accurately predict amputation following lower extremity trauma.
*Journal of Trauma* 30(5):568-573.
[doi:10.1097/00005373-199005000-00007](https://doi.org/10.1097/00005373-199005000-00007)

## Examples

``` r
mess(skeletal = "high", ischaemia = "pulseless", ischaemia_hours = c(2, 8),
     shock = "transient", age = 45)
#> [1] 7 9
```
