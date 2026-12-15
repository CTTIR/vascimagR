# Optional Python Packages

vascimagR runs completely in R. Some steps can optionally use Python
software instead, which is never required and is only called as a
separate process (no embedded Python). This table lists the Python
packages vascimagR connects to, and further packages that are relevant
for vascular image analysis in Python, with what they are for.

## Usage

``` r
vsc_python(check = FALSE, python = Sys.getenv("PYTHON_BIN", "python3"))
```

## Arguments

- check:

  Logical. Test which packages can be imported (starts Python once per
  package). Default `FALSE`.

- python:

  Character. Python executable.

## Value

Tibble with `package` (pip name), `module` (import name), `purpose`,
`vascimagR` (the vascimagR functions that use it, or
`"reference only"`), `r_alternative` (what does the job in R), `url`
and, with `check = TRUE`, `installed`.

## Details

Python is found through the `PYTHON_BIN` environment variable (default
`python3`), e.g. a virtual environment:
`Sys.setenv(PYTHON_BIN = "~/venvs/vessels/bin/python")`. Command-line
tools installed with pip (`TotalSegmentator`, `nnUNetv2_predict`) are
found on the `PATH`.

## See also

[`vsc_tools()`](https://cttir.github.io/vascimagR/reference/check_tools.md)

## Examples

``` r
vsc_python()[, c("package", "vascimagR", "r_alternative")]
#> # A tibble: 9 × 3
#>   package          vascimagR                                       r_alternative
#>   <chr>            <chr>                                           <chr>        
#> 1 TotalSegmentator "totalseg_vessels(), check_totalseg(); masks r… manual or ow…
#> 2 nnunetv2         "nnunet_predict(), check_nnunet()"              none (train …
#> 3 vmtk             "check_vmtk() (reference only)"                 vessel_cente…
#> 4 pydicom          "extract_dicom_metadata(engine = \"pydicom\"),… read_dicom_h…
#> 5 highdicom        "reference only"                                read_dicom_s…
#> 6 pynrrd           "reference only"                                read_nrrd()  
#> 7 nibabel          "reference only"                                read_image()…
#> 8 SimpleITK        "reference only"                                reorient_ras…
#> 9 monai            "reference only"                                none         
```
