## Submission

This is a new submission of `vascimagR` (version 0.1.0). Draft: not yet
submitted.

## Test environments

* Local: Linux (x86_64-pc-linux-gnu): `R CMD check --as-cran`.

## R CMD check results

0 errors | 0 warnings | 0 notes (locally; CRAN will add the "New
submission" NOTE).

## Notes for CRAN

* The tool checks refer to external software that is declared in
  SystemRequirements and is optional: 'TotalSegmentator', 'nnU-Net',
  'VMTK', 'dcm2niix' and Python 3 with 'pydicom'. None of these is called
  during examples, tests or vignettes on CRAN; tests that need them are
  skipped when they are missing or use a mocked runner.
* All other functions have runnable examples on small synthetic CT
  phantoms (`inst/extdata/phantom/`, built from geometric shapes, no
  third-party data), a CC BY 4.0 label map derived from TotalSegmentator
  data (credited in `inst/COPYRIGHTS`) or inline data, and write only to
  `tempdir()`.
* `download_dataset()` downloads only when called by the user; its
  download example is in `\dontrun{}`, and tests mock the download.
