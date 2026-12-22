# vascimagR ![vascimagR logo](reference/figures/logo-with-name.png)

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and
will resolve after publication.

Building blocks for the analysis of traumatic vascular injuries on CT
angiography and multiphase CT, in research and teaching. The package
turns vessel masks into centerlines, diameter and area profiles,
stenosis percentages and curved planar reformations, measures intimal
flaps, external contour abnormalities and pseudoaneurysms, follows
contrast extravasation across arterial, portal venous and delayed
phases, and encodes the grades and screening rules that trauma studies
report, each with its source cited: the Denver (Biffl) grades of blunt
cerebrovascular injury with the Denver, expanded Denver and Memphis
screening criteria, the SVS, Harborview and Vancouver grades of blunt
thoracic aortic injury, the vascular component of the 2018 AAST organ
injury scale for spleen, liver and kidney, the WSES classes, the Mangled
Extremity Severity Score, the arterial pressure index, BIPS, pelvic
haematoma volume and the dynamics classes of active extravasation.
Synthetic CT phantoms with known vessels and injuries and a label map of
real vessel anatomy let every example run without external tools or
patient data.

![Diameter profile of a carotid-like artery with a narrowing and a
pseudoaneurysm](reference/figures/readme-profile.png)

![Straightened curved planar reformation of an aorta with an intimal
flap, and a 3D view of
vessels](reference/figures/readme-cpr.png)![Active extravasation growing
across arterial, portal venous and delayed
phases](reference/figures/readme-spleen.png)

Everything runs in R, including NIfTI, NRRD and DICOM (with segmentation
objects) input. External tools (TotalSegmentator, nnU-Net, VMTK) are
optional connections, never requirements.

## Installation

``` r

# install.packages("pak")
pak::pak("cttir/vascimagR")
```

## Quick start

``` r

library(vascimagR)

# A carotid-like artery with a narrowing and a pseudoaneurysm
lumen <- vsc_example("carotid", "vessels")
cl <- vessel_centerline(lumen, label = 2)
prof <- vessel_profile(lumen, cl, image = vsc_example("carotid"), label = 2)
stenosis_percent(prof)                      # NASCET-like, about 40 %
detect_pseudoaneurysm(lumen, cl, prof, label = 2)
plot_vessel_profile(contour_abnormality(prof))

# Aortic isthmus: intimal flap, curved planar reformation, grades
aorta_ct <- vsc_example("aorta")
aorta <- vsc_example("aorta", "vessels")
acl <- vessel_centerline(aorta, label = 1)
flap <- flap_length(aorta_ct, aorta, acl, label = 1)
plot_cpr(vessel_cpr(aorta_ct, acl), marks = c(flap$arc_start_mm, flap$arc_end_mm))
btai_crosswalk(flap_length_mm = flap$length_mm, external_contour_abnormality = TRUE)

# Multiphase spleen: contrast phase, growth or washout of extravasated contrast
ves <- read_image(vsc_example("spleen", "vessels"))
cts <- lapply(c(arterial = "arterial", portal = "portal", delayed = "delayed"),
              function(p) read_image(vsc_example("spleen", phase = p)))
ct_phase(sapply(cts, roi_hu, mask = ves, label = 1),   # aorta
         sapply(cts, roi_hu, mask = ves, label = 3))   # portal vein
vessels <- ves
vessels$data[!vessels$data %in% c(1, 3)] <- 0L
organs <- ves
organs$data[!organs$data %in% 4:6] <- 0L
extravasation_dynamics(cts, exclude = vessels, organs = organs)
vsc_example_truth("bleeding")

# Scores from clinical findings
grade_biffl(dissection = TRUE, narrowing_pct = 40)
bcvi_screen(data.frame(lefort_2_3 = TRUE), criteria = "memphis")
grade_aast_vascular("spleen", active_bleeding = TRUE, bleeding_beyond = TRUE)
wses_class("spleen", aast_grade = 5, unstable = FALSE)
mess(skeletal = 3, ischaemia = 2, ischaemia_hours = 7, shock = 1, age = 45)
```

