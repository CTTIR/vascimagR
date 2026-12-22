# vascimagR <picture class="cttir-readme-logo"><source class="cttir-logo-dark-source" media="(prefers-color-scheme: dark)" srcset="man/figures/logo-with-name-dark.png" /><img src="man/figures/logo-with-name.png" align="right" alt="vascimagR logo" width="120" height="139" /></picture>

<!-- badges: start -->
[![R-CMD-check](https://github.com/CTTIR/vascimagR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/vascimagR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/vascimagR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/vascimagR/)
[![Licence: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

The Zenodo DOI `10.5281/zenodo.25522744` is reserved for `vascimagR` and will resolve after publication.

Building blocks for the analysis of traumatic vascular injuries on CT
angiography and multiphase CT, in research and teaching. The package turns
vessel masks into centerlines, diameter and area profiles, stenosis
percentages and curved planar reformations, measures intimal flaps,
external contour abnormalities and pseudoaneurysms, follows contrast
extravasation across arterial, portal venous and delayed phases, and
encodes the grades and screening rules that trauma studies report, each
with its source cited: the Denver (Biffl) grades of blunt cerebrovascular
injury with the Denver, expanded Denver and Memphis screening criteria, the
SVS, Harborview and Vancouver grades of blunt thoracic aortic injury, the
vascular component of the 2018 AAST organ injury scale for spleen, liver and
kidney, the WSES classes, the Mangled Extremity Severity Score, the arterial
pressure index, BIPS, pelvic haematoma volume and the dynamics classes of
active extravasation. Synthetic CT phantoms with known vessels and injuries
and a label map of real vessel anatomy let every example run without
external tools or patient data.

<p align="center">
<img src="man/figures/readme-profile.png" alt="Diameter profile of a carotid-like artery with a narrowing and a pseudoaneurysm" width="100%" />
</p>
<p align="center">
<img src="man/figures/readme-cpr.png" alt="Straightened curved planar reformation of an aorta with an intimal flap, and a 3D view of vessels" width="49%" />
<img src="man/figures/readme-spleen.png" alt="Active extravasation growing across arterial, portal venous and delayed phases" width="49%" />
</p>

Everything runs in R, including NIfTI, NRRD and DICOM (with segmentation
objects) input. External tools (TotalSegmentator, nnU-Net, VMTK) are
optional connections, never requirements.

## Installation

```r
# install.packages("pak")
pak::pak("cttir/vascimagR")
```

## Quick start

```r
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

The [vessel geometry vignette](https://cttir.github.io/vascimagR/articles/vessel-geometry.html)
explains centerlines, cross-sections, stenosis and reformations; the
[bleeding vignette](https://cttir.github.io/vascimagR/articles/bleeding.html)
follows extravasation through three contrast phases; the
[scores vignette](https://cttir.github.io/vascimagR/articles/vascular-scores.html)
documents every grade and its source.

## Modules

| Module | Key functions | Description |
|--------|---------------|-------------|
| **Images** | `read_image()`, `read_nrrd()`, `read_dicom_series()`, `read_dicom_seg()`, `write_image()`, `reorient_ras()` | NIfTI, NRRD and DICOM input in R with world coordinates |
| **Vessel geometry** | `vessel_centerline()`, `vessel_profile()`, `stenosis_percent()`, `vessel_cpr()`, `plot_vessel_profile()`, `plot_cpr()` | Centerlines and branches, cross-sectional area and diameters along the arc length, stenosis, straightened and curved reformations |
| **Vessel lesions** | `contour_abnormality()`, `vsc_aorta_reference()`, `flap_length()`, `detect_pseudoaneurysm()` | External contour abnormality against a tapering fit or a normal aortic reference, intimal flap length, pseudoaneurysm volume |
| **Bleeding** | `ct_phase()`, `detect_extravasation()`, `extravasation_dynamics()`, `bleed_containment()`, `haematoma_volume()`, `haemoperitoneum_volume()`, `sentinel_clot()` | Contrast phase, extravasation candidates, growth versus washout, containment within an organ, blood volumes |
| **Cerebrovascular** | `grade_biffl()`, `bcvi_criteria()`, `bcvi_screen()` | Denver (Biffl) grades and screening criteria |
| **Aorta** | `grade_btai()`, `btai_crosswalk()` | SVS, Harborview 2012 and 2016, Vancouver grades from one feature set |
| **Organs and pelvis** | `grade_aast_vascular()`, `wses_class()`, `wses_instability()`, `shock_index()`, `pelvic_haematoma_risk()`, `avce_class()`, `bips()` | AAST 2018 vascular component, WSES classes, physiology, pelvic haematoma volume, extravasation dynamics, mesenteric injury |
| **Extremity** | `mess()`, `api_index()` | Mangled Extremity Severity Score, arterial pressure index |
| **Injury volumes** | `vsc_labels()`, `lesion_volumes()`, `clean_lesion_mask()`, `segmentation_agreement()` | Volumes and components of labelled injuries; agreement between masks |
| **DICOM** | `read_dicom_header()`, `dicom_series_table()`, `extract_dicom_metadata()`, `anonymize_dicom()`, `convert_batch()` | Header reading, series listing, metadata and anonymisation in R; conversion |
| **Plots** | `plot_slice()`, `plot_mip()`, `plot_lesion_volumes()`, `theme_vsc()` | Slices with masks in angio, soft-tissue and bone windows, maximum intensity projections |
| **3D and interactive** | `injury_mesh()`, `plot_injury_3d()`, `view_3d()`, `view_ct()` | Exact or smooth surfaces in world coordinates, static 3D images, rotatable scenes, an offline viewer of linked slices |
| **Teaching and data** | `vsc_example()`, `vsc_example_truth()`, `vsc_datasets()`, `download_dataset()` | Phantoms with ground truth, real vessel anatomy, catalogue of open vascular imaging datasets |
| **Tools** | `totalseg_vessels()`, `nnunet_predict()`, `vsc_tools()`, `vsc_python()` | Optional TotalSegmentator vessel masks and own nnU-Net models, with run receipts; VMTK, dcm2niix, pydicom checks |

## Data

The phantoms are drawn from geometric shapes, with known radius, narrowing,
pseudoaneurysm volume, flap length, extravasation volumes per phase and
haemoperitoneum volume (`vsc_example_truth()`). The anatomy example holds
only segmentation masks (no CT intensities) of one case of the
TotalSegmentator dataset (Wasserthal et al. 2023,
[doi:10.5281/zenodo.10047263](https://doi.org/10.5281/zenodo.10047263)),
licensed CC BY 4.0 and credited in `inst/COPYRIGHTS`.

`vsc_datasets()` lists open and restricted vascular imaging datasets with
their licences. Only CC0 and CC BY data are marked as redistributable or
bundled; datasets with non-commercial or restricted licences (for example
RSNA abdominal trauma, the aortic vessel tree set, TopCoW) are for
validation and teaching only, and validation reports give numbers only,
never images or case-level data. No public dataset holds voxel masks of
traumatic extravasation, pseudoaneurysm or haemoperitoneum, and no public
imaging set of blunt aortic or cerebrovascular injury exists: vessel
geometry is validated on normal anatomy and dissection sets, and injury
measures on the phantoms.

## Citation

```r
citation("vascimagR")
```

## Licence

MIT

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined, non-authorial tasks:
copyediting, prose refinement, Markdown/LaTeX formatting, boilerplate scaffolding
(such as CI configurations and build scripts), and code refactoring. Tools included
[Chat AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)** served through
a local **vLLM architecture** on an Ubuntu Linux workstation with Intel
processors and NVIDIA GPUs. Self-hosted use also includes models that were
further trained (fine-tuned) or weight-edited in-house for specific tasks.
All self-hosted models ran locally, with no data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations and
conclusions remain the authors' own. Where applicable, LLM-generated material
must be reviewed and revised before inclusion, and references must be verified
against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R artwork and regeneration instructions are in [tools/branding](https://github.com/CTTIR/vascimagR/blob/main/tools/branding/README.md).
