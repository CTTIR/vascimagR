# Getting started: measuring vascular injuries on CT angiography

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and
will resolve after publication.

``` r

library(vascimagR)
library(ggplot2)
```

In vascimagR, the following parameters used in trauma studies are
derived from CT angiography of injured vessels: vessel diameters and
narrowing, pseudoaneurysm and haematoma volumes, the length of an
intimal flap, active extravasation of contrast across contrast phases,
and the clinical grades built on them (Biffl/Denver, the blunt thoracic
aortic injury schemes, AAST 2018 and WSES). Everything in this vignette
runs in R on small synthetic phantoms that ship with the package; no
external tool and no patient data are needed.

## What ships with the package

[`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)
returns paths to NIfTI files. Each phantom is drawn from geometric
shapes with known truth, so every measurement can be checked.

| Phantom | Voxel size | Contents |
|----|----|----|
| `tubes` | 0.5 mm | a straight tube (radius 3 mm) and a curved tube (radius 4 mm, bend radius 40 mm) |
| `carotid` | 0.5 mm | an S-shaped carotid-like artery with a 40 % narrowing, intramural haematoma and a pseudoaneurysm |
| `aorta` | 1 mm | ascending aorta, arch and descending aorta with an intimal flap at the isthmus, a pseudoaneurysm and periaortic haematoma |
| `spleen` | 2 mm | arterial, portal venous and delayed phase of an injured spleen: active bleeding that grows, a pseudoaneurysm that washes out, haemoperitoneum and a sentinel clot |
| `vessel_anatomy` | 1.5 mm | a real label map of the large arteries and veins from the TotalSegmentator data set (CC BY 4.0) |

``` r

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
```

Two label schemes are used.
[`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md)
names the injury classes of the lesion masks; `vsc_labels("phantom")`
names the vessel and organ classes of the phantoms’ anatomy masks
(`what = "vessels"`).

``` r

vsc_labels()
#> # A tibble: 7 × 3
#>   label name      description                                             
#>   <int> <chr>     <chr>                                                   
#> 1     1 PSA       Pseudoaneurysm or other contained vascular injury       
#> 2     2 flap      Intimal flap or intraluminal thrombus                   
#> 3     3 IMH       Intramural haematoma                                    
#> 4     4 AE        Active extravasation of contrast                        
#> 5     5 haematoma Haematoma (organ, retroperitoneal, pelvic or periaortic)
#> 6     6 HP        Haemoperitoneum (free intraperitoneal blood)            
#> 7     7 clot      Sentinel clot
```

## Reading and looking at an image

