
## Update: ggmosaic2 0.7.0

This is an update of ggmosaic2 0.6.0 (on CRAN since 2026-12-06). It adds new features for fitting
and showing loglinear models and for labeling mosaic plots, and changes the default colors for
residuals, as described below and in `NEWS.md`.

## Test environments

<!-- TODO before submission: rerun on the final 0.7.0 tarball and fill in dates and R versions -->

* local Windows 11, R version 4.6.2 (2026-10-29 ucrt): `R CMD check --as-cran`, including the
  remote CRAN-incoming checks
* TODO: win-builder, R-devel
* TODO: win-builder, R-release
* R-hub, Linux, R Under development (unstable) (2026-12-27 r91164), 2026-12-30: Status OK
* R-hub, macOS arm64, R Under development (unstable) (2026-12-29 r91195), 2026-12-30: Status OK

## R CMD check results

TODO: confirm on the final tarball: 0 errors | 0 warnings | 0 notes

## Reverse dependencies

There are no reverse dependencies on CRAN.

## Notes for the reviewers

* The vignette "Visualizing loglinear models: the pressure model" shows two animated GIFs of
  iterative proportional fitting. As in 0.6.0, to keep the package small, the GIFs are not included
  in the package (`.Rbuildignore`); in the built vignette they are linked from the package's GitHub
  repository (`https://raw.githubusercontent.com/friendly/ggmosaic2/master/vignettes/fig/`).
  The vignette builds without them. The source tarball is about 2.8 MB.
* Writing GIF or MP4 files (`ipf_gif()`, `mosaic_animate()`) needs the suggested packages
  gifski or av; the examples that write files are in `\donttest{}`, run only if the package is
  installed (`requireNamespace()`), and write to `tempfile()`.

## Changes in 0.7.0

Changes in behavior:

* **New default colors for residuals** in `scale_fill_residual()`: a color now stands for the same
  residual in every plot, so plots with residual shading look different.
  `options(ggmosaic2.shading = "gradient")` restores the earlier colors.
* `residuals_type = "rstandard"` always gives standardized Pearson residuals. Before, the type
  depended on the version of R.

The main additions (see `NEWS.md` for the full list):

* **Shading schemes**: `scale_fill_residual(shading = )`.
* **Fitted models in `expected`**: a Poisson `glm()` or `gnm::gnm()`, or a `MASS::loglm()`.
* **Proportions**: `geom_mosaic_text(display_values = "proportion")` and `"joint"`, also available
  to `after_stat()`.
* **Tile data**: new `mosaic_tiles()` returns the tiles of a mosaic plot as a data frame.
* **Jittered points** can be filled and outlined (`jitter_fill`, `jitter_stroke`).
* **Bug fixes**: `after_stat()` and a mapped `colour` now work in the mosaic layers; the residual
  legend matches the colors of the cells.
* A new vignette, "Fitting and visualizing loglinear models with ggmosaic2". gnm added to Suggests.
