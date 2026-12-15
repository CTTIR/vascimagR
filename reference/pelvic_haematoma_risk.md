# Pelvic Haematoma Volume Above the Blackmore Threshold

Blackmore et al. (2003) estimated the volume of pelvic haemorrhage on CT
after pelvic fracture: a volume above 500 mL carried a relative risk of
4.8 (95 % CI 3.0-7.8) for arterial injury on angiography and of 4.7 for
transfusion of 6 units or more. This function flags volumes above the
threshold, e.g. from
[`haematoma_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md).

## Usage

``` r
pelvic_haematoma_risk(volume_ml, threshold_ml = 500)
```

## Arguments

- volume_ml:

  Numeric. Pelvic haematoma volume (mL).

- threshold_ml:

  Numeric. Threshold (mL). Default 500.

## Value

Logical vector: `TRUE` when the volume exceeds the threshold.

## Details

How the volume was estimated in the original (an ellipsoid formula or
planimetry) was not verified; a voxel-count volume from a mask may
differ from that estimate. Report the method with the result.

## References

Blackmore CC, Jurkovich GJ, Linnau KF, Cummings P, Hoffer EK, Rivara FP
(2003). Assessment of volume of hemorrhage and outcome from pelvic
fracture. *Archives of Surgery* 138(5):504-508.
[doi:10.1001/archsurg.138.5.504](https://doi.org/10.1001/archsurg.138.5.504)

## See also

[`haematoma_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md)

## Examples

``` r
pelvic_haematoma_risk(c(120, 500, 650))
#> [1] FALSE FALSE  TRUE
```
