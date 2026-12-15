# Haemodynamic Instability and Shock Index

`wses_instability()` applies the definition of haemodynamic instability
of the WSES guidelines (footnote of the spleen classification, Coccolini
et al. 2017): a patient is unstable with a systolic blood pressure below
90 mmHg and signs of hypoperfusion (skin vasoconstriction, altered
consciousness, shortness of breath), or with a systolic pressure of 90
mmHg or more that needs bolus infusions, transfusions or vasopressors,
and/or a base excess worse than -5 mmol/L, and/or a shock index above 1,
and/or a transfusion of at least 4-6 units of packed red blood cells in
the first 24 hours. Transient responders count as unstable.

## Usage

``` r
wses_instability(
  sbp,
  hr = NA_real_,
  signs_of_hypoperfusion = NA,
  needs_bolus_transfusion_vasopressors = NA,
  base_excess = NA_real_,
  prbc_units_24h = NA_real_,
  transient_responder = NA,
  prbc_threshold = 4
)

shock_index(hr, sbp)
```

## Arguments

- sbp:

  Numeric. Systolic blood pressure (mmHg).

- hr:

  Numeric. Heart rate (beats per minute).

- signs_of_hypoperfusion:

  Logical. Skin vasoconstriction, altered consciousness or shortness of
  breath.

- needs_bolus_transfusion_vasopressors:

  Logical. Bolus infusions, transfusions or vasopressors needed to keep
  the pressure.

- base_excess:

  Numeric. Base excess (mmol/L).

- prbc_units_24h:

  Numeric. Units of packed red blood cells in the first 24 hours.

- transient_responder:

  Logical. Transient response to fluids.

- prbc_threshold:

  Numeric. Units from which transfusion means instability. Default 4.

## Value

`wses_instability()`: logical; `TRUE` if any criterion is met, `FALSE`
if none is met and all inputs are known, `NA` otherwise.
`shock_index()`: numeric.

## Details

The source writes "BE \> -5 mmol/L"; this is read as a base excess below
-5 mmol/L (a base deficit above 5 mmol/L), the clinically meaningful
reading. The transfusion criterion is given as a range (4-6 units);
`prbc_threshold` sets the lower limit used (default 4).

`shock_index()` is heart rate divided by systolic blood pressure
(Allgöwer and Burri 1967).

## References

Coccolini F, Montori G, Catena F, et al. (2017). Splenic trauma: WSES
classification and guidelines for adult and paediatric patients. *World
Journal of Emergency Surgery* 12:40.
[doi:10.1186/s13017-017-0151-4](https://doi.org/10.1186/s13017-017-0151-4)

Allgöwer M, Burri C (1967). "Schockindex". *Deutsche Medizinische
Wochenschrift* 92(43):1947-1950.
[doi:10.1055/s-0028-1106070](https://doi.org/10.1055/s-0028-1106070)

## See also

[`wses_class()`](https://cttir.github.io/vascimagR/reference/wses_class.md)

## Examples

``` r
shock_index(hr = c(80, 120), sbp = c(120, 100))
#> [1] 0.6666667 1.2000000
wses_instability(sbp = c(85, 110, 120), hr = c(110, 120, 70),
                 signs_of_hypoperfusion = c(TRUE, FALSE, FALSE),
                 needs_bolus_transfusion_vasopressors = FALSE,
                 base_excess = c(-8, -2, 0), prbc_units_24h = 0,
                 transient_responder = FALSE)
#> [1]  TRUE  TRUE FALSE
```
