## Submission

This is a new submission of `vascimagR` (version 0.1.0). Draft: not yet
submitted.

## Test environment and results

Ubuntu 26.04.1, R 4.6.2 (2026-10-29), 17 December 2026.
The built source archive was checked with `R CMD check --as-cran`,
including examples, tests, rebuilt vignettes, and PDF and HTML manuals.

0 errors | 0 warnings | 1 note

The note identifies this as a new submission. The test suite recorded
1,044 passing assertions and 9 expected skips, with no failures or warnings.
Both example modes passed without timing notes.

The BCVI screening reference uses the registered DOI for Miller et al.
(2002); the incoming check now reports no invalid DOI.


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

## Downstream dependencies

No CRAN reverse dependencies were found in the repository index refreshed
on 17 December 2026.
