# Validation on phantoms and open data

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and
will resolve after publication.

``` r

library(vascimagR)
library(ggplot2)
```

The assessments of vascimagR are based on two sources, namely the
supplied phantoms with exactly known reference values and open imaging
data with expert segmentations. The scripts are in the package sources
under `validation/` (`v1-phantoms.R` to `v7-rsna-extravasation.R`). Each
reads the location of its data from an environment variable, skips
cleanly when it is not set, unpacks archives to a temporary folder that
it deletes afterwards and writes only numbers to `validation/results/`.
No images or case-level data of the open collections are shown here or
shipped with the package.

| Run | Data | Licence / terms | What is measured |
|----|----|----|----|
| V1 | bundled phantoms | package (MIT) | every measure against its truth |
| V2 | TotalSegmentator v2.0.1 small subset; AVT | CC BY 4.0; AVT as its source collections (CC BY-NC-SA 4.0 or EULA) | aortic centerline and diameter profile; fit of the normal aortic diameter (TotalSegmentator only) |
| V3 | Graz type B aortic dissection (figshare 22269091) | unknown for the data files (article CC BY 4.0) | sensitivity of [`flap_length()`](https://cttir.github.io/vascimagR/reference/flap_length.md) and [`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md) |
| V4 | IDC `hcc_tace_seg` (HCC-TACE-Seg) | CC BY 4.0 | calibration and accuracy of [`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md) |
| V5 | TopCoW 2024 CTA labels; TotalSegmentator carotids | open use with attribution, commercial use needs permission; CC BY 4.0 | false-positive narrowing in presumably uninjured arteries |
| V6 | DIAS (DSA) | CC BY 4.0 | smoke test of the centerline and width on 2D angiography |
| V7 | RSNA 2023 Abdominal Trauma Detection | competition rules, non-commercial, no redistribution | detection of active extravasation (prepared, not yet run) |

Only the fitted numbers from CC BY data (the aortic diameter reference
from TotalSegmentator and the contrast-phase thresholds from
`hcc_tace_seg`) are shipped with the package; results on the other
collections are reported as summary numbers only.

## V1: phantoms

Every geometry and bleeding function on the bundled phantoms
([`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)),
compared with
[`vsc_example_truth()`](https://cttir.github.io/vascimagR/reference/vsc_example.md).

| phantom | measure | unit | truth | estimate | error | relative_error_pct |
|:---|:---|:---|---:|---:|---:|---:|
| tubes | straight tube length | mm | 70.000 | 67.960 | -2.044 | -2.920 |
| tubes | straight tube diameter (median) | mm | 6.000 | 5.991 | -0.009 | -0.154 |
| tubes | straight tube radius (distance transform) | mm | 3.000 | 3.013 | 0.013 | 0.445 |
| tubes | straight tube centerline offset (max, inner) | mm | 0.000 | 0.032 | 0.032 | Inf |
| tubes | curved tube length | mm | 83.776 | 84.730 | 0.957 | 1.142 |
| tubes | curved tube diameter (median) | mm | 8.000 | 7.974 | -0.026 | -0.327 |
| tubes | curved tube radius (distance transform) | mm | 4.000 | 3.855 | -0.145 | -3.617 |
| tubes | curved tube centerline offset (max, inner) | mm | 0.000 | 0.283 | 0.283 | Inf |
| carotid | diameter stenosis (NASCET-like) | % | 40.000 | 38.880 | -1.121 | -2.802 |
| carotid | area stenosis | % | 64.000 | 62.730 | -1.273 | -1.989 |
| carotid | pseudoaneurysm volume | mm3 | 173.250 | 134.000 | -39.270 | -22.670 |
| aorta | centerline length | mm | 245.704 | 243.200 | -2.509 | -1.021 |
| aorta | intimal flap length | mm | 15.000 | 15.360 | 0.358 | 2.386 |
| aorta | pseudoaneurysm volume | mm3 | 1644.000 | 1458.000 | -186.300 | -11.330 |
| aorta | periaortic haematoma volume | mm3 | 16060.000 | 15960.000 | -100.000 | -0.623 |
| spleen | contrast phase correct (fraction) | fraction | 1.000 | 1.000 | 0.000 | 0.000 |
| spleen | active bleeding volume, arterial | mL | 0.264 | 0.264 | 0.000 | 0.000 |
| spleen | active bleeding volume, portal | mL | 1.432 | 1.432 | 0.000 | 0.000 |
| spleen | active bleeding volume, delayed | mL | 4.120 | 4.120 | 0.000 | 0.000 |
| spleen | dynamics classes correct (2 lesions) | fraction | 1.000 | 1.000 | 0.000 | 0.000 |
| spleen | active bleeding inside spleen, delayed | mL | 1.488 | 2.008 | 0.520 | 34.950 |
| spleen | haemoperitoneum incl. clot, portal | mL | 74.784 | 71.340 | -3.440 | -4.600 |
| spleen | sentinel clot next to the spleen | fraction | 1.000 | 1.000 | 0.000 | 0.000 |

Lengths and diameters of tubes, the degree of narrowing, the flap length
and the bleeding volumes are within a few per cent of the truth. The
pseudoaneurysm volume is underestimated, most for the small sac on the
curved carotid: near the neck of a sac on one side of a vessel the
orthogonal sections do not cut all of it.

## V2: aortic geometry and the normal aortic diameter

[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
and
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
on complete aortas (aortic root to bifurcation) of the TotalSegmentator
small subset. The mean and standard deviation of the equivalent diameter
at 39 interior positions, from 2.5% to 97.5% of the root-to-bifurcation
length, form the reference used by
`contour_abnormality(reference = "aorta")`. The two mask-end sections
are excluded; the nearest interior values extend to positions 0 and 1.
All retained means, standard deviations and sample counts are unchanged
from the original fitted curve.

The stored leave-one-out table reports the historical result for the
earlier 41-position curve, including its endpoint sections. It does not
evaluate the current 39-position reference. Re-running
`validation/v2-aorta-reference.R` with the source masks produces the
current interior-curve result; that scientific validation is separate
from the package’s installation and regression checks.

| dataset | cases | complete_aortas | used_for_reference | length_mean_mm | length_sd_mm | diameter_root_mm | diameter_arch_mm | diameter_bifurcation_mm |
|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| TotalSegmentator v2.0.1 small | 102 | 54 | 40 | 508.498 | 38.99 | 32.41 | 30.49 | 18.54 |

| check | cases | mean_fraction | cases_with_any |
|:---|---:|---:|---:|
| leave-one-out sections with \|z\| \> 3 (TotalSegmentator) | 40 | 0.005 | 3 |

![](open-data-validation_files/figure-html/v2-plot-1.png)

On the Aortic Vessel Tree collection (numbers only):

*Not run.*

## V3: aortic dissection

On CT angiography of type B aortic dissection, the lumen (true and false
lumen together) is given and the flap between them must be found in the
image.

*Not run.*

## V4: contrast phase

Attenuation of the aorta and the portal vein from the expert
segmentations, looked up in every series of the same study. The
reference phase comes from the series description (unenhanced series)
and the order of the contrast-enhanced series; it is a proxy, not a
reading.

| dataset | patients | series | enhanced | arterial_gap | portal | accuracy_fitted | balanced_accuracy_fitted | accuracy_leave_one_patient_out |
|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| IDC hcc_tace_seg | 39 | 117 | 85 | 90 | 140 | 0.889 | 0.917 | 0.872 |

| reference     |   n | aorta_median | aorta_iqr | portal_median | portal_iqr |
|:--------------|----:|-------------:|----------:|--------------:|-----------:|
| arterial      |  39 |          332 |       112 |            70 |         34 |
| delayed       |   3 |          154 |         6 |           136 |          4 |
| non_contrast  |  36 |           36 |        10 |            47 |         11 |
| portal_venous |  39 |          182 |        74 |           180 |         63 |

|               | arterial | delayed | non_contrast | portal_venous |
|:--------------|---------:|--------:|-------------:|--------------:|
| arterial      |       38 |       0 |            0 |             1 |
| delayed       |        0 |       3 |            0 |             0 |
| non_contrast  |        0 |       0 |           36 |             0 |
| portal_venous |        4 |       8 |            0 |            27 |

The thresholds shipped with the package:

    #>     enhanced arterial_gap       portal 
    #>           85           90          140

## V5: narrowing in presumably uninjured arteries

The share of segments in which
[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md)
reports a narrowing of 25 % or more (the Biffl grade II threshold) or 50
% or more, in arteries without known injury: a proxy of the specificity.

*Not run.*

## V6: digital subtraction angiography

The vessel masks of DIAS are treated as one-slice volumes. The mean
width derived from the inscribed radius along the centerline is compared
with an independent estimate obtained by dividing the mask area by the
centerline length.

| dataset | masks | failed | branches_median | width_dt_median_px | width_area_median_px | width_ratio_median | width_ratio_iqr | width_correlation | seconds_median |
|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| DIAS (Zenodo 11637181) | 60 | 0 | 196 | 3.76 | 3.872 | 0.967 | 0.052 | 0.976 | 3.196 |

## V7: active extravasation in abdominal trauma CT

Prepared for the RSNA 2023 Abdominal Trauma Detection data (series and
patient labels of active extravasation, slice-level labels for part of
the series). It will be run once access to the data is in place.

*Not run.* *Not run.* *Not run.*
