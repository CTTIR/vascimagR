# vascimagR: Traumatic Vascular Injury Imaging: CT Angiography and Scores

Building blocks for the analysis of traumatic vascular injuries on
computed tomography (CT) angiography and multiphase CT, in research and
teaching. Grades and screening rules are encoded from their sources: the
Denver (Biffl) grading scale for blunt cerebrovascular injury (Biffl et
al. (1999)
[doi:10.1097/00005373-199911000-00004](https://doi.org/10.1097/00005373-199911000-00004)
) with the Denver, expanded Denver (Burlew et al. (2012)
[doi:10.1097/TA.0b013e31823de8a0](https://doi.org/10.1097/TA.0b013e31823de8a0)
) and Memphis screening criteria, the blunt thoracic aortic injury
grades of the Society for Vascular Surgery (Azizzadeh et al. (2009)
[doi:10.1016/j.jvs.2009.02.234](https://doi.org/10.1016/j.jvs.2009.02.234)
), Harborview (Starnes et al. (2012)
[doi:10.1016/j.jvs.2011.07.073](https://doi.org/10.1016/j.jvs.2011.07.073)
) and Vancouver (Lamarche et al. (2012)
[doi:10.1016/j.jtcvs.2011.10.011](https://doi.org/10.1016/j.jtcvs.2011.10.011)
), the vascular component of the 2018 organ injury scale for spleen,
liver and kidney (Kozar et al. (2018)
[doi:10.1097/TA.0000000000002058](https://doi.org/10.1097/TA.0000000000002058)
) with the World Society of Emergency Surgery classes (Coccolini et al.
(2017)
[doi:10.1186/s13017-017-0151-4](https://doi.org/10.1186/s13017-017-0151-4)
), the Mangled Extremity Severity Score (Johansen et al. (1990)
[doi:10.1097/00005373-199005000-00007](https://doi.org/10.1097/00005373-199005000-00007)
), the arterial pressure index (Lynch and Johansen (1991)
[doi:10.1097/00000658-199112000-00016](https://doi.org/10.1097/00000658-199112000-00016)
), pelvic haematoma volume (Blackmore et al. (2003)
[doi:10.1001/archsurg.138.5.504](https://doi.org/10.1001/archsurg.138.5.504)
) and the dynamics classes of active contrast extravasation (Chomchalerm
et al. (2025)
[doi:10.1007/s00330-025-11693-z](https://doi.org/10.1007/s00330-025-11693-z)
). In pure R, vessel masks are turned into centerlines, cross-sectional
diameter and area profiles, stenosis percentages, straightened and
curved planar reformations, contour abnormalities, intimal flap lengths
and pseudoaneurysm volumes; multiphase CT gives the contrast phase,
extravasation candidates and their growth or washout, containment within
an organ, haematoma and haemoperitoneum volumes and the sentinel clot.
Reads NIfTI, NRRD and DICOM (including segmentation objects) in R, draws
slices, maximum intensity projections, vessel profiles and 3D surfaces
with an offline viewer, records quality control, wraps TotalSegmentator
(Wasserthal et al. (2023)
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024) ) and
nnU-Net as optional external tools, and catalogues open vascular imaging
datasets. Synthetic CT phantoms with known vessels and injuries let
every example run without patient data.

## See also

Useful links:

- <https://github.com/CTTIR/vascimagR>

- <https://cttir.github.io/vascimagR/>

- Report bugs at <https://github.com/CTTIR/vascimagR/issues>

## Author

**Maintainer**: R. Heller <raban.heller@uni-ulm.de>
([ORCID](https://orcid.org/0000-0001-8006-9742)) (affiliation: Ulm
University) \[copyright holder\]

Authors:

- R. Heller <raban.heller@uni-ulm.de>
  ([ORCID](https://orcid.org/0000-0001-8006-9742)) (affiliation: Ulm
  University) \[copyright holder\]
