# Plot a Vessel Diameter Profile

Draws the equivalent, minimum and maximum diameters along the arc length
of one branch, optionally with the expected diameter and the abnormal
sections from
[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md).

## Usage

``` r
plot_vessel_profile(profile, branch = 1, mark_mm = NULL)
```

## Arguments

- profile:

  Tibble from
  [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
  or
  [`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md).

- branch:

  Integer. Branch to draw. Default 1.

- mark_mm:

  Numeric or `NULL`. Arc lengths to mark with a vertical line (e.g. the
  narrowest point from
  [`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md)).

## Value

A ggplot.

## Examples

``` r
car <- vsc_example("carotid", "vessels")
cl <- vessel_centerline(car, label = 2)
prof <- vessel_profile(car, cl, label = 2)
plot_vessel_profile(prof, mark_mm = stenosis_percent(prof)$at_mm)
```
