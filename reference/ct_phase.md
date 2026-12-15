# Contrast Phase of a CT Series

Classifies a contrast-enhanced CT series as non-contrast, arterial,
portal venous or delayed phase from the attenuation of the aorta and of
the portal vein, which can be measured with
[`roi_hu()`](https://cttir.github.io/vascimagR/reference/roi_hu.md) on
masks from
[`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md)
(classes `aorta` and `portal_vein_and_splenic_vein`). The rules, applied
in this order:

## Usage

``` r
ct_phase(aorta_hu, portal_hu, thresholds = ct_phase_thresholds())

ct_phase_thresholds()
```

## Arguments

- aorta_hu, portal_hu:

  Numeric vectors. Attenuation of the aorta and of the portal vein (HU).

- thresholds:

  Named numeric vector with `enhanced`, `arterial_gap` and `portal`.
  Default `ct_phase_thresholds()`.

## Value

Tibble with `aorta_hu`, `portal_hu`, `difference` (aorta minus portal
vein) and `phase`.

## Details

1.  non-contrast: aorta below `thresholds["enhanced"]`;

2.  arterial: aorta exceeds the portal vein by at least
    `thresholds["arterial_gap"]`;

3.  portal venous: portal vein at least `thresholds["portal"]`;

4.  delayed: the rest (both enhanced, equal and below the portal-venous
    level).

The default thresholds were calibrated on the multiphase liver CT of the
IDC `hcc_tace_seg` collection (CC BY 4.0), with the series descriptions
as reference; the accuracy is reported in the package's validation
(`validation/README.md`). They describe typical injection protocols;
check them on your own protocol.

## See also

[`roi_hu()`](https://cttir.github.io/vascimagR/reference/roi_hu.md),
[`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)

## Examples

``` r
ct_phase(aorta_hu = c(45, 320, 170, 120), portal_hu = c(40, 110, 175, 115))
#> # A tibble: 4 × 4
#>   aorta_hu portal_hu difference phase        
#>      <dbl>     <dbl>      <dbl> <chr>        
#> 1       45        40          5 non_contrast 
#> 2      320       110        210 arterial     
#> 3      170       175         -5 portal_venous
#> 4      120       115          5 delayed      

# from images
ves <- vsc_example("spleen", "vessels")
ph <- c("arterial", "portal", "delayed")
hu <- sapply(ph, function(p) {
  ct <- vsc_example("spleen", phase = p)
  c(roi_hu(ct, ves, label = 1), roi_hu(ct, ves, label = 3))
})
ct_phase(hu[1, ], hu[2, ])
#> # A tibble: 3 × 4
#>   aorta_hu portal_hu difference phase        
#>      <dbl>     <dbl>      <dbl> <chr>        
#> 1      320      110       210   arterial     
#> 2      170      180.       -9.5 portal_venous
#> 3      120      125        -5   delayed      
```
