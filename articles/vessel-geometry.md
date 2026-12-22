# Vessel geometry: centerlines, diameters, stenosis and CPR

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and
will resolve after publication.

``` r

library(vascimagR)
library(ggplot2)
```

Most signs of arterial injury on CT angiography are changes of the
vessel’s shape: a narrowing (Biffl grade II), an intimal flap, an
outpouching (pseudoaneurysm, Biffl grade III; external contour
abnormality of the aorta). These features are measured on the supplied
phantoms, for which the underlying geometry is known.

``` r

truth <- vsc_example_truth("geometry")
```

## Centerline and diameter of a known tube

[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
works on any binary or labelled vessel mask. It follows the vessel from
its wider end, splits off side branches longer than `min_branch_mm`,
resamples the path at `spacing_mm` and records the radius of the largest
inscribed sphere at each point.
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
cuts the mask in planes orthogonal to the centerline and measures the
cross-section: its area, the diameter of the circle of the same area
(equivalent diameter), the smallest and largest caliper diameter and
their ratio.

``` r

tubes <- read_image(vsc_example("tubes", "vessels"))
straight <- vessel_centerline(tubes, label = 8)
curved <- vessel_centerline(tubes, label = 9)
c(straight = straight$branches$length_mm, curved = curved$branches$length_mm)
#> straight   curved 
#> 67.95597 84.73272
truth[truth$phantom == "tubes", c("structure", "quantity", "value")]
#> # A tibble: 5 × 3
#>   structure     quantity            value
#>   <chr>         <chr>               <dbl>
#> 1 straight tube radius                3  
#> 2 straight tube length               70  
#> 3 curved tube   radius                4  
#> 4 curved tube   length               83.8
#> 5 curved tube   radius_of_curvature  40
prof_curved <- vessel_profile(tubes, curved, label = 9)
summary(prof_curved$eq_diameter_mm)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>  0.9772  7.9476  7.9739  7.7853  8.0162  8.7358
```

The curved tube is 8 mm wide along its whole 120 degree bend; the
profile stays at 8 mm because each section is cut perpendicular to the
local direction of the vessel, not along an image axis.

## Narrowing and pseudoaneurysm of a carotid-like artery

The carotid phantom has a concentric narrowing to 60 % of the normal
diameter with intramural haematoma, and a pseudoaneurysm above it.

``` r

cv <- read_image(vsc_example("carotid", "vessels"))
cct <- read_image(vsc_example("carotid"))
ccl <- vessel_centerline(cv, label = 2)
cprof <- vessel_profile(cv, ccl, image = cct, label = 2)
```

``` r

plot_mip(cct, axis = "coronal", centerline = ccl,
         mask = vsc_example("carotid", "mask"))
```

![](vessel-geometry_files/figure-html/carotid-mip-1.png)

[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md)
compares the narrowest section with a reference diameter. Three
references are offered: a NASCET-like one (the normal vessel distal to
the narrowing), a local one (the mean of the vessel on both sides) and
the area-based one.

``` r

st <- stenosis_percent(cprof)
st
#> # A tibble: 1 × 10
#>   branch method      at_mm      x        y     z minimum reference percent
#>    <int> <chr>       <dbl>  <dbl>    <dbl> <dbl>   <dbl>     <dbl>   <dbl>
#> 1      1 nascet_like  46.1 -0.780 8.58e-59 -9.98    3.61      5.91    38.9
#> # ℹ 1 more variable: n_reference <int>
stenosis_percent(cprof, method = "area")$percent
#> [1] 62.72727
stenosis_percent(cprof, method = "local_reference")$percent
#> [1] 38.94861
truth[truth$structure == "narrowing", c("quantity", "value")]
#> # A tibble: 4 × 2
#>   quantity          value
#>   <chr>             <dbl>
#> 1 minimum_radius      1.8
#> 2 diameter_stenosis  40  
#> 3 area_stenosis      64  
#> 4 position_z        -10
```

[`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md)
fits a robust smooth taper to the diameter profile and marks the
sections that leave it by more than `z_threshold` robust standard
deviations. The narrowing (dashed line) and the pseudoaneurysm are both
visible:

``` r

plot_vessel_profile(contour_abnormality(cprof), mark_mm = st$at_mm)
```

![](vessel-geometry_files/figure-html/carotid-profile-1.png)

[`detect_pseudoaneurysm()`](https://cttir.github.io/vascimagR/reference/detect_pseudoaneurysm.md)
integrates the excess cross-sectional area of an outpouching over its
length; it returns the sac volume and a voxel mask of it.

``` r

psa <- detect_pseudoaneurysm(cv, ccl, cprof, label = 2)
psa[, c("start_mm", "end_mm", "volume_mm3", "max_diameter_mm")]
#> # A tibble: 1 × 4
#>   start_mm end_mm volume_mm3 max_diameter_mm
#>      <dbl>  <dbl>      <dbl>           <dbl>
#> 1     16.8   25.3       134.            12.7
truth$value[truth$structure == "pseudoaneurysm" & truth$phantom == "carotid" &
              truth$quantity == "volume"]
#> [1] 173.25
```

In this example, the volume is underestimated by about a fifth. For a
sac situated on one side of a curved vessel, the orthogonal sections
near the neck do not encompass the entire sac. Report such volumes as
estimates.

The measurements feed the Biffl/Denver grade directly:

``` r

grade_biffl(dissection = TRUE, narrowing_pct = st$percent,
            pseudoaneurysm = nrow(psa) > 0)
#> [1] 3
```

A surface view of the lesions with the vessel as context:

``` r

lesion_mesh <- injury_mesh(vsc_example("carotid", "mask"))
vessel_mesh <- injury_mesh(cv, labels = vsc_labels("phantom"), select = 2)
plot_injury_3d(lesion_mesh, context = vessel_mesh, azimuth = 60,
               elevation = 10, context_alpha = 0.25,
               title = "Carotid")
```

![](vessel-geometry_files/figure-html/carotid-3d-1.png)

## The aorta: curved planar reformation and intimal flap

A curved planar reformation (CPR) shows a whole vessel in one image.
[`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md)
makes a straightened CPR (the centerline becomes a vertical line; rows
are true arc length) or a projected one (each centerline point is
projected on a screen seen from one direction, so the vessel keeps its
course). The projected CPR of the S-shaped carotid next to its
straightened CPR:

``` r

p1 <- plot_cpr(vessel_cpr(cct, ccl), marks = st$at_mm) + ggtitle("Straightened")
p2 <- plot_cpr(vessel_cpr(cct, ccl, type = "projected", view = c(-1, 0, 0))) +
  ggtitle("Projected (from the left)")
if (has_pw) patchwork::wrap_plots(p1, p2) else p1
```

![](vessel-geometry_files/figure-html/carotid-cpr-1.png)

The intramural haematoma is visible as a grey rim surrounding the
narrowed lumen (dashed line). The round outpouching above corresponds to
the pseudoaneurysm.

On the aorta the CPR shows the intimal flap:

``` r

av <- read_image(vsc_example("aorta", "vessels"))
act <- read_image(vsc_example("aorta"))
acl <- vessel_centerline(av, label = 1)
flap <- flap_length(act, av, acl, label = 1)
flap[, c("length_mm", "arc_start_mm", "arc_end_mm", "mean_hu")]
#> # A tibble: 1 × 4
#>   length_mm arc_start_mm arc_end_mm mean_hu
#>       <dbl>        <dbl>      <dbl>   <dbl>
#> 1      15.4         171.       185.    52.0
```

[`flap_length()`](https://cttir.github.io/vascimagR/reference/flap_length.md)
finds thin structures of low attenuation inside the contrast-filled
lumen (the lumen eroded by a rim, voxels more than `k` robust standard
deviations below the lumen’s attenuation) and measures their extent. The
flap of the phantom is 15 mm long. Turning the sampling line about the
vessel axis (`angle`) shows the flap edge-on and face-on:

``` r

marks <- c(flap$arc_start_mm, flap$arc_end_mm)
p1 <- plot_cpr(vessel_cpr(act, acl, width_mm = 70), marks = marks) +
  ggtitle("Angle 0")
p2 <- plot_cpr(vessel_cpr(act, acl, width_mm = 70, angle = 90), marks = marks) +
  ggtitle("Angle 90")
if (has_pw) patchwork::wrap_plots(p1, p2) else p1
```

![](vessel-geometry_files/figure-html/cpr-1.png)

The dashed lines mark the flap; the pseudoaneurysm is the outpouching
above it at the isthmus and the periaortic haematoma the grey band
alongside.

The aortic profile can be compared with the smooth taper of the vessel
itself or, for real aortas, with a reference of the normal aortic
diameter along the aorta (`reference = "aorta"`), fitted on open data
(see
[`vsc_aorta_reference()`](https://cttir.github.io/vascimagR/reference/vsc_aorta_reference.md)).

``` r

aprof <- vessel_profile(av, acl, label = 1)
apsa <- detect_pseudoaneurysm(av, acl, aprof, label = 1)
apsa[, c("start_mm", "end_mm", "volume_mm3")]
#> # A tibble: 1 × 3
#>   start_mm end_mm volume_mm3
#>      <dbl>  <dbl>      <dbl>
#> 1     139.   171.      1458.
plot_vessel_profile(contour_abnormality(aprof))
```

![](vessel-geometry_files/figure-html/aorta-profile-1.png)

With the flap length, the outpouching and the periaortic haematoma, the
phantom grades as follows in the four blunt thoracic aortic injury
schemes:

``` r

btai_crosswalk(flap_length_mm = flap$length_mm[1], imh = FALSE,
               external_contour_abnormality = nrow(apsa) > 0)
#> # A tibble: 1 × 9
#>   flap_length_mm imh   external_contour_abnorma…¹ free_extravasation haemothorax
#>            <dbl> <lgl> <lgl>                      <lgl>              <lgl>      
#> 1           15.4 FALSE TRUE                       FALSE              FALSE      
#> # ℹ abbreviated name: ¹​external_contour_abnormality
#> # ℹ 4 more variables: svs <int>, harborview2012 <int>, harborview2016 <chr>,
#> #   vancouver <int>
```

## A real aorta

The anatomy example holds a real aortic mask (TotalSegmentator, CC BY
4.0) from the aortic root to the bifurcation. The same functions apply
unchanged.

``` r

anat <- read_image(vsc_example("vessel_anatomy"))
rcl <- vessel_centerline(anat, label = 1, min_branch_mm = Inf)
rprof <- vessel_profile(anat, rcl, label = 1)
rref <- if (has_ref) "aorta" else "taper"
plot_vessel_profile(contour_abnormality(rprof, reference = rref))
```

![](vessel-geometry_files/figure-html/anatomy-1.png)
