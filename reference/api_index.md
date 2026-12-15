# Arterial Pressure Index

The arterial pressure index (API) of Lynch and Johansen (1991): the
Doppler systolic pressure distal to the injury divided by that of an
uninjured arm. An API below 0.90 detected arterial injury with a
sensitivity of 87 % and a specificity of 97 % against arteriography.

## Usage

``` r
api_index(distal_pressure, reference_pressure)
```

## Arguments

- distal_pressure:

  Numeric. Systolic Doppler pressure distal to the injury (mmHg).

- reference_pressure:

  Numeric. Systolic Doppler pressure of the uninjured upper limb (mmHg).

## Value

Numeric vector.

## References

Lynch K, Johansen K (1991). Can Doppler pressure measurement replace
"exclusion" arteriography in the diagnosis of occult extremity arterial
trauma? *Annals of Surgery* 214(6):737-741.
[doi:10.1097/00000658-199112000-00016](https://doi.org/10.1097/00000658-199112000-00016)

Fox N, Rajani RR, Bokhari F, et al. (2012). Evaluation and management of
penetrating lower extremity arterial trauma: an Eastern Association for
the Surgery of Trauma practice management guideline. *Journal of Trauma
and Acute Care Surgery* 73(5 Suppl 4):S315-S320.
[doi:10.1097/TA.0b013e31827018e4](https://doi.org/10.1097/TA.0b013e31827018e4)

## Examples

``` r
api <- api_index(distal_pressure = c(120, 95), reference_pressure = 125)
api
#> [1] 0.96 0.76
api < 0.90
#> [1] FALSE  TRUE
```
