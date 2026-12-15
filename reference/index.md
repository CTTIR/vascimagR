# Package index

## Images

- [`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)
  [`as_vsc_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)
  [`write_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)
  : Read, Create and Write Images
- [`reorient_ras()`](https://cttir.github.io/vascimagR/reference/reorient_ras.md)
  : Reorient an Image to RAS Storage
- [`voxel_to_world()`](https://cttir.github.io/vascimagR/reference/voxel_to_world.md)
  [`world_to_voxel()`](https://cttir.github.io/vascimagR/reference/voxel_to_world.md)
  : Convert Between Voxel and World Coordinates
- [`read_nrrd()`](https://cttir.github.io/vascimagR/reference/read_nrrd.md)
  : Read an NRRD Image
- [`dicom_series_table()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
  [`read_dicom_series()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
  [`read_dicom_seg()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
  : Read a DICOM CT Series or a DICOM Segmentation in R

## Vessel geometry

- [`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
  : Vessel Centerline from a Lumen Mask
- [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
  : Diameter and Area Profile Along a Vessel
- [`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md)
  : Percent Luminal Narrowing
- [`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md)
  : Curved Planar Reformation Along a Vessel
- [`plot_vessel_profile()`](https://cttir.github.io/vascimagR/reference/plot_vessel_profile.md)
  : Plot a Vessel Diameter Profile
- [`plot_cpr()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md)
  [`plot_mip()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md)
  : Plot a Curved Planar Reformation or a Maximum Intensity Projection

## Vessel lesions

- [`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md)
  : External Contour Abnormality Along a Vessel
- [`vsc_aorta_reference()`](https://cttir.github.io/vascimagR/reference/vsc_aorta_reference.md)
  : Normal Aortic Diameter Along the Aorta
- [`flap_length()`](https://cttir.github.io/vascimagR/reference/flap_length.md)
  : Intimal Flap or Intraluminal Filling Defect
- [`detect_pseudoaneurysm()`](https://cttir.github.io/vascimagR/reference/detect_pseudoaneurysm.md)
  : Detect Pseudoaneurysms and Other Outpouchings of a Vessel

## Bleeding

- [`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
  [`ct_phase_thresholds()`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
  : Contrast Phase of a CT Series
- [`roi_hu()`](https://cttir.github.io/vascimagR/reference/roi_hu.md) :
  Attenuation of a Region of Interest
- [`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
  : Detect Candidate Active Extravasation of Contrast
- [`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)
  : Multiphase Dynamics of Contrast Extravasation
- [`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md)
  : Is a Bleed Contained Within an Organ?
- [`haematoma_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md)
  [`haemoperitoneum_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md)
  : Haematoma and Haemoperitoneum Volume
- [`sentinel_clot()`](https://cttir.github.io/vascimagR/reference/sentinel_clot.md)
  : Locate the Sentinel Clot

## Cerebrovascular and aortic injury

- [`grade_biffl()`](https://cttir.github.io/vascimagR/reference/grade_biffl.md)
  : Denver (Biffl) Grade of Blunt Cerebrovascular Injury
- [`bcvi_criteria()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)
  [`bcvi_screen()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)
  : Screening Criteria for Blunt Cerebrovascular Injury
- [`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md)
  : Grade a Blunt Thoracic Aortic Injury
- [`btai_crosswalk()`](https://cttir.github.io/vascimagR/reference/btai_crosswalk.md)
  : Cross-Walk Between Aortic Injury Grading Schemes

## Organs, pelvis and extremity

- [`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md)
  : Vascular Component of the AAST 2018 Organ Injury Scale
- [`wses_class()`](https://cttir.github.io/vascimagR/reference/wses_class.md)
  : WSES Classification of Spleen, Liver, Kidney and Pelvic Trauma
- [`wses_instability()`](https://cttir.github.io/vascimagR/reference/wses_instability.md)
  [`shock_index()`](https://cttir.github.io/vascimagR/reference/wses_instability.md)
  : Haemodynamic Instability and Shock Index
- [`pelvic_haematoma_risk()`](https://cttir.github.io/vascimagR/reference/pelvic_haematoma_risk.md)
  : Pelvic Haematoma Volume Above the Blackmore Threshold
- [`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md)
  : Dynamics Class of Active Vascular Contrast Extravasation
- [`bips()`](https://cttir.github.io/vascimagR/reference/bips.md) :
  Bowel Injury Prediction Score
- [`mess()`](https://cttir.github.io/vascimagR/reference/mess.md) :
  Mangled Extremity Severity Score
- [`api_index()`](https://cttir.github.io/vascimagR/reference/api_index.md)
  : Arterial Pressure Index

## Injury volumes

- [`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md)
  : Label Schemes
- [`lesion_volumes()`](https://cttir.github.io/vascimagR/reference/lesion_volumes.md)
  : Lesion Volumes from a Label Map
- [`label_components()`](https://cttir.github.io/vascimagR/reference/label_components.md)
  : Label Connected Components
- [`clean_lesion_mask()`](https://cttir.github.io/vascimagR/reference/clean_lesion_mask.md)
  : Clean a Lesion Mask
- [`segmentation_agreement()`](https://cttir.github.io/vascimagR/reference/segmentation_agreement.md)
  : Agreement Between Two Segmentations

## DICOM

- [`read_dicom_header()`](https://cttir.github.io/vascimagR/reference/read_dicom_header.md)
  [`dicom_value()`](https://cttir.github.io/vascimagR/reference/read_dicom_header.md)
  : Read a DICOM Header in R
- [`extract_dicom_metadata()`](https://cttir.github.io/vascimagR/reference/extract_dicom_metadata.md)
  : Extract DICOM Header Metadata
- [`anonymize_dicom()`](https://cttir.github.io/vascimagR/reference/anonymize_dicom.md)
  : Anonymise DICOM Files
- [`convert_batch()`](https://cttir.github.io/vascimagR/reference/convert_batch.md)
  : Batch Convert DICOM to NIfTI
- [`convert_dcm2niix()`](https://cttir.github.io/vascimagR/reference/convert_dcm2niix.md)
  : Convert DICOM to NIfTI

## Quality control

- [`create_qc_log()`](https://cttir.github.io/vascimagR/reference/create_qc_log.md)
  : Create a QC Segmentation Log
- [`update_qc_log()`](https://cttir.github.io/vascimagR/reference/update_qc_log.md)
  : Update a QC Log
- [`validate_qc_log()`](https://cttir.github.io/vascimagR/reference/validate_qc_log.md)
  : Validate a QC Log
- [`integrity_summary()`](https://cttir.github.io/vascimagR/reference/integrity_summary.md)
  : Print Data Integrity Summary

## Plots

- [`plot_slice()`](https://cttir.github.io/vascimagR/reference/plot_slice.md)
  : Plot an Image Slice with an Optional Lesion Mask
- [`plot_cpr()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md)
  [`plot_mip()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md)
  : Plot a Curved Planar Reformation or a Maximum Intensity Projection
- [`plot_lesion_volumes()`](https://cttir.github.io/vascimagR/reference/plot_lesion_volumes.md)
  : Plot Lesion Volumes
- [`pal_lesion()`](https://cttir.github.io/vascimagR/reference/pal_lesion.md)
  [`scale_colour_lesion()`](https://cttir.github.io/vascimagR/reference/pal_lesion.md)
  [`scale_fill_lesion()`](https://cttir.github.io/vascimagR/reference/pal_lesion.md)
  : Lesion Colour Palette and Scales
- [`theme_vsc()`](https://cttir.github.io/vascimagR/reference/theme_vsc.md)
  : Publication Theme

## 3D and interactive

- [`injury_mesh()`](https://cttir.github.io/vascimagR/reference/injury_mesh.md)
  : Surface Meshes of Injuries and Vessels
- [`plot_injury_3d()`](https://cttir.github.io/vascimagR/reference/plot_injury_3d.md)
  : Draw a Shaded Static View of Surface Meshes
- [`view_3d()`](https://cttir.github.io/vascimagR/reference/view_3d.md)
  : Rotate Surface Meshes Interactively
- [`view_ct()`](https://cttir.github.io/vascimagR/reference/view_ct.md)
  : Explore Linked Slices and 3D Surfaces Offline

## Teaching and data

- [`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)
  [`vsc_example_truth()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)
  : Example Vascular CT Phantoms and Vessel Anatomy
- [`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md)
  : Vascular Imaging Datasets for Research and Teaching
- [`download_dataset()`](https://cttir.github.io/vascimagR/reference/download_dataset.md)
  : Download an Open Dataset
- [`vsc_cache_dir()`](https://cttir.github.io/vascimagR/reference/vsc_cache_dir.md)
  : Cache Folder of vascimagR

## Tools

- [`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md)
  : Segment Vessels with TotalSegmentator
- [`nnunet_predict()`](https://cttir.github.io/vascimagR/reference/nnunet_predict.md)
  : Predict with an Own nnU-Net Model
- [`check_totalseg()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  [`check_nnunet()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  [`check_vmtk()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  [`check_dcm2niix()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  [`check_pydicom()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  [`vsc_tools()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  : Check Whether the External Tools Are Installed
- [`vsc_python()`](https://cttir.github.io/vascimagR/reference/vsc_python.md)
  : Optional Python Packages

## Package

- [`vascimagR`](https://cttir.github.io/vascimagR/reference/vascimagR-package.md)
  [`vascimagR-package`](https://cttir.github.io/vascimagR/reference/vascimagR-package.md)
  : vascimagR: Traumatic Vascular Injury Imaging: CT Angiography and
  Scores
