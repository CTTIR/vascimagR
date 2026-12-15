# Dynamics Class of Active Vascular Contrast Extravasation

Chomchalerm et al. (2025) grouped active vascular contrast extravasation
(AVCE) into slow, moderate and rapid classes by how much it grows from
the arterial (AP) to the portal venous phase (PVP), and derived
practical cut-offs of the percentage change of 2D measures of the
extravasation (Table 2; the perimeter was the best surrogate):

## Usage

``` r
avce_class(
  ap,
  pvp,
  measure = c("perimeter", "area", "min_length", "max_length")
)
```

## Arguments

- ap, pvp:

  Numeric. The measure in the arterial and portal venous phase (any
  unit, the same for both; `ap` must be above 0).

- measure:

  Character. `"perimeter"` (default), `"area"`, `"min_length"` or
  `"max_length"`.

## Value

Tibble with `pct_change` and `class` (ordered factor `slow` \<
`moderate` \< `rapid`).

## Details

|                |          |            |           |
|----------------|----------|------------|-----------|
| Measure        | Slow     | Moderate   | Rapid     |
| Perimeter      | \< 250 % | 250-450 %  | \> 450 %  |
| Area           | \< 800 % | 800-1500 % | \> 1500 % |
| Minimum length | \< 160 % | 160-300 %  | \> 300 %  |
| Maximum length | \< 20 %  | 20-100 %   | \> 100 %  |

The percentage change is computed as `(pvp - ap) / ap * 100`; this
formula and the measurement on the largest axial extent are assumptions
that were not checked against the methods section. The study was
single-centre (n = 223) and included traumatic and non-traumatic
bleeding. Boundary values belong to the moderate class.

## References

Chomchalerm G, Kaewlai R, Tongsai S, et al. (2025). Rapid, moderate, or
slow bleeding? CT analysis of abdominopelvic active vascular contrast
extravasation classes and mortality outcomes. *European Radiology*
35(11):6669-6681.
[doi:10.1007/s00330-025-11693-z](https://doi.org/10.1007/s00330-025-11693-z)

## See also

[`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)

## Examples

``` r
avce_class(ap = c(20, 20, 20), pvp = c(60, 90, 120))
#> # A tibble: 3 × 2
#>   pct_change class   
#>        <dbl> <ord>   
#> 1        200 slow    
#> 2        350 moderate
#> 3        500 rapid   
avce_class(ap = 30, pvp = 400, measure = "area")
#> # A tibble: 1 × 2
#>   pct_change class   
#>        <dbl> <ord>   
#> 1      1233. moderate
```
