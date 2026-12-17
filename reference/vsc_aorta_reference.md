# Normal Aortic Diameter Along the Aorta

The reference curve used by
[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md)
with `reference = "aorta"`: mean and standard deviation of the
equivalent aortic diameter at 39 positions along the aorta, from 2.5 %
to 97.5 % of the way from the aortic root (position 0) to the
bifurcation (position 1); the end sections are left out because the ends
of a mask narrow the measured sections, and
[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md)
carries the end values on to 0 and 1. The curve was measured by
[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
and
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
on aorta masks of the TotalSegmentator dataset (Wasserthal et al. 2023;
CC BY 4.0). Only the fitted summary is shipped, no image data. How it
was made, on which cases, and how it compares with other data is
recorded in the package source (`validation/v2-aorta-reference.R` and
`validation/README.md`).

## Usage

``` r
vsc_aorta_reference()
```

## Value

Tibble with `position`, `mean_mm`, `sd_mm`, `n` and the attribute
`provenance`.

## Details

The cases are adults scanned for many reasons and are not screened for
aortic disease; the curve describes typical aortas, not a healthy
population norm.

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024)

## Examples

``` r
ref <- vsc_aorta_reference()
head(ref)
#> # A tibble: 6 × 4
#>   position mean_mm sd_mm     n
#>      <dbl>   <dbl> <dbl> <dbl>
#> 1    0.025    32.4  3.47    40
#> 2    0.05     31.7  4.24    40
#> 3    0.075    33.6  4.25    40
#> 4    0.1      34.3  3.85    40
#> 5    0.125    33.5  3.65    40
#> 6    0.15     32.9  3.37    40
attr(ref, "provenance")
#> [1] "Equivalent aortic diameter (mm) along the aorta, root (0) to bifurcation (1)."                           
#> [2] "Fitted by validation/v2-aorta-reference.R on 40 complete aorta masks of the"                             
#> [3] "TotalSegmentator v2.0.1 small subset (Wasserthal et al. 2023; Zenodo 10.5281/zenodo.10047263; CC BY 4.0)"
#> [4] "with vascimagR 0.1.0 vessel_centerline() and vessel_profile(); 2026-12-15."                              
#> [5] "Adults scanned for many reasons; not screened for aortic disease; end sections (0, 1) left out."         
```
