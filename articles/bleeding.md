# Bleeding: contrast phases, active extravasation and haemoperitoneum

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and
will resolve after publication.

``` r

library(vascimagR)
library(ggplot2)
```

On multiphase CT of an injured solid organ, contrast outside the vessels
means a vascular injury. The type of injury is distinguished by the
change in contrast between phases: active bleeding grows and keeps its
density or fades only slowly into a larger pool, while a contained
vascular injury (pseudoaneurysm, arteriovenous fistula) follows the
attenuation of the vessels and washes out (AAST Organ Injury Scale
2018). This vignette measures both on the spleen phantom, together with
the haemoperitoneum and the sentinel clot.

## The phantom

`vsc_example("spleen", phase = ...)` is an abdomen at 2 mm with the
aorta, portal vein, spleen, liver, left kidney and a vertebra, in three
phases. The spleen holds a pseudoaneurysm and an active bleed at its
lower pole that grows through the capsule into the perisplenic space;
blood fills the left paracolic gutter, with a denser clot next to the
spleen.

``` r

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
ves <- read_image(vsc_example("spleen", "vessels"))
vsc_labels("phantom")
#> # A tibble: 9 × 3
#>   label name          description                       
#>   <int> <chr>         <chr>                             
#> 1     1 aorta         Aorta (lumen)                     
#> 2     2 carotid       Carotid artery (lumen)            
#> 3     3 portal vein   Portal and splenic vein (lumen)   
#> 4     4 spleen        Spleen                            
#> 5     5 liver         Liver                             
#> 6     6 kidney L      Left kidney                       
#> 7     7 vertebra      Vertebra                          
#> 8     8 straight tube Straight test tube of known radius
#> 9     9 curved tube   Curved test tube of known radius
phases <- c("arterial", "portal", "delayed")
cts <- setNames(lapply(phases, function(p) read_image(vsc_example("spleen", phase = p))),
                phases)
```

## Which phase is it?

