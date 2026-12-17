# Changelog

## vascimagR 0.1.0

- Use the registered DOI for Miller et al. (2002) in the BCVI screening
  reference.

- Load the example vessel label map before editing its voxel array in
  the extravasation examples.

First release: traumatic vascular injury imaging, CT angiography first.
The domain-independent layer (image input, DICOM, QC, masks, agreement,
plots, 3D meshes and the offline viewer) is shared with the sibling
packages scimagR, tbimagR and thoraximagR.

### Vessel geometry

- The bundled aortic reference now matches its documented interior range
  (2.5% to 97.5%): mask-end sections are excluded, with all 39 retained
  means, standard deviations and sample counts unchanged. The reference
  generator uses the same range; endpoint interpolation remains
  constant.

- [`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md)
  finds the centerline and branches of a vessel mask in pure R, with the
  inscribed radius from a distance transform.

- [`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
  samples cross-sections orthogonal to the centerline: area, equivalent,
  minimum and maximum diameter and ellipticity along the arc length;
  [`plot_vessel_profile()`](https://cttir.github.io/vascimagR/reference/plot_vessel_profile.md)
  draws them.

- [`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md)
  gives the luminal narrowing with a distal (NASCET-like), a local or an
  area-based reference.

- [`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md)
  and
  [`plot_cpr()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md)
  build straightened and curved planar reformations;
  [`plot_mip()`](https://cttir.github.io/vascimagR/reference/plot_cpr.md)
  draws maximum intensity projections.

- [`contour_abnormality()`](https://cttir.github.io/vascimagR/reference/contour_abnormality.md)
  flags local diameter outliers against a robust tapering fit or the
  normal aortic reference of
  [`vsc_aorta_reference()`](https://cttir.github.io/vascimagR/reference/vsc_aorta_reference.md);
  [`flap_length()`](https://cttir.github.io/vascimagR/reference/flap_length.md)
  measures low-attenuation intimal flaps inside the lumen;
  [`detect_pseudoaneurysm()`](https://cttir.github.io/vascimagR/reference/detect_pseudoaneurysm.md)
  finds and measures outpouchings of the lumen.

### Bleeding

- [`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
  labels the contrast phase from aortic and portal venous attenuation.
- [`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
  finds candidates of active extravasation, excluding vessels, bone and
  excreted contrast;
  [`extravasation_dynamics()`](https://cttir.github.io/vascimagR/reference/extravasation_dynamics.md)
  follows them across phases (growth: active bleeding; washout:
  pseudoaneurysm or arteriovenous fistula, as defined in the 2018 AAST
  organ injury scale);
  [`bleed_containment()`](https://cttir.github.io/vascimagR/reference/bleed_containment.md)
  tells whether they stay inside an organ.
- [`haematoma_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md),
  [`haemoperitoneum_volume()`](https://cttir.github.io/vascimagR/reference/haematoma_volume.md)
  and
  [`sentinel_clot()`](https://cttir.github.io/vascimagR/reference/sentinel_clot.md).

### Grades and scores

- Blunt cerebrovascular injury:
  [`grade_biffl()`](https://cttir.github.io/vascimagR/reference/grade_biffl.md),
  [`bcvi_criteria()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)
  and
  [`bcvi_screen()`](https://cttir.github.io/vascimagR/reference/bcvi_criteria.md)
  (Denver, expanded Denver 2012 and 2016, Memphis).
- Blunt thoracic aortic injury:
  [`grade_btai()`](https://cttir.github.io/vascimagR/reference/grade_btai.md)
  (SVS, Harborview 2012 and 2016, Vancouver) and
  [`btai_crosswalk()`](https://cttir.github.io/vascimagR/reference/btai_crosswalk.md).
- Organs and pelvis:
  [`grade_aast_vascular()`](https://cttir.github.io/vascimagR/reference/grade_aast_vascular.md),
  [`wses_class()`](https://cttir.github.io/vascimagR/reference/wses_class.md),
  [`wses_instability()`](https://cttir.github.io/vascimagR/reference/wses_instability.md),
  [`shock_index()`](https://cttir.github.io/vascimagR/reference/wses_instability.md),
  [`pelvic_haematoma_risk()`](https://cttir.github.io/vascimagR/reference/pelvic_haematoma_risk.md),
  [`avce_class()`](https://cttir.github.io/vascimagR/reference/avce_class.md),
  [`bips()`](https://cttir.github.io/vascimagR/reference/bips.md).
- Extremity:
  [`mess()`](https://cttir.github.io/vascimagR/reference/mess.md) and
  [`api_index()`](https://cttir.github.io/vascimagR/reference/api_index.md).

### Input, tools and data

- [`read_nrrd()`](https://cttir.github.io/vascimagR/reference/read_nrrd.md),
  [`read_dicom_series()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md),
  [`dicom_series_table()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
  and
  [`read_dicom_seg()`](https://cttir.github.io/vascimagR/reference/read_dicom_series.md)
  read NRRD, DICOM CT series and DICOM segmentation objects in pure R.
- [`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md)
  wraps the open vessel classes of TotalSegmentator;
  [`nnunet_predict()`](https://cttir.github.io/vascimagR/reference/nnunet_predict.md)
  runs own nnU-Net models;
  [`check_nnunet()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  and
  [`check_vmtk()`](https://cttir.github.io/vascimagR/reference/check_tools.md)
  join the tool checks. Licensed TotalSegmentator tasks are not wrapped.
- [`view_ct()`](https://cttir.github.io/vascimagR/reference/view_ct.md)
  is the offline viewer of linked slices and surfaces (angio,
  soft-tissue and bone windows);
  [`plot_slice()`](https://cttir.github.io/vascimagR/reference/plot_slice.md)
  gains the same windows.
- Synthetic phantoms with ground truth
  ([`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md),
  [`vsc_example_truth()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)):
  straight and curved tubes, a carotid-like vessel with a narrowing and
  a pseudoaneurysm, an aortic isthmus with an intimal flap and a contour
  abnormality, and a multiphase spleen with growing extravasation, a
  washing-out pseudoaneurysm and haemoperitoneum; a vessel anatomy label
  map derived from TotalSegmentator (CC BY 4.0).
- [`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md)
  catalogues open and restricted vascular imaging datasets with their
  licences; only CC0 and CC BY sets are marked redistributable.
