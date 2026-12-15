# Lesion Colour Palette and Scales

A colour for each lesion class of
[`vsc_labels()`](https://cttir.github.io/vascimagR/reference/vsc_labels.md),
chosen to be told apart on a grey CT and by readers with colour-vision
deficiency (based on the Okabe-Ito palette). Also `lumen` (vessel lumen)
and `organ` for context masks.

## Usage

``` r
pal_lesion()

scale_colour_lesion(...)

scale_fill_lesion(...)
```

## Arguments

- ...:

  Passed to
  [`ggplot2::scale_colour_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html)
  or
  [`ggplot2::scale_fill_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html).

## Value

`pal_lesion()`: named character vector of colours. The scales return
ggplot2 scales.

## Examples

``` r
pal_lesion()
#>       PSA      flap       IMH        AE haematoma        HP      clot     lumen 
#> "#CC79A7" "#F0E442" "#E69F00" "#D55E00" "#56B4E9" "#0072B2" "#009E73" "#999999" 
#>     organ 
#> "#7A7A7A" 
library(ggplot2)
vols <- data.frame(name = c("AE", "haematoma", "HP"), volume_ml = c(3, 120, 410))
ggplot(vols, aes(name, volume_ml, fill = name)) +
  geom_col() +
  scale_fill_lesion()
```