[`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
decides the contrast phase from the attenuation of the aorta and the
portal vein, measured with
[`roi_hu()`](https://cttir.github.io/vascimagR/reference/roi_hu.md) in
eroded masks (for example from TotalSegmentator’s `aorta` and
`portal_vein_and_splenic_vein` classes).

``` r

hu <- sapply(cts, function(ct) c(aorta = roi_hu(ct, ves, label = 1),
                                 portal = roi_hu(ct, ves, label = 3)))
hu
#>        arterial portal delayed
#> aorta       320  170.0     120
#> portal      110  179.5     125
ct_phase(hu["aorta", ], hu["portal", ])
#> # A tibble: 3 × 4
#>   aorta_hu portal_hu difference phase        
#>      <dbl>     <dbl>      <dbl> <chr>        
#> 1      320      110       210   arterial     
#> 2      170      180.       -9.5 portal_venous
#> 3      120      125        -5   delayed
ct_phase_thresholds()
#>     enhanced arterial_gap       portal 
#>           85           90          140
```

Compare the result with the phases the phantom was drawn in (arterial,
portal venous, delayed). The thresholds were calibrated on open
multiphase liver CT (see
[`?ct_phase`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
and the validation article); the boundary between the portal venous and
the delayed phase depends most on the injection protocol, so check the
thresholds against your own.

## Candidates of active extravasation

[`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
keeps voxels in the attenuation range of extravasated contrast (85 to
370 HU by default) that are not vessels (the `exclude` mask), not bone
and, inside an organ, clearly denser than the enhancing parenchyma.

``` r

organs <- ves
organs$data[!organs$data %in% 4:6] <- 0L      # spleen, liver, kidney
vessels <- ves
vessels$data[!vessels$data %in% c(1L, 3L)] <- 0L  # aorta, portal vein
cand <- lapply(cts, detect_extravasation, exclude = vessels, organs = organs)
cand$delayed[, c("component", "volume_ml", "mean_hu", "organ", "axial_perimeter_mm")]
#> # A tibble: 1 × 5
#>   component volume_ml mean_hu organ axial_perimeter_mm
#>       <int>     <dbl>   <dbl> <int>              <dbl>
#> 1         1      4.12    190.    NA                 88
```

## Growth or washout

[`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)
matches the candidates of all phases and classifies each lesion.

``` r

dyn <- extravasation_dynamics(cts, exclude = vessels, organs = organs)
knitr::kable(dyn[, c("lesion", "class", "volume_ml_arterial", "volume_ml_portal",
                     "volume_ml_delayed", "hu_arterial", "hu_delayed",
                     "perimeter_change_pct", "avce_class")], digits = 2)
```

| lesion | class | volume_ml_arterial | volume_ml_portal | volume_ml_delayed | hu_arterial | hu_delayed | perimeter_change_pct | avce_class |
|---:|:---|---:|---:|---:|---:|---:|---:|:---|
| 1 | active_bleeding | 0.26 | 1.43 | 4.12 | 82.07 | 189.93 | 40 | slow |
| 2 | contained_vascular_injury | 0.88 | 0.25 | 0.00 | 300.35 | 115.01 | 40 | slow |

From the arterial to the delayed phase, the active bleed increases more
than tenfold. The pseudoaneurysm remains unchanged in size and decreases
in density in parallel with the vessels. The change of the axial
perimeter of the bleed between the arterial and portal venous phases
gives its dynamics class after Chomchalerm et al. (2025):
[`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md).

``` r

# axial slice index at a height z (mm) of these RAS-stored images
slice_at <- function(img, z) round((solve(img$affine) %*% c(0, 0, z, 1))[3]) + 1
# crop a vsc_image to one axial slice around a point (world mm)
crop <- function(img, centre, half_mm = 30) {
  ijk <- round((solve(img$affine) %*% c(centre, 1))[1:3]) + 1
  h <- c(ceiling(half_mm / img$pixdim[1:2]), 0)
  lo <- pmax(ijk - h, 1)
  hi <- pmin(ijk + h, dim(img$data))
  out <- img
  out$data <- img$data[lo[1]:hi[1], lo[2]:hi[2], lo[3]:hi[3], drop = FALSE]
  out$affine[1:3, 4] <- img$affine[1:3, 4] + img$affine[1:3, 1:3] %*% (lo - 1)
  out
}
ae_label <- data.frame(label = 1, name = "AE", colour = "#D55E00")
panel <- function(centre, what) {
  lapply(phases, function(p) {
    m <- attr(cand[[p]], "mask")
    m$data <- (m$data > 0) * 1L
    plot_slice(crop(cts[[p]], centre), crop(m, centre), slice = 1,
               labels = ae_label, alpha = 0.45) +
      labs(title = paste(what, "-", p), subtitle = NULL) +
      theme(legend.position = "none", plot.title = element_text(size = 10))
  })
}
rows <- c(panel(c(-88, -26, -28), "bleed"), panel(c(-68, -18, 15), "sac"))
if (has_pw) {
  patchwork::wrap_plots(rows, nrow = 2) +
    patchwork::plot_annotation(theme = theme(
      plot.background = element_rect(fill = "black", colour = NA)))
} else {
  rows[[3]]
}
```

![](bleeding_files/figure-html/panel-1.png)

Candidates of each phase in orange, on 6 cm crops of the axial slice.
Top row: the active bleed at the lower pole of the spleen, from a small
jet in the arterial phase to a large pool beyond the capsule in the
delayed phase. Bottom row: the pseudoaneurysm inside the spleen, as
dense as the aorta in the arterial phase; it fades with the vessels and
drops out of the attenuation window.

## Inside the organ or beyond it

The AAST 2018 grade of a splenic vascular injury depends on whether
active bleeding stays within the spleen (grade IV) or extends into the
peritoneum (grade V).
[`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md)
measures the part of each lesion inside the organ:

``` r

lesions <- read_image(vsc_example("spleen", "mask", phase = "delayed"))
cont <- bleed_containment(lesions, ves, label = 4)
cont
#> # A tibble: 4 × 6
#>   lesion volume_ml inside_ml outside_ml fraction_inside extends_beyond
#>    <int>     <dbl>     <dbl>      <dbl>           <dbl> <lgl>         
#> 1      1      0.88     0.88        0              1     FALSE         
#> 2      4      4.12     2.01        2.11           0.487 TRUE          
#> 3      6     71.7     13.0        58.7            0.181 TRUE          
#> 4      7      1.50     0.304       1.2            0.202 TRUE
beyond <- cont$extends_beyond[cont$lesion == 4]
grade_aast_vascular("spleen", vascular_injury = TRUE, active_bleeding = TRUE,
                    bleeding_beyond = beyond)
#> # A tibble: 1 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 spleen              5                NA     5 FALSE
```

## Haemoperitoneum and sentinel clot

[`haemoperitoneum_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md)
segments fluid of blood density (30 to 70 HU) in the peritoneal cavity
after a median filter;
[`sentinel_clot()`](https://cttir.github.io/vascimagR/reference/sentinel_clot.md)
finds the densest collection of clotted blood, which points to the
bleeding organ (Orwig and Federle 1989).

``` r

cavity <- vsc_example("spleen", "cavity")
hp <- haemoperitoneum_volume(cts$portal, cavity, exclude = ves)
hp
#> # A tibble: 1 × 3
#>   volume_ml mean_hu n_components
#>       <dbl>   <dbl>        <int>
#> 1      71.3    40.4            2
sentinel_clot(cts$portal, attr(hp, "mask"), organs = ves)
#> # A tibble: 2 × 8
#>    rank volume_ml mean_hu     x     y     z nearest_organ distance_mm
#>   <int>     <dbl>   <dbl> <dbl> <dbl> <dbl> <chr>               <dbl>
#> 1     1     2.19     55.1 -96.8 -22.0  5.04 spleen                  2
#> 2     2     0.672    10    53.8   5   60    liver                   2
```

``` r

blood <- attr(hp, "mask")
plot_slice(cts$portal, blood, slice = slice_at(cts$portal, 5),
           window = "soft_tissue",
           labels = data.frame(label = 1, name = "HP"))
```

![](bleeding_files/figure-html/hp-slice-1.png)

## A haematoma around a vessel

[`haematoma_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md)
grows a haematoma of blood density from a seed point (or takes all of it
in a region) and reports the voxel volume next to the ABC/2 estimate
used in many clinical studies.

``` r

aorta_ct <- read_image(vsc_example("aorta"))
hm <- haematoma_volume(aorta_ct, seed = c(-5, -40, 5))
hm
#> # A tibble: 1 × 7
#>   component volume_ml mean_hu abc2_ml     x     y     z
#>       <int>     <dbl>   <dbl>   <dbl> <dbl> <dbl> <dbl>
#> 1         1      16.0    49.2    18.2 -4.37 -40.0  4.74
pelvic_haematoma_risk(hm$volume_ml)
#> [1] FALSE
```
