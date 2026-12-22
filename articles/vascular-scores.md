# Clinical grades and scores of vascular injury

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and
will resolve after publication.

``` r

library(vascimagR)
library(ggplot2)
```

Grading systems for vascular injury are based on a limited number of
imaging features and clinical findings. vascimagR encodes each of them
as a vectorised R function that takes those features, so the grades can
be computed for a whole study table at once and fed directly from the
measurements of the geometry and bleeding functions. The help page of
every function cites the original definition; where only a secondary
source was available this is stated there. The functions encode the
logic of each system in their own words: they do not reproduce the
published tables.

Missing inputs are handled conservatively: an unknown feature is set
once to absent and once to present, and the grade is `NA` only when the
two results differ.

## Blunt cerebrovascular injury

### Screening

[`bcvi_screen()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)
checks a patient table against the Denver criteria, the expanded Denver
criteria (2012 and 2016) and the Memphis criteria and reports which
criteria fired.
[`bcvi_criteria()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)
lists the criteria and the sets they belong to.

``` r

crit <- bcvi_criteria()
table(crit$type)
#> 
#> risk factor        sign 
#>          23           7
colSums(crit[, c("denver", "denver_expanded_2012", "denver_expanded_2016",
                 "memphis")])
#>               denver denver_expanded_2012 denver_expanded_2016 
#>                   14                   26                   27 
#>              memphis 
#>                    6
```

``` r

patients <- data.frame(
  mandible_fracture = c(TRUE, FALSE, FALSE),
  lefort_2_3 = c(FALSE, TRUE, FALSE),
  cervical_bruit = c(FALSE, FALSE, FALSE),
  horner_syndrome = c(FALSE, FALSE, TRUE)
)
bcvi_screen(patients, "denver")
#> # A tibble: 3 × 5
#>   criteria screen_positive n_fired fired        not_recorded                    
#>   <chr>    <lgl>             <int> <chr>        <chr>                           
#> 1 denver   NA                    0 ""           arterial_haemorrhage; expanding…
#> 2 denver   TRUE                  1 "lefort_2_3" arterial_haemorrhage; expanding…
#> 3 denver   NA                    0 ""           arterial_haemorrhage; expanding…
bcvi_screen(patients, "denver_expanded_2012")
#> # A tibble: 3 × 5
#>   criteria             screen_positive n_fired fired             not_recorded   
#>   <chr>                <lgl>             <int> <chr>             <chr>          
#> 1 denver_expanded_2012 TRUE                  1 mandible_fracture arterial_haemo…
#> 2 denver_expanded_2012 TRUE                  1 lefort_2_3        arterial_haemo…
#> 3 denver_expanded_2012 TRUE                  1 horner_syndrome   arterial_haemo…
bcvi_screen(patients, "memphis")
#> # A tibble: 3 × 5
#>   criteria screen_positive n_fired fired             not_recorded               
#>   <chr>    <lgl>             <int> <chr>             <chr>                      
#> 1 memphis  NA                    0 ""                neuro_exam_incongruous; cs…
#> 2 memphis  TRUE                  1 "lefort_2_3"      neuro_exam_incongruous; cs…
#> 3 memphis  TRUE                  1 "horner_syndrome" neuro_exam_incongruous; cs…
```

The first patient has only a mandible fracture: positive under the
expanded criteria, but with criteria not recorded the other sets cannot
be decided and give `NA`.

### Grading: Biffl (Denver) scale

