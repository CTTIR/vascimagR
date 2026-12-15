# Vessel Centerline from a Lumen Mask

Extracts the centerline of a tubular structure (aorta, carotid, iliac
artery, a vessel tree) from a binary or label mask, in pure R. The
method is a wavefront (voxel-coding) skeleton:

## Usage

``` r
vessel_centerline(
  mask,
  label = NULL,
  root = NULL,
  step_mm = NULL,
  min_branch_mm = 10,
  spacing_mm = 1,
  smooth_mm = NULL,
  trim = TRUE,
  pixdim = NULL
)
```

## Arguments

- mask:

  Vessel lumen mask: `vsc_image`, NIfTI path or array.

- label:

  Integer or `NULL`. Label(s) of the vessel in a label map; `NULL`
  (default) uses every non-zero voxel.

- root:

  Numeric vector of length 3 or `NULL`. World coordinates (RAS mm) near
  the start of the vessel; the nearest mask voxel is used.

- step_mm:

  Numeric. Thickness of the geodesic shells. Default 1.5 times the
  largest voxel dimension.

- min_branch_mm:

  Numeric. Side branches shorter than this are pruned. Default 10. Use
  `Inf` to keep only the main branch.

- spacing_mm:

  Numeric. Spacing of the output points along each branch. Default 1.

- smooth_mm:

  Numeric. Standard deviation (mm of arc length) of the Gaussian
  smoothing of each branch. Default twice the largest voxel dimension;
  `0` turns smoothing off.

- trim:

  Logical. Drop the first half radius of the main branch (see Details).
  Default `TRUE`.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A `vsc_centerline`: a list with

- `points`: tibble with `branch`, `index`, `arc_mm` (arc length from the
  start of the branch; side branches start at their junction), world
  coordinates `x`, `y`, `z`, the tangent `tx`, `ty`, `tz`, the normal
  `nx`, `ny`, `nz` and `radius_mm`;

- `branches`: tibble with `branch`, `parent`, `parent_arc_mm` (where it
  leaves the parent), `length_mm` and `n_points`;

- `grid`: dimensions, affine and voxel size of the mask;

- `settings`: the arguments used.

## Details

1.  the largest connected part of the mask is kept;

2.  the geodesic distance (path length inside the mask, in mm) from a
    root voxel is computed by a wavefront that spreads through the
    26-neighbourhood with the true step lengths of the voxel grid;

3.  the voxels are grouped into shells of equal geodesic distance
    (`step_mm` thick); each connected part of a shell is a cross-section
    of the vessel and its centroid a centerline point. Where a shell
    splits into several parts, the vessel branches;

4.  the shell parts form a tree rooted at the root voxel. The longest
    root-to-leaf path is the main branch (branch 1); every further leaf
    path that is at least `min_branch_mm` long becomes a side branch,
    shorter ones (stubs at small side vessels or bumps of the mask) are
    pruned;

5.  each branch is resampled every `spacing_mm` along its arc length and
    smoothed with a Gaussian kernel (`smooth_mm`).

To make the first shells cut the vessel across rather than as spherical
caps around one voxel, the wavefront is restarted from the whole end
face of the vessel at the root (the mask voxels near the root that lie
furthest back along the initial direction of the vessel); with
`trim = TRUE` the first half radius of the main branch is dropped.
Without a `root`, the end of the longest geodesic path with the larger
lumen is used, which for an artery is usually its proximal end; give
`root` (world coordinates in mm) to fix it.

The radius column is the Euclidean distance transform of the mask
(distance to the centre of the nearest voxel outside the mask),
interpolated at each point: an inscribed-sphere radius, which for a
jagged voxel boundary is somewhat smaller than the mean radius. For
diameters, areas and stenosis use
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md),
which measures true orthogonal cross-sections.

Each point also carries a rotation-minimising frame: the unit tangent
(`tx`, `ty`, `tz`) and a normal (`nx`, `ny`, `nz`) that is transported
along the branch without twisting, used by
[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md)
and
[`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md).

## References

Zhou Y, Toga AW (1999). Efficient skeletonization of volumetric objects.
*IEEE Transactions on Visualization and Computer Graphics* 5(3):196-209.
[doi:10.1109/2945.795212](https://doi.org/10.1109/2945.795212)

Antiga L, Piccinelli M, Botti L, et al. (2008). An image-based modeling
framework for patient-specific computational hemodynamics. *Medical &
Biological Engineering & Computing* 46(11):1097-1112.
[doi:10.1007/s11517-008-0420-1](https://doi.org/10.1007/s11517-008-0420-1)

## See also

[`vessel_profile()`](https://cttir.github.io/vascimagR/reference/vessel_profile.md),
[`stenosis_percent()`](https://cttir.github.io/vascimagR/reference/stenosis_percent.md),
[`vessel_cpr()`](https://cttir.github.io/vascimagR/reference/vessel_cpr.md)

## Examples

``` r
tubes <- vsc_example("tubes", "vessels")
cl <- vessel_centerline(tubes, label = 8)  # straight tube, radius 3 mm
cl
#> <vsc_centerline> 1 branch, 70 points; main branch 67.96 mm, median radius 3.01
#> mm
summary(cl$points$radius_mm)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   0.527   3.009   3.013   2.944   3.017   3.030 
```
