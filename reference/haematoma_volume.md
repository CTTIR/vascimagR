# Haematoma and Haemoperitoneum Volume

`haematoma_volume()` segments a haematoma (pelvic, retroperitoneal,
perisplenic, mediastinal) by attenuation within a region and gives its
volume by voxel counting and by the ABC/2 ellipsoid estimate.
`haemoperitoneum_volume()` measures all free blood in the peritoneal
cavity.

## Usage

``` r
haematoma_volume(
  image,
  region = NULL,
  seed = NULL,
  exclude = NULL,
  window = c(30, 70),
  min_volume_ml = 0.5,
  denoise = TRUE,
  pixdim = NULL
)

haemoperitoneum_volume(
  image,
  cavity,
  exclude = NULL,
  window = c(30, 70),
  min_volume_ml = 0.5,
  denoise = TRUE,
  pixdim = NULL
)
```

## Arguments

- image:

  CT image (`vsc_image`, NIfTI path or array) in HU.

- region, cavity:

  Mask on the grid of `image` restricting the search.

- seed:

  Numeric vector of length 3 or `NULL` (world mm).

- exclude:

  Optional mask, label map or list of them to exclude.

- window:

  Numeric vector of length 2. Default `c(30, 70)`.

- min_volume_ml:

  Numeric. Smallest part kept. Default 0.5.

- denoise:

  Logical. Apply a 3 x 3 x 3 median filter before thresholding (default
  `TRUE`): image noise otherwise drops many blood voxels out of the
  narrow window and makes the mask ragged; the median keeps edges sharp.
  The reported `mean_hu` is from the original image.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

Tibble with one row per part (`haematoma_volume()`) or one row
(`haemoperitoneum_volume()`): `volume_ml`, `mean_hu`, `n_components`
(haemoperitoneum) or `component`, `abc2_ml`, `x`, `y`, `z` (haematoma).
Attribute `mask` with the segmented blood.

## Details

Blood is taken as voxels with attenuation in `window`: by default 30-70
HU, the range of unclotted (about 30-45 HU) and clotted (about 45-70 HU)
blood quoted by Lubner et al. (2007; secondary source: the original
table was not checked). Simple fluid such as ascites or urine is below
it, unless mixed with contrast. Voxels of `exclude` (organs, bowel,
vessels) are left out; parts smaller than `min_volume_ml` are dropped.

For `haematoma_volume()`, `region` restricts the search (e.g. a manually
drawn region of the pelvis, or the space around an organ); with `seed`
(world coordinates) only the connected part at (or nearest to) the seed
is kept. The ABC/2 estimate uses the largest axial section: A its
longest caliper width, B the width perpendicular to A, C the
craniocaudal extent; volume = A x B x C / 2. A volume above 500 mL of
pelvic haematoma signals a high risk of arterial injury, see
[`pelvic_haematoma_risk()`](https://cttir.github.io/vascimagR/reference/pelvic_haematoma_risk.md).

`haemoperitoneum_volume()` needs a mask of the peritoneal (or abdominal)
cavity, e.g. TotalSegmentator's `abdominal_cavity` from the
`trunk_cavities` task, and works best with the solid organs and bowel in
`exclude`.

## References

Lubner M, Menias C, Rucker C, et al. (2007). Blood in the belly: CT
findings of hemoperitoneum. *RadioGraphics* 27(1):109-125.
[doi:10.1148/rg.271065042](https://doi.org/10.1148/rg.271065042)

Blackmore CC, Jurkovich GJ, Linnau KF, Cummings P, Hoffer EK, Rivara FP
(2003). Assessment of volume of hemorrhage and outcome from pelvic
fracture. *Archives of Surgery* 138(5):504-508.
[doi:10.1001/archsurg.138.5.504](https://doi.org/10.1001/archsurg.138.5.504)

Dreizin D, Zhou Y, Fu S, et al. (2020). A multiscale deep learning
method for quantitative visualization of traumatic hemoperitoneum at CT:
assessment of feasibility and comparison with subjective categorical
estimation. *Radiology: Artificial Intelligence* 2(6):e190220.
[doi:10.1148/ryai.2020190220](https://doi.org/10.1148/ryai.2020190220)

## Examples

``` r
ct <- vsc_example("spleen", phase = "portal")
cav <- vsc_example("spleen", "cavity")
ves <- vsc_example("spleen", "vessels")
hp <- haemoperitoneum_volume(ct, cav, exclude = ves)
hp
#> # A tibble: 1 × 3
#>   volume_ml mean_hu n_components
#>       <dbl>   <dbl>        <int>
#> 1      71.3    40.4            2
vsc_example_truth("bleeding")
#> # A tibble: 12 × 6
#>    phase    lesion          volume_ml    hu inside_spleen_ml class              
#>    <chr>    <chr>               <dbl> <dbl>            <dbl> <chr>              
#>  1 arterial pseudoaneurysm      0.88    300            0.88  contained_vascular…
#>  2 arterial active bleeding     0.264   250            0.064 active_bleeding    
#>  3 arterial haemoperitoneum    74.0      40           NA     NA                 
#>  4 arterial sentinel clot       1.50     62           NA     NA                 
#>  5 portal   pseudoaneurysm      0.88    165            0.88  contained_vascular…
#>  6 portal   active bleeding     1.43    220            0.472 active_bleeding    
#>  7 portal   haemoperitoneum    73.3      40           NA     NA                 
#>  8 portal   sentinel clot       1.50     62           NA     NA                 
#>  9 delayed  pseudoaneurysm      0.88    115            0.88  contained_vascular…
#> 10 delayed  active bleeding     4.12    190            1.49  active_bleeding    
#> 11 delayed  haemoperitoneum    71.7      40           NA     NA                 
#> 12 delayed  sentinel clot       1.50     62           NA     NA                 
```
