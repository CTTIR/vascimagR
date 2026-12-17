# Validation scripts and retained results

These scripts read their source data locations from environment variables
and write summary numbers to `validation/results/`. Missing inputs cause a
script to report a skip; that is not a successful data validation run.
No external image datasets are included in these scripts or result tables.

## Aortic reference

`v2-aorta-reference.R` fits a diameter reference from complete aorta masks
in the TotalSegmentator v2.0.1 small subset (CC BY 4.0; attribution in
`inst/COPYRIGHTS`). The retained fit used 40 of 102 cases. The shipped curve
contains the 39 interior positions, 0.025 through 0.975; positions 0 and 1
are excluded because of mask-end sections. The means, standard deviations
and counts of all retained points are unchanged from the earlier curve.
`contour_abnormality()` extends the nearest interior values to the endpoints.

The stored `results/v2-totalseg-summary.csv` describes the original fit.
Its reported root, arch and bifurcation diameters already use retained
interior positions and remain consistent with the bundled curve.
`results/v2-totalseg-loo.csv` is the historical leave-one-out result for the
41-position curve. It is retained as historical evidence, not as validation
of the current interior curve. The generator now uses the interior positions
for that calculation as well. A new run with the original input masks is
needed to replace the historical leave-one-out receipt.

To reproduce the fit, provide `VSC_TOTALSEG_ZIP` and run
`Rscript validation/v2-aorta-reference.R` from the package root. Set
`VSC_TMP` to a suitable temporary working directory. `VSC_AVT_DIR` is optional
and enables comparison with separately obtained AVT data; those collections
have their own license conditions and are not redistributed here.

The reference cases were not screened for aortic disease. These engineering
and descriptive checks do not establish a healthy-population norm.
