# vascimagR 0.1.0

* Use the registered DOI for Miller et al. (2002) in the BCVI screening
  reference.

* Load the example vessel label map before editing its voxel array in the
  extravasation examples.

First release: traumatic vascular injury imaging, CT angiography first.
The domain-independent layer (image input, DICOM, QC, masks, agreement,
plots, 3D meshes and the offline viewer) is shared with the sibling
packages scimagR, tbimagR and thoraximagR.

## Vessel geometry

* The bundled aortic reference now matches its documented interior range
  (2.5% to 97.5%): mask-end sections are excluded, with all 39 retained
  means, standard deviations and sample counts unchanged. The reference
  generator uses the same range; endpoint interpolation remains constant.

* `vessel_centerline()` finds the centerline and branches of a vessel mask
  in pure R, with the inscribed radius from a distance transform.
* `vessel_profile()` samples cross-sections orthogonal to the centerline:
  area, equivalent, minimum and maximum diameter and ellipticity along the
  arc length; `plot_vessel_profile()` draws them.
* `stenosis_percent()` gives the luminal narrowing with a distal
  (NASCET-like), a local or an area-based reference.
* `vessel_cpr()` and `plot_cpr()` build straightened and curved planar
  reformations; `plot_mip()` draws maximum intensity projections.
* `contour_abnormality()` flags local diameter outliers against a robust
  tapering fit or the normal aortic reference of `vsc_aorta_reference()`;
  `flap_length()` measures low-attenuation intimal flaps inside the lumen;
  `detect_pseudoaneurysm()` finds and measures outpouchings of the lumen.

## Bleeding

* `ct_phase()` labels the contrast phase from aortic and portal venous
  attenuation.
* `detect_extravasation()` finds candidates of active extravasation,
  excluding vessels, bone and excreted contrast;
  `extravasation_dynamics()` follows them across phases (growth: active
  bleeding; washout: pseudoaneurysm or arteriovenous fistula, as defined in
  the 2018 AAST organ injury scale); `bleed_containment()` tells whether
  they stay inside an organ.
* `haematoma_volume()`, `haemoperitoneum_volume()` and `sentinel_clot()`.

## Grades and scores

* Blunt cerebrovascular injury: `grade_biffl()`, `bcvi_criteria()` and
  `bcvi_screen()` (Denver, expanded Denver 2012 and 2016, Memphis).
* Blunt thoracic aortic injury: `grade_btai()` (SVS, Harborview 2012 and
  2016, Vancouver) and `btai_crosswalk()`.
* Organs and pelvis: `grade_aast_vascular()`, `wses_class()`,
  `wses_instability()`, `shock_index()`, `pelvic_haematoma_risk()`,
  `avce_class()`, `bips()`.
* Extremity: `mess()` and `api_index()`.

## Input, tools and data

* `read_nrrd()`, `read_dicom_series()`, `dicom_series_table()` and
  `read_dicom_seg()` read NRRD, DICOM CT series and DICOM segmentation
  objects in pure R.
* `totalseg_vessels()` wraps the open vessel classes of TotalSegmentator;
  `nnunet_predict()` runs own nnU-Net models; `check_nnunet()` and
  `check_vmtk()` join the tool checks. Licensed TotalSegmentator tasks are
  not wrapped.
* `view_ct()` is the offline viewer of linked slices and surfaces (angio,
  soft-tissue and bone windows); `plot_slice()` gains the same windows.
* Synthetic phantoms with ground truth (`vsc_example()`,
  `vsc_example_truth()`): straight and curved tubes, a carotid-like vessel
  with a narrowing and a pseudoaneurysm, an aortic isthmus with an intimal
  flap and a contour abnormality, and a multiphase spleen with growing
  extravasation, a washing-out pseudoaneurysm and haemoperitoneum; a vessel
  anatomy label map derived from TotalSegmentator (CC BY 4.0).
* `vsc_datasets()` catalogues open and restricted vascular imaging datasets
  with their licences; only CC0 and CC BY sets are marked redistributable.
