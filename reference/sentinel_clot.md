# Locate the Sentinel Clot

The sentinel clot is the collection of clotted blood with the highest
attenuation, next to the bleeding organ; it points to the source of a
haemoperitoneum (Orwig and Federle 1989: 84 % sensitive in their
series). `sentinel_clot()` splits the blood mask into clot (local mean
attenuation of at least `clot_hu`; 45 HU is the lower end of clotted
blood quoted by Lubner et al. 2007, secondary source) and unclotted
blood, ranks the clot collections by their mean attenuation and names
the nearest organ of `organs` for each.

## Usage

``` r
sentinel_clot(
  image,
  blood,
  organs = NULL,
  organ_labels = vsc_labels("phantom"),
  clot_hu = 45,
  min_volume_ml = 0.5,
  pixdim = NULL
)
```

## Arguments

- image:

  CT image (`vsc_image`, NIfTI path or array) in HU.

- blood:

  Blood mask on the grid of `image`, e.g. the `mask` attribute of
  [`haemoperitoneum_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md).

- organs:

  Optional organ label map on the same grid.

- organ_labels:

  Tibble with `label` and `name` for `organs`. Default
  `vsc_labels("phantom")`.

- clot_hu:

  Numeric. Default 45.

- min_volume_ml:

  Numeric. Smallest clot collection. Default 0.5.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per clot collection, highest mean attenuation first
(the first row is the sentinel clot): `rank`, `volume_ml`, `mean_hu`,
`x`, `y`, `z`, `nearest_organ`, `distance_mm` (from the clot's nearest
voxel to the organ).

## Details

To suppress noise, the image is median filtered (3 x 3 x 3 voxels) and
then averaged over a 3 x 3 x 3 neighbourhood within the blood mask; the
reported `mean_hu` is from the original image.

## References

Orwig D, Federle MP (1989). Localized clotted blood as evidence of
visceral trauma on CT: the sentinel clot sign. *American Journal of
Roentgenology* 153(4):747-749.
[doi:10.2214/ajr.153.4.747](https://doi.org/10.2214/ajr.153.4.747)

Lubner M, Menias C, Rucker C, et al. (2007). Blood in the belly: CT
findings of hemoperitoneum. *RadioGraphics* 27(1):109-125.
[doi:10.1148/rg.271065042](https://doi.org/10.1148/rg.271065042)

## Examples

``` r
ct <- vsc_example("spleen", phase = "portal")
cav <- vsc_example("spleen", "cavity")
ves <- vsc_example("spleen", "vessels")
hp <- haemoperitoneum_volume(ct, cav, exclude = ves)
sentinel_clot(ct, attr(hp, "mask"), organs = ves)
#> # A tibble: 2 × 8
#>    rank volume_ml mean_hu     x     y     z nearest_organ distance_mm
#>   <int>     <dbl>   <dbl> <dbl> <dbl> <dbl> <chr>               <dbl>
#> 1     1     2.19     55.1 -96.8 -22.0  5.04 spleen                  2
#> 2     2     0.672    10    53.8   5   60    liver                   2
```
