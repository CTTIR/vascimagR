# Attenuation of a Region of Interest

Median (or mean) attenuation of the voxels of a mask, after removing a
rim of `erode_mm` at its edge so that partial volume with the
surroundings does not lower the value of small vessels. Used for the
aortic and portal venous attenuation of
[`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
and for the reference attenuation of
[`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md).

## Usage

``` r
roi_hu(
  image,
  mask,
  label = NULL,
  erode_mm = NULL,
  stat = c("median", "mean"),
  pixdim = NULL
)
```

## Arguments

- image:

  CT image (`vsc_image`, NIfTI path or array).

- mask:

  Mask or label map on the grid of `image`.

- label:

  Integer or `NULL`. Label(s) to use; `NULL` uses all non-zero voxels.

- erode_mm:

  Numeric. Rim to remove. Default the largest voxel dimension; falls
  back to the whole mask if nothing is left.

- stat:

  Character. `"median"` (default) or `"mean"`.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A number (HU).

## Examples

``` r
ct <- vsc_example("spleen", phase = "arterial")
ves <- vsc_example("spleen", "vessels")
roi_hu(ct, ves, label = 1)   # aorta
#> [1] 320
roi_hu(ct, ves, label = 3)   # portal vein
#> [1] 110
```
