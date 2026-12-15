# Cache Folder of vascimagR

The folder where
[`download_dataset()`](https://cttir.github.io/vascimagR/reference/download_dataset.md)
puts downloads by default: `tools::R_user_dir("vascimagR", "cache")`.

## Usage

``` r
vsc_cache_dir()
```

## Value

Character. Path of the folder (it may not exist yet).

## Examples

``` r
vsc_cache_dir()
#> [1] "/home/runner/.cache/R/vascimagR"
```
