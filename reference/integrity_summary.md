# Print Data Integrity Summary

Reports dimensions, missing values per column, and duplicate count for a
data frame. Returns the data frame invisibly for piping.

## Usage

``` r
integrity_summary(df, id_cols = NULL)
```

## Arguments

- df:

  Data frame to summarise.

- id_cols:

  Character vector. Columns to check for duplicates. Default `NULL`
  (skip duplicate check).

## Value

Invisibly returns `df`.

## Examples

``` r
lesions <- data.frame(
  pat_id = c("P01", "P01", "P02", "P02"),
  organ = c("spleen", "liver", "spleen", "spleen"),
  ae_volume_ml = c(2.1, NA, 0.4, 0.4)
)
integrity_summary(lesions, id_cols = c("pat_id", "organ"))
#> 
#> ── Data Integrity Summary ──
#> 
#> Dimensions: 4 rows x 3 columns
#> 
#> ── Missing Values 
#> ae_volume_ml: 1 (25%)
#> ! 1 duplicate combination found.
```
