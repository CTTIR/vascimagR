# Predict with an Own nnU-Net Model

Runs `nnUNetv2_predict` of nnU-Net v2 (Isensee et al. 2021) on a folder
of images, with weights the user has trained or obtained (for example a
model for extravasation, pseudoaneurysm or haemoperitoneum trained on
institutional data). No weights are shipped or downloaded. nnU-Net finds
trained models through the environment variable `nnUNet_results`, which
must point to an existing folder; set it with
[`Sys.setenv()`](https://rdrr.io/r/base/Sys.setenv.html) before the
call.

## Usage

``` r
nnunet_predict(
  input_dir,
  output_dir,
  dataset,
  configuration = "3d_fullres",
  folds = NULL,
  trainer = NULL,
  plans = NULL,
  checkpoint = NULL,
  device = c("cpu", "cuda", "mps"),
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input_dir:

  Character. Folder with the input images.

- output_dir:

  Character. Folder for the predicted label maps.

- dataset:

  Character or integer. nnU-Net dataset name or id (`-d`), e.g.
  `"Dataset501_Extravasation"` or `501`.

- configuration:

  Character. Configuration (`-c`). Default `"3d_fullres"`.

- folds:

  Integer vector or `NULL`. Folds to use (`-f`); `NULL` uses nnU-Net's
  default.

- trainer, plans, checkpoint:

  Character or `NULL`. Trainer class (`-tr`), plans identifier (`-p`)
  and checkpoint file name (`-chk`); `NULL` uses nnU-Net's defaults.

- device:

  Character. `"cpu"` (default), `"cuda"` or `"mps"`.

- overwrite:

  Logical. Run again even if the output exists. Default `FALSE`.

- verbose:

  Logical. Print the command and the tool's output. Default `TRUE`.

## Value

Path of `output_dir` with attribute `files` (one label map per case).
`NA` with a warning if the tool fails.

## Details

Input images follow the nnU-Net naming: `<case>_0000.nii.gz` for the
first channel, `<case>_0001.nii.gz` for the second (e.g. a second
contrast phase), and so on. One label map `<case>.nii.gz` per case is
expected in `output_dir`. As for
[`totalseg_vessels()`](https://cttir.github.io/vascimagR/reference/totalseg_vessels.md),
a completed run with the same inputs and arguments is reused unless
`overwrite = TRUE`.

## References

Isensee F, Jaeger PF, Kohl SAA, Petersen J, Maier-Hein KH (2021).
nnU-Net: a self-configuring method for deep learning-based biomedical
image segmentation. *Nature Methods* 18(2):203-211.
[doi:10.1038/s41592-020-01008-z](https://doi.org/10.1038/s41592-020-01008-z)

## See also

[`check_nnunet()`](https://cttir.github.io/vascimagR/reference/check_tools.md)

## Examples

``` r
if (FALSE) { # \dontrun{
Sys.setenv(nnUNet_results = "~/nnunet/results")
nnunet_predict("cases/", "predictions/", dataset = 501, folds = 0:4)
} # }
```
