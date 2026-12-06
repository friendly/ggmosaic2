
## Update: ggmosaic2 0.6.0

This is an update of ggmosaic2 0.5.1 (on CRAN). It adds a substantial set of new features for
visualizing loglinear models, described below and in `NEWS.md`.

## Test environments

* local Windows 11, R version 4.6.2 (2026-10-29 ucrt): `R CMD check --as-cran`, including the
  remote CRAN-incoming checks
* win-builder R Under development (unstable) (2026-11-17 r90926 ucrt), x86_64-w64-mingw32,
  2026-12-06: Status OK
* win-builder R version 4.6.2 (2026-10-29 ucrt), x86_64-w64-mingw32, 2026-12-06: Status OK

## R CMD check results

0 errors | 0 warnings | 0 notes (local, win-builder R-devel and R-release)

## Reverse dependencies

There are no reverse dependencies on CRAN.

## Notes for the reviewers

* The new vignette "Visualizing loglinear models: the pressure model" shows two animated GIFs of
  iterative proportional fitting. To keep the package small, the GIFs are not included in the
  package (`.Rbuildignore`); in the built vignette they are linked from the package's GitHub
  repository (`https://raw.githubusercontent.com/friendly/ggmosaic2/master/vignettes/fig/`).
  The vignette builds without them. The source tarball is about 2.3 MB.
* Writing GIF or MP4 files (`ipf_gif()`, `mosaic_animate()`) needs the suggested packages
  gifski or av; the examples that write files are in `\donttest{}`, run only if the package is
  installed (`requireNamespace()`), and write to `tempfile()`.

## Changes in 0.6.0

The main additions (see `NEWS.md` for the full list):

* **Expected-area mosaics** (`area = "expected"`): cell areas show the frequencies fitted by a
  loglinear model, as in `vcd::mosaic(type = "expected")`.
* **Jittered observations** (`geom_mosaic(jitter = TRUE)`): one point per observation in each
  cell; with expected areas this is the "pressure" display of Friendly (1995).
* **Iterative proportional fitting step by step**: new `ipf_steps()`, with `plot()`,
  `ipf_plot()`, `ipf_gif()`, `ipf_panels()` and `ipf_trace()` to draw or animate how the fit
  develops.
* **Animation**: new `mosaic_animate()` animates any mosaic over the levels of a variable (GIF
  or MP4).
* **Models in `expected`**: tables of fitted frequencies are accepted; formulas are read as by
  `MASS::loglm()`; new `"equal"` shortcut; new `residuals_type` (Pearson, deviance or
  standardized residuals).
* **Labels and legends**: `geom_mosaic_text(auto_contrast = )`; fixes to the residual legend and
  to residual outline colors.
* **Bug fixes**, including user-supplied secondary axes in `scale_x_productlist()` and
  `scale_y_productlist()` (haleyjeppson/ggmosaic#26).
* A new vignette, "Visualizing loglinear models: the pressure model". MASS moved from Suggests
  to Imports; gifski, ragg and av added to Suggests.