[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)
reads NIfTI files (and
[`read_nrrd()`](https://cttir.github.io/vascimagR/reference/read_nrrd.md),
[`read_dicom_series()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
and
[`read_dicom_seg()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
read NRRD, DICOM series and DICOM Segmentation objects). Images are
stored with their voxel-to-world affine; plots always show the patient’s
right on the left of the picture.

``` r

ct <- read_image(vsc_example("aorta"))
ct
#> <vsc_image> 53 x 101 x 159 voxels of 1 x 1 x 1 mm; values -117 to 338
#> File: /home/runner/work/_temp/Library/vascimagR/extdata/phantom/aorta.nii.gz
lesions <- vsc_example("aorta", "mask")
# axial slice index at a given height (z, mm) of this RAS-stored image
slice_at <- function(img, z) round((solve(img$affine) %*% c(0, 0, z, 1))[3]) + 1
no_legend <- theme(legend.position = "none")
p_flap <- plot_slice(ct, lesions, slice = slice_at(ct, 0)) + no_legend
p_psa <- plot_slice(ct, lesions, slice = slice_at(ct, 25)) + no_legend
if (has_pw) {
  patchwork::wrap_plots(p_flap, p_psa) +
    patchwork::plot_annotation(theme = theme(
      plot.background = element_rect(fill = "black", colour = NA)))
} else {
  p_psa
}
```

![](getting-started_files/figure-html/slice-1.png)

The lesion map holds the intimal flap (left: the thin yellow line inside
the descending aorta, with the periaortic haematoma in blue behind it)
and the pseudoaneurysm (right: the pink sac on the descending aorta at
the isthmus). The ascending aorta is the circle at the top. A maximum
intensity projection with the outline of the vessel mask gives an
angiographic overview:

``` r

plot_mip(ct, axis = "sagittal", mask = vsc_example("aorta", "vessels"))
```

![](getting-started_files/figure-html/mip-1.png)

## Real anatomy

The anatomy example is a label map of the aorta, its arch branches, the
iliac arteries, the inferior vena cava and portal vein, the heart, the
kidneys and the spine of one adult from the TotalSegmentator training
data (masks only, no CT intensities). It is useful to try the geometry
functions on realistic shapes.

``` r

anat <- vsc_example("vessel_anatomy")
lesion_volumes(anat, labels = vsc_labels("anatomy")[, c("label", "name")],
               components = FALSE)
#> # A tibble: 14 × 6
#>    label name                  n_voxels volume_ml n_components largest_ml
#>    <int> <chr>                    <int>     <dbl>        <int>      <dbl>
#>  1     1 aorta                    67797    229.             NA         NA
#>  2     2 brachiocephalic trunk     1293      4.36           NA         NA
#>  3     3 subclavian R              2137      7.21           NA         NA
#>  4     4 subclavian L              1887      6.37           NA         NA
#>  5     5 common carotid R           883      2.98           NA         NA
#>  6     6 common carotid L           986      3.33           NA         NA
#>  7     7 common iliac artery R     6099     20.6            NA         NA
#>  8     8 common iliac artery L     6887     23.2            NA         NA
#>  9     9 IVC                      30365    102.             NA         NA
#> 10    10 portal vein               9047     30.5            NA         NA
#> 11    11 heart                   172851    583.             NA         NA
#> 12    12 kidney R                 37176    125.             NA         NA
#> 13    13 kidney L                 34511    116.             NA         NA
#> 14    14 spine                   192760    651.             NA         NA
```

``` r

arteries <- injury_mesh(anat, labels = vsc_labels("anatomy"),
                        select = c(1:10, 12:13), method = "smooth", step = 2)
plot_injury_3d(arteries, azimuth = 90, elevation = 10,
               title = "Vessels and kidneys", legend = FALSE)
```

![](getting-started_files/figure-html/anatomy-3d-1.png)

## A first measurement: the aortic centerline

[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
finds the centerline of a vessel mask, with side branches, the arc
length and the inscribed radius at every point.
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
then measures the vessel in planes orthogonal to the centerline.

``` r

vessels <- read_image(vsc_example("aorta", "vessels"))
cl <- vessel_centerline(vessels, label = 1)
cl
#> <vsc_centerline> 1 branch, 259 points; main branch 243.2 mm, median radius 12.4
#> mm
prof <- vessel_profile(vessels, cl, label = 1)
head(prof[, c("arc_mm", "area_mm2", "eq_diameter_mm", "ellipticity")])
#> # A tibble: 6 × 4
#>   arc_mm area_mm2 eq_diameter_mm ellipticity
#>    <dbl>    <dbl>          <dbl>       <dbl>
#> 1   0        681.           29.5        1.06
#> 2   1.78     681.           29.4        1.06
#> 3   2.40     681.           29.4        1.06
#> 4   3.17     681.           29.4        1.06
#> 5   4.05     681.           29.4        1.06
#> 6   5.01     680            29.4        1.05
```

``` r

plot_vessel_profile(contour_abnormality(prof))
```

![](getting-started_files/figure-html/profile-1.png)

The bulge at 145 to 158 mm of arc length is the pseudoaneurysm: the
measured diameter leaves the smooth taper of the aorta (dashed) and the
open circles mark the abnormal sections. The drop at the far end is the
closed end of the phantom vessel, where the cutting planes leave the
lumen. The [vessel geometry
vignette](https://cttir.github.io/vascimagR/articles/vessel-geometry.md)
goes through stenosis, curved planar reformation, flap length and
pseudoaneurysm volume; the [bleeding
vignette](https://cttir.github.io/vascimagR/articles/bleeding.md)
through contrast phases, active extravasation and haemoperitoneum; the
[scores
vignette](https://cttir.github.io/vascimagR/articles/vascular-scores.md)
through the clinical grades.

## Segmentation

The measurement functions take masks. vascimagR does not segment CT by
itself; masks come from any tool.
[`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md)
runs the open TotalSegmentator vessel classes as an optional external
program, and
[`nnunet_predict()`](https://cttir.github.io/vascimagR/reference/nnunet_predict.md)
runs a user’s own nnU-Net model. Both are plain subprocess calls; check
what is installed with:

``` r

check_totalseg()
check_nnunet()
check_vmtk()
```

## Open data

[`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md)
lists open vascular and trauma imaging data sets with their licences.
Only data under CC0 or CC BY may be bundled; the others (for example the
RSNA abdominal trauma data, AVT or TopCoW) are for validation and
teaching only.

``` r

ds <- vsc_datasets()
ds[, c("id", "licence", "redistributable")]
#> # A tibble: 29 × 3
#>    id                 licence                                    redistributable
#>    <chr>              <chr>                                      <lgl>          
#>  1 rsna-atd           competition rules: non-commercial incl. a… FALSE          
#>  2 rsna-ratic         RSNA research-use agreement: non-commerci… FALSE          
#>  3 totalseg-v3        CC BY 4.0                                  TRUE           
#>  4 totalseg-v2-small  CC BY 4.0                                  TRUE           
#>  5 abdomenatlas3-mini CC BY-NC-SA 4.0 (Hugging Face) vs CC BY-N… FALSE          
#>  6 amos22             CC BY 4.0                                  TRUE           
#>  7 msd-task08         CC BY-SA 4.0                               FALSE          
#>  8 ircadb-01          CC BY-NC-ND 4.0                            FALSE          
#>  9 kipa22             unknown                                    FALSE          
#> 10 flare22            not stated                                 FALSE          
#> # ℹ 19 more rows
```