The [vessel geometry
vignette](https://cttir.github.io/vascimagR/articles/vessel-geometry.html)
explains centerlines, cross-sections, stenosis and reformations; the
[bleeding
vignette](https://cttir.github.io/vascimagR/articles/bleeding.html)
follows extravasation through three contrast phases; the [scores
vignette](https://cttir.github.io/vascimagR/articles/vascular-scores.html)
documents every grade and its source.

## Modules

| Module | Key functions | Description |
|----|----|----|
| **Images** | [`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md), [`read_nrrd()`](https://cttir.github.io/vascimagR/reference/read_nrrd.md), [`read_dicom_series()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md), [`read_dicom_seg()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md), [`write_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md), [`reorient_ras()`](https://cttir.github.io/vascimagR/reference/reorient_ras.md) | NIfTI, NRRD and DICOM input in R with world coordinates |
| **Vessel geometry** | [`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md), [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md), [`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md), [`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md), [`plot_vessel_profile()`](https://cttir.github.io/vascimagR/reference/plot_vessel_profile.md), [`plot_cpr()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md) | Centerlines and branches, cross-sectional area and diameters along the arc length, stenosis, straightened and curved reformations |
| **Vessel lesions** | [`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md), [`vsc_aorta_reference()`](https://cttir.github.io/vascimagR/reference/vsc_aorta_reference.md), [`flap_length()`](https://cttir.github.io/vascimagR/reference/flap_length.md), [`detect_pseudoaneurysm()`](https://cttir.github.io/vascimagR/reference/detect_pseudoaneurysm.md) | External contour abnormality against a tapering fit or a normal aortic reference, intimal flap length, pseudoaneurysm volume |
| **Bleeding** | [`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md), [`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md), [`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md), [`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md), [`haematoma_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md), [`haemoperitoneum_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md), [`sentinel_clot()`](https://cttir.github.io/vascimagR/reference/sentinel_clot.md) | Contrast phase, extravasation candidates, growth versus washout, containment within an organ, blood volumes |
| **Cerebrovascular** | [`grade_biffl()`](https://cttir.github.io/vascimagR/reference/grade_biffl.md), [`bcvi_criteria()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md), [`bcvi_screen()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md) | Denver (Biffl) grades and screening criteria |
| **Aorta** | [`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md), [`btai_crosswalk()`](https://cttir.github.io/vascimagR/reference/btai_crosswalk.md) | SVS, Harborview 2012 and 2016, Vancouver grades from one feature set |
| **Organs and pelvis** | [`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md), [`wses_class()`](https://cttir.github.io/vascimagR/reference/wses_class.md), [`wses_instability()`](https://cttir.github.io/vascimagR/reference/wses_instability.md), [`shock_index()`](https://cttir.github.io/vascimagR/reference/wses_instability.md), [`pelvic_haematoma_risk()`](https://cttir.github.io/vascimagR/reference/pelvic_haematoma_risk.md), [`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md), [`bips()`](https://cttir.github.io/vascimagR/reference/bips.md) | AAST 2018 vascular component, WSES classes, physiology, pelvic haematoma volume, extravasation dynamics, mesenteric injury |
| **Extremity** | [`mess()`](https://cttir.github.io/vascimagR/reference/mess.md), [`api_index()`](https://cttir.github.io/vascimagR/reference/api_index.md) | Mangled Extremity Severity Score, arterial pressure index |
| **Injury volumes** | [`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md), [`lesion_volumes()`](https://cttir.github.io/vascimagR/reference/lesion_volumes.md), [`clean_lesion_mask()`](https://cttir.github.io/vascimagR/reference/clean_lesion_mask.md), [`segmentation_agreement()`](https://cttir.github.io/vascimagR/reference/segmentation_agreement.md) | Volumes and components of labelled injuries; agreement between masks |
| **DICOM** | [`read_dicom_header()`](https://cttir.github.io/vascimagR/reference/read_dicom_header.md), [`dicom_series_table()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md), [`extract_dicom_metadata()`](https://cttir.github.io/vascimagR/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/vascimagR/reference/anonymize_dicom.md), [`convert_batch()`](https://cttir.github.io/vascimagR/reference/convert_batch.md) | Header reading, series listing, metadata and anonymisation in R; conversion |
| **Plots** | [`plot_slice()`](https://cttir.github.io/vascimagR/reference/plot_slice.md), [`plot_mip()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md), [`plot_lesion_volumes()`](https://cttir.github.io/vascimagR/reference/plot_lesion_volumes.md), [`theme_vsc()`](https://cttir.github.io/vascimagR/reference/theme_vsc.md) | Slices with masks in angio, soft-tissue and bone windows, maximum intensity projections |
| **3D and interactive** | [`injury_mesh()`](https://cttir.github.io/vascimagR/reference/injury_mesh.md), [`plot_injury_3d()`](https://cttir.github.io/vascimagR/reference/plot_injury_3d.md), [`view_3d()`](https://cttir.github.io/vascimagR/reference/view_3d.md), [`view_ct()`](https://cttir.github.io/vascimagR/reference/view_ct.md) | Exact or smooth surfaces in world coordinates, static 3D images, rotatable scenes, an offline viewer of linked slices |
| **Teaching and data** | [`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md), [`vsc_example_truth()`](https://cttir.github.io/vascimagR/reference/vsc_example.md), [`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md), [`download_dataset()`](https://cttir.github.io/vascimagR/reference/download_dataset.md) | Phantoms with ground truth, real vessel anatomy, catalogue of open vascular imaging datasets |
| **Tools** | [`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md), [`nnunet_predict()`](https://cttir.github.io/vascimagR/reference/nnunet_predict.md), [`vsc_tools()`](https://cttir.github.io/vascimagR/reference/check_tools.md), [`vsc_python()`](https://cttir.github.io/vascimagR/reference/vsc_python.md) | Optional TotalSegmentator vessel masks and own nnU-Net models, with run receipts; VMTK, dcm2niix, pydicom checks |

## Data

The phantoms are drawn from geometric shapes, with known radius,
narrowing, pseudoaneurysm volume, flap length, extravasation volumes per
phase and haemoperitoneum volume
([`vsc_example_truth()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)).
The anatomy example holds only segmentation masks (no CT intensities) of
one case of the TotalSegmentator dataset (Wasserthal et al. 2023,
[doi:10.5281/zenodo.10047263](https://doi.org/10.5281/zenodo.10047263)),
licensed CC BY 4.0 and credited in `inst/COPYRIGHTS`.

[`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md)
lists open and restricted vascular imaging datasets with their licences.
Only CC0 and CC BY data are marked as redistributable or bundled;
datasets with non-commercial or restricted licences (for example RSNA
abdominal trauma, the aortic vessel tree set, TopCoW) are for validation
and teaching only, and validation reports give numbers only, never
images or case-level data. No public dataset holds voxel masks of
traumatic extravasation, pseudoaneurysm or haemoperitoneum, and no
public imaging set of blunt aortic or cerebrovascular injury exists:
vessel geometry is validated on normal anatomy and dissection sets, and
injury measures on the phantoms.

## Citation

``` r

citation("vascimagR")
```

## Licence

MIT

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined,
non-authorial tasks: copyediting, prose refinement, Markdown/LaTeX
formatting, boilerplate scaffolding (such as CI configurations and build
scripts), and code refactoring. Tools included [Chat
AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)**
served through a local **vLLM architecture** on an Ubuntu Linux
workstation with Intel processors and NVIDIA GPUs. Self-hosted use also
includes models that were further trained (fine-tuned) or weight-edited
in-house for specific tasks. All self-hosted models ran locally, with no
data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations
and conclusions remain the authors’ own. Where applicable, LLM-generated
material must be reviewed and revised before inclusion, and references
must be verified against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R artwork and regeneration instructions are in
[tools/branding](https://github.com/CTTIR/vascimagR/blob/main/tools/branding/README.md).
