# Segment Vessels with TotalSegmentator

A thin wrapper around TotalSegmentator (Wasserthal et al. 2023), run on
a CT in NIfTI format. TotalSegmentator is not needed by the rest of the
package; it is found on the `PATH` after `pip install TotalSegmentator`
(see
[`check_tools()`](https://cttir.github.io/vascimagR/reference/check_tools.md)).
The masks it writes are read with
[`read_image()`](https://cttir.github.io/vascimagR/reference/vsc_image.md)
and can go straight into
[`vessel_centerline()`](https://cttir.github.io/vascimagR/reference/vessel_centerline.md),
[`ct_phase()`](https://cttir.github.io/vascimagR/reference/ct_phase.md)
or
[`detect_extravasation()`](https://cttir.github.io/vascimagR/reference/detect_extravasation.md)
(as vessels to exclude).

## Usage

``` r
totalseg_vessels(
  input,
  output_dir = NULL,
  task = c("total", "headneck_bones_vessels"),
  structures = c("aorta", "supra_aortic", "iliac", "veins", "portal"),
  device = "cpu",
  fast = FALSE,
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Character. Path to the CT (`.nii` or `.nii.gz`).

- output_dir:

  Character. Folder for the output. Default: `<input>_totalseg_<task>`
  next to the input.

- task:

  Character. `"total"` (default) or `"headneck_bones_vessels"`.

- structures:

  Character. Vessel groups for `task = "total"`: any of `"aorta"`,
  `"supra_aortic"`, `"iliac"`, `"veins"`, `"portal"`. Default all.

- device:

  Character. `"cpu"`, `"gpu"` or `"gpu:X"`.

- fast:

  Logical. Use TotalSegmentator's faster 3 mm model. Default `FALSE`.

- overwrite:

  Logical. Run again even if the output exists. Default `FALSE`.

- verbose:

  Logical. Print the command and the tool's output. Default `TRUE`.

## Value

Path of the output folder with attribute `files` (one mask per
structure). `NA` with a warning if the tool fails.

## Details

- `task = "total"` runs the openly licensed `total` task restricted
  (`--roi_subset`) to the vessel classes chosen in `structures`:
  `"aorta"` (aorta), `"supra_aortic"` (brachiocephalic trunk, left and
  right subclavian and common carotid arteries), `"iliac"` (left and
  right common iliac arteries), `"veins"` (superior and inferior vena
  cava, left and right brachiocephalic and iliac veins) and `"portal"`
  (portal and splenic vein). One mask file per class is written.

- `task = "headneck_bones_vessels"` runs the open head-and-neck subtask,
  which adds the left and right internal carotid arteries and internal
  jugular veins (with bones and cartilages of the neck); `structures` is
  ignored and the four vessel masks are checked.

The `total` task has no visceral arteries (coeliac trunk, superior
mesenteric, renal or splenic artery), no vertebral and no limb arteries,
and no injury classes. Tasks that need a TotalSegmentator licence (e.g.
`heartchambers_highres`, `coronary_arteries`, the aorta report and the
contrast-phase model, free for non-commercial use only) are not wrapped;
run them directly if your licence allows it.

Outputs are written next to the input unless a folder is given. An
existing output made from the same input and arguments is reused, unless
`overwrite = TRUE`; a receipt with checksums records what was run.
Automatic masks are a starting point: check them (for instance with
[`plot_slice()`](https://cttir.github.io/vascimagR/reference/plot_slice.md))
before measuring. Models trained on normal anatomy may leave out a
pseudoaneurysm sac, an intimal flap or extravasated contrast.

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024)

## See also

[`nnunet_predict()`](https://cttir.github.io/vascimagR/reference/nnunet_predict.md)
for own trained models,
[`check_tools()`](https://cttir.github.io/vascimagR/reference/check_tools.md)

## Examples

``` r
if (FALSE) { # \dontrun{
out <- totalseg_vessels("cta.nii.gz", structures = c("aorta", "iliac"))
aorta <- read_image(file.path(out, "aorta.nii.gz"))
totalseg_vessels("neck_cta.nii.gz", task = "headneck_bones_vessels")
} # }
```
