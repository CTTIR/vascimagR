# Check Whether the External Tools Are Installed

Each `check_*()` function looks for one tool and reports whether it is
available, its version and its path. `vsc_tools()` checks all of them at
once. None of the tools is needed for the scores, vessel geometry,
bleeding measures, QC and plotting functions, which all run in R.

## Usage

``` r
check_totalseg(verbose = TRUE)

check_nnunet(verbose = TRUE)

check_vmtk(python = Sys.getenv("PYTHON_BIN", "python3"), verbose = TRUE)

check_dcm2niix(verbose = TRUE)

check_pydicom(python = Sys.getenv("PYTHON_BIN", "python3"), verbose = TRUE)

vsc_tools(verbose = TRUE)
```

## Arguments

- verbose:

  Logical. Print a status message. Default `TRUE`.

- python:

  Character. Python executable. Default: the `PYTHON_BIN` environment
  variable or `"python3"`.

## Value

Named list with `available` (logical), `version` (character or `NA`) and
`path` (character or `NA`). `check_totalseg()` also has `licence_set`
(logical; whether a TotalSegmentator licence number is configured,
needed only for its licensed tasks). `check_nnunet()` also has
`results_set` (logical; whether `nnUNet_results` points to an existing
folder). `vsc_tools()` returns a tibble with one row per tool.

## Details

|  |  |  |
|----|----|----|
| Function | Tool | Used for |
| `check_totalseg()` | `TotalSegmentator` (Wasserthal et al. 2023) | aorta, supra-aortic, iliac and internal carotid arteries, large veins ([`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md)) |
| `check_nnunet()` | `nnUNetv2_predict` (nnU-Net v2, Isensee et al. 2021) | own trained models ([`nnunet_predict()`](https://cttir.github.io/vascimagR/reference/nnunet_predict.md)) |
| `check_vmtk()` | Python 3 with 'vmtk' (Antiga et al. 2008) | reference centerlines for comparison with [`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md) |
| `check_dcm2niix()` | `dcm2niix` | [`convert_dcm2niix()`](https://cttir.github.io/vascimagR/reference/convert_dcm2niix.md) |
| `check_pydicom()` | Python 3 with 'pydicom' | optional engine of [`extract_dicom_metadata()`](https://cttir.github.io/vascimagR/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/vascimagR/reference/anonymize_dicom.md) |

## References

Antiga L, Piccinelli M, Botti L, et al. (2008). An image-based modeling
framework for patient-specific computational hemodynamics. *Medical and
Biological Engineering and Computing* 46(11):1097-1112.
[doi:10.1007/s11517-008-0420-1](https://doi.org/10.1007/s11517-008-0420-1)

## Examples

``` r
# Reports availability; returns `available = FALSE` when not installed.
check_totalseg(verbose = FALSE)$available
#> [1] FALSE
vsc_tools(verbose = FALSE)
#> # A tibble: 5 × 5
#>   tool             available version path  used_for                             
#>   <chr>            <lgl>     <chr>   <chr> <chr>                                
#> 1 TotalSegmentator FALSE     NA      NA    Aorta, supra-aortic, iliac and inter…
#> 2 nnU-Net          FALSE     NA      NA    Own trained segmentation models (nnu…
#> 3 VMTK             FALSE     NA      NA    Reference centerlines (optional comp…
#> 4 dcm2niix         FALSE     NA      NA    DICOM to NIfTI (convert_dcm2niix)    
#> 5 pydicom          FALSE     NA      NA    DICOM metadata and anonymisation (op…
```
