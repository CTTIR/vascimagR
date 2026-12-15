# Example Vascular CT Phantoms and Vessel Anatomy

`vascimagR` ships synthetic CT phantoms of vascular injuries for
teaching, examples and tests, drawn from geometric shapes (no patient
data, no third-party images), and a label map of the major vessels of a
real adult:

## Usage

``` r
vsc_example(
  name = c("tubes", "carotid", "aorta", "spleen", "vessel_anatomy"),
  what = c("image", "mask", "vessels", "cavity"),
  phase = c("arterial", "portal", "delayed")
)

vsc_example_truth(table = c("geometry", "bleeding", "scores"))
```

## Arguments

- name:

  Character. `"tubes"`, `"carotid"`, `"aorta"`, `"spleen"` or
  `"vessel_anatomy"`.

- what:

  Character. `"image"` (the CT in HU), `"mask"` (injury labels),
  `"vessels"` (structures) or `"cavity"` (spleen only). Only `"image"`
  for `"vessel_anatomy"`.

- phase:

  Character. `"arterial"` (default), `"portal"` or `"delayed"`; used for
  the spleen phantom.

- table:

  Character. `"geometry"`, `"bleeding"` or `"scores"`.

## Value

`vsc_example()`: path to a NIfTI file. `vsc_example_truth()`: a tibble.

## Details

|  |  |
|----|----|
| Name | Content |
| `tubes` | a straight tube (radius 3 mm) and a curved tube (radius 4 mm, radius of curvature 40 mm), 0.5 mm voxels, no noise: checks of centerline and diameter |
| `carotid` | carotid-like artery (radius 3 mm) with a 40 % narrowing from an intramural haematoma (Denver grade II lesion) and a saccular pseudoaneurysm (grade III), 0.5 mm voxels |
| `aorta` | thoracic aorta (ascending, arch, descending; radius 15 to 11 mm) with an intimal flap of 15 mm, a pseudoaneurysm (external contour abnormality) and a periaortic haematoma, 1 mm voxels |
| `spleen` | upper abdomen in the arterial, portal venous and delayed phase: a splenic pseudoaneurysm that washes out, active bleeding at the lower pole that grows beyond the capsule, haemoperitoneum and a sentinel clot, 2 mm voxels |
| `vessel_anatomy` | label map of the aorta, supra-aortic and iliac arteries, inferior vena cava, portal vein, heart, kidneys and spine of a real adult at 2 mm, see [`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md) `"anatomy"` |

Each phantom has a CT in HU (`"image"`, noise SD 8 HU except `tubes`),
an injury label map (`"mask"`,
[`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md)
`"vascimagR"`) and a map of the structures (`"vessels"`,
[`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md)
`"phantom"`); the spleen phantom also has a mask of the peritoneal
cavity (`"cavity"`). The spleen images and injury masks differ by
`phase`; the other files are shared. `vsc_example_truth()` gives the
ground truth: dimensions and volumes (`"geometry"`), the bleeding
lesions per phase (`"bleeding"`) and the expected grades (`"scores"`).
The script that builds the phantoms is in the package source
(`data-raw/make_vascular_phantom.R`).

The anatomy example holds segmentation masks only (no CT intensities) of
one case of the TotalSegmentator v2 small subset (Wasserthal et al.
2023), licensed CC BY 4.0, merged and resampled by
`data-raw/make_vessel_anatomy.R`. It is meant for centerline and 3D
figures, e.g. with
[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
and
[`injury_mesh()`](https://cttir.github.io/vascimagR/reference/injury_mesh.md).

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024) . Data:
[doi:10.5281/zenodo.10047263](https://doi.org/10.5281/zenodo.10047263) .

## Examples

``` r
ct <- vsc_example("carotid")
read_image(ct)
#> <vsc_image> 49 x 49 x 161 voxels of 0.5 x 0.5 x 0.5 mm; values 8 to 384
#> File: /home/runner/work/_temp/Library/vascimagR/extdata/phantom/carotid.nii.gz
vsc_example("spleen", "image", phase = "delayed")
#> [1] "/home/runner/work/_temp/Library/vascimagR/extdata/phantom/spleen_delayed.nii.gz"
vsc_example_truth("geometry")
#> # A tibble: 20 × 6
#>    phantom structure            quantity              value unit    note        
#>    <chr>   <chr>                <chr>                 <dbl> <chr>   <chr>       
#>  1 tubes   straight tube        radius                  3   mm      NA          
#>  2 tubes   straight tube        length                 70   mm      NA          
#>  3 tubes   curved tube          radius                  4   mm      NA          
#>  4 tubes   curved tube          length                 83.8 mm      arc of 120 …
#>  5 tubes   curved tube          radius_of_curvature    40   mm      NA          
#>  6 carotid carotid              radius                  3   mm      outside the…
#>  7 carotid narrowing            minimum_radius          1.8 mm      NA          
#>  8 carotid narrowing            diameter_stenosis      40   percent concentric;…
#>  9 carotid narrowing            area_stenosis          64   percent NA          
#> 10 carotid narrowing            position_z            -10   mm      NA          
#> 11 carotid pseudoaneurysm       volume                173.  mm3     sac voxels …
#> 12 carotid pseudoaneurysm       position_z             15   mm      NA          
#> 13 carotid intramural haematoma volume                134.  mm3     NA          
#> 14 aorta   aorta                radius_proximal        15   mm      tapers line…
#> 15 aorta   aorta                radius_distal          11   mm      NA          
#> 16 aorta   aorta                length                246.  mm      centreline …
#> 17 aorta   intimal flap         length                 15   mm      z from -7 t…
#> 18 aorta   pseudoaneurysm       volume               1644   mm3     sac voxels …
#> 19 aorta   pseudoaneurysm       position_z             25   mm      NA          
#> 20 aorta   periaortic haematoma volume              16060   mm3     NA          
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
