# Download an Open Dataset

Downloads a dataset of
[`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md)
that can be fetched without registration, into a cache folder. For
datasets that need registration, an agreement or an application, it
prints how to get access and returns `NA`: `vascimagR` never downloads
data on the user's behalf that requires accepting terms.

## Usage

``` r
download_dataset(id, dest = vsc_cache_dir(), overwrite = FALSE)
```

## Arguments

- id:

  Character. Dataset `id` from
  [`vsc_datasets()`](https://cttir.github.io/vascimagR/reference/vsc_datasets.md).

- dest:

  Character. Folder to download into. Default
  [`vsc_cache_dir()`](https://cttir.github.io/vascimagR/reference/vsc_cache_dir.md).

- overwrite:

  Logical. Download again if the file exists. Default `FALSE`.

## Value

The path of the downloaded file, or `NA` (invisibly) when the dataset
cannot be downloaded directly.

## Details

Imaging Data Commons collections are many DICOM series;
`download_dataset()` prints the command to fetch a selection with the
`idc-index` Python package instead of downloading them itself.

Downloads can be large (see `download_size_mb`); for patient data, store
them where your institution's data protection rules allow.

## Examples

``` r
# Datasets with an application process only print how to get access:
download_dataset("rsna-atd")
#> ℹ RSNA 2023 Abdominal Trauma Detection cannot be downloaded directly.
#>   Access: account and acceptance of terms (Kaggle).
#>   Licence: competition rules: non-commercial incl. academic research, no
#>   redistribution.
#>   See
#>   <https://www.kaggle.com/competitions/rsna-2023-abdominal-trauma-detection>.

if (FALSE) { # \dontrun{
# About 0.3 GB: digital subtraction angiography with artery masks (CC BY 4.0)
download_dataset("dias")
} # }
```