[`grade_biffl()`](https://cttir.github.io/vascimagR/reference/grade_biffl.md)
takes the CT angiographic features of a cervical artery. Grade I (below
25 %) and grade II (25 % or more) are distinguished by the degree of
luminal narrowing obtained directly from
[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md).

``` r

grade_biffl(dissection = TRUE, narrowing_pct = c(10, 25, 60))
#> [1] 1 2 2
grade_biffl(pseudoaneurysm = TRUE)
#> [1] 3
grade_biffl(occlusion = TRUE)
#> [1] 4
grade_biffl(transection = TRUE)
#> [1] 5
```

From the carotid phantom:

``` r

cv <- read_image(vsc_example("carotid", "vessels"))
cl <- vessel_centerline(cv, label = 2)
prof <- vessel_profile(cv, cl, label = 2)
narrowing <- stenosis_percent(prof)$percent
psa <- detect_pseudoaneurysm(cv, cl, prof, label = 2)
c(narrowing_pct = round(narrowing, 1), pseudoaneurysm = nrow(psa) > 0)
#>  narrowing_pct pseudoaneurysm 
#>           38.9            1.0
grade_biffl(dissection = TRUE, narrowing_pct = narrowing,
            pseudoaneurysm = nrow(psa) > 0)
#> [1] 3
```

## Blunt thoracic aortic injury

Four schemes grade the same few features: the length of the intimal
flap, intramural haematoma, an abnormal external contour of the aorta
(pseudoaneurysm), free extravasation and haemothorax.
[`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md)
takes the features once and the scheme as an argument;
[`btai_crosswalk()`](https://cttir.github.io/vascimagR/reference/btai_crosswalk.md)
shows all four side by side.

``` r

grade_btai(flap_length_mm = c(0, 6, 10, 14))
#> [1] 0 1 1 1
grade_btai(flap_length_mm = c(0, 6, 10, 14), scheme = "vancouver")
#> [1] 0 1 1 2
grade_btai(external_contour_abnormality = TRUE, haemothorax = c(FALSE, TRUE),
           scheme = "harborview2016")
#> [1] "moderate" "severe"
knitr::kable(btai_crosswalk())
```

| lesion | flap_length_mm | imh | external_contour_abnormality | free_extravasation | haemothorax | svs | harborview2012 | harborview2016 | vancouver |
|:---|---:|:---|:---|:---|:---|---:|---:|:---|---:|
| no injury | 0 | FALSE | FALSE | FALSE | FALSE | 0 | 0 | none | 0 |
| intimal tear \< 10 mm | 5 | FALSE | FALSE | FALSE | FALSE | 1 | 1 | minimal | 1 |
| intimal flap 10 mm | 10 | FALSE | FALSE | FALSE | FALSE | 1 | 2 | minimal | 1 |
| large intimal flap \> 10 mm | 15 | FALSE | FALSE | FALSE | FALSE | 1 | 2 | minimal | 2 |
| intramural haematoma | 0 | TRUE | FALSE | FALSE | FALSE | 2 | 1 | minimal | 1 |
| pseudoaneurysm | 0 | FALSE | TRUE | FALSE | FALSE | 3 | 3 | moderate | 3 |
| rupture with haemothorax | 0 | FALSE | TRUE | FALSE | TRUE | 4 | 4 | severe | 3 |
| active extravasation | 0 | FALSE | TRUE | TRUE | FALSE | 4 | 4 | severe | 4 |

The aortic phantom’s flap is measured with
[`flap_length()`](https://cttir.github.io/vascimagR/reference/flap_length.md):

``` r

av <- read_image(vsc_example("aorta", "vessels"))
acl <- vessel_centerline(av, label = 1)
flap <- flap_length(read_image(vsc_example("aorta")), av, acl, label = 1)
knitr::kable(btai_crosswalk(flap_length_mm = flap$length_mm[1],
                            external_contour_abnormality = TRUE), digits = 1)
```

| flap_length_mm | imh | external_contour_abnormality | free_extravasation | haemothorax | svs | harborview2012 | harborview2016 | vancouver |
|---:|:---|:---|:---|:---|---:|---:|:---|---:|
| 15.4 | FALSE | TRUE | FALSE | FALSE | 3 | 3 | moderate | 3 |

## Solid organs: AAST 2018 vascular injury and WSES

The 2018 update of the AAST Organ Injury Scale for spleen, liver and
kidney added the vascular findings on CT: a contained vascular injury
(pseudoaneurysm or arteriovenous fistula) or active bleeding confined to
the organ, versus active bleeding extending beyond it into the
peritoneum or retroperitoneum.
[`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md)
gives the vascular grade and combines it with a parenchymal grade
supplied by the user.

``` r

grade_aast_vascular("spleen", vascular_injury = TRUE)
#> # A tibble: 1 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 spleen              4                NA     4 FALSE
grade_aast_vascular("spleen", active_bleeding = TRUE,
                    bleeding_beyond = c(FALSE, TRUE))
#> # A tibble: 2 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 spleen              4                NA     4 FALSE   
#> 2 spleen              5                NA     5 FALSE
grade_aast_vascular(c("liver", "kidney"), vascular_injury = TRUE,
                    parenchymal_grade = c(2, 4))
#> # A tibble: 2 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 liver               3                 2     3 TRUE    
#> 2 kidney              3                 4     4 TRUE
```

Whether bleeding extends beyond the organ is measured on the spleen
phantom with
[`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md):

``` r

ves <- vsc_example("spleen", "vessels")
cont <- bleed_containment(vsc_example("spleen", "mask", phase = "delayed"),
                          ves, label = 4)
cont
#> # A tibble: 4 × 6
#>   lesion volume_ml inside_ml outside_ml fraction_inside extends_beyond
#>    <int>     <dbl>     <dbl>      <dbl>           <dbl> <lgl>         
#> 1      1      0.88     0.88        0              1     FALSE         
#> 2      4      4.12     2.01        2.11           0.487 TRUE          
#> 3      6     71.7     13.0        58.7            0.181 TRUE          
#> 4      7      1.50     0.304       1.2            0.202 TRUE
aast <- grade_aast_vascular("spleen", active_bleeding = TRUE,
                            bleeding_beyond = cont$extends_beyond[cont$lesion == 4])
aast
#> # A tibble: 1 × 5
#>   organ  vascular_grade parenchymal_grade grade complete
#>   <chr>           <int>             <int> <int> <lgl>   
#> 1 spleen              5                NA     5 FALSE
```

The WSES classification adds haemodynamic status to the anatomical
grade.
[`wses_instability()`](https://cttir.github.io/vascimagR/reference/wses_instability.md)
applies the WSES definition of instability. The shock index is
calculated by
[`shock_index()`](https://cttir.github.io/vascimagR/reference/wses_instability.md)
as the ratio of heart rate to systolic pressure.

``` r

shock_index(hr = c(80, 120), sbp = c(120, 100))
#> [1] 0.6666667 1.2000000
unstable <- wses_instability(sbp = 85, hr = 115, signs_of_hypoperfusion = TRUE)
unstable
#> [1] TRUE
wses_class("spleen", aast_grade = aast$grade, unstable = unstable)
#> [1] 4
wses_class("spleen", aast_grade = 1:5, unstable = FALSE)
#> [1] 1 1 2 3 3
wses_class("pelvis", pelvic_pattern = c("LC-I", "APC-III", "VS"),
           unstable = c(FALSE, FALSE, TRUE))
#> [1] 1 2 4
```

## Bleeding

[`pelvic_haematoma_risk()`](https://cttir.github.io/vascimagR/reference/pelvic_haematoma_risk.md)
flags pelvic haematoma volumes above the 500 mL found by Blackmore et
al. (2003) to carry a higher risk of arterial injury;
[`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md)
gives the dynamics class of active vascular contrast extravasation from
the change of a 2D measure between the arterial and the portal venous
phase (Chomchalerm et al. 2025).

``` r

pelvic_haematoma_risk(c(120, 500, 650))
#> [1] FALSE FALSE  TRUE
avce_class(ap = c(20, 20, 20), pvp = c(60, 90, 120))
#> # A tibble: 3 × 2
#>   pct_change class   
#>        <dbl> <ord>   
#> 1        200 slow    
#> 2        350 moderate
#> 3        500 rapid
avce_class(ap = 30, pvp = 400, measure = "area")
#> # A tibble: 1 × 2
#>   pct_change class   
#>        <dbl> <ord>   
#> 1      1233. moderate
```

``` r

grid <- data.frame(pct = seq(0, 600, by = 5))
grid$class <- avce_class(ap = 100, pvp = 100 + grid$pct)$class
ggplot(grid, aes(pct, 1, fill = class)) +
  geom_tile() +
  scale_fill_manual(values = c(slow = "#5B9279", moderate = "#E8A33D",
                               rapid = "#B03A48")) +
  scale_y_continuous(breaks = NULL) +
  labs(x = "Change of the extravasation perimeter, arterial to portal venous (%)",
       y = NULL, fill = "AVCE class") +
  theme_minimal() +
  theme(legend.position = "bottom")
```

![](vascular-scores_files/figure-html/avce-plot-1.png)

## Extremity and bowel

[`mess()`](https://cttir.github.io/vascimagR/reference/mess.md) is the
Mangled Extremity Severity Score (the point table is taken from a
secondary source, see the help page),
[`api_index()`](https://cttir.github.io/vascimagR/reference/api_index.md)
the arterial pressure index (a value below 0.90 calls for imaging of the
limb’s arteries) and
[`bips()`](https://cttir.github.io/vascimagR/reference/bips.md) the
Bowel Injury Prediction Score.

``` r

mess(skeletal = "high", ischaemia = "pulseless", ischaemia_hours = c(2, 8),
     shock = "transient", age = 45)
#> [1] 7 9
api <- api_index(distal_pressure = c(120, 95), reference_pressure = 125)
api
#> [1] 0.96 0.76
api < 0.90
#> [1] FALSE  TRUE
bips(wbc = c(12, 18), tenderness = c(TRUE, TRUE), mesenteric_ct_grade = c(2, 4))
#> [1] 1 3
```
