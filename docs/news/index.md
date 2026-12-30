# Changelog

## Version 0.6.0.9300 (development)

### Breaking changes

- **New default colors for residuals.** In
  [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md),
  a color now always stands for the same residual, whatever the data:
  almost white up to 1, clearly tinted at 2, a full red or blue at 4,
  and darker up to 8. Before, the colors were stretched to the largest
  residual, the white section was very narrow, and the end colors very
  dark. *All plots with residual shading look different*; use
  `options(ggmosaic2.shading = "gradient")` to get the earlier colors
  back. The legend also labels -2 and 2, and -8 and 8 if there are
  residuals beyond them, where there is room.
- `residuals_type = "rstandard"` now always gives standardized *Pearson*
  residuals (“adjusted” residuals). It used the default type of
  [`rstandard()`](https://rdrr.io/r/stats/influence.measures.html),
  which is deviance in older versions of R and Pearson in recent ones,
  so the shading depended on the R version.

### New features

- [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)
  gains `shading`: `"graded"` (the new default), `"friendly"` (flat
  colors with cuts at 2 and 4, as in
  [`vcd::shading_Friendly()`](https://rdrr.io/pkg/vcd/man/shadings.html)),
  `"gradient"` (the earlier scale, also used when `low`, `mid`, `high`
  or `midpoint` is given), or a function from residuals to colors. The
  option `ggmosaic2.shading` sets the default.

- `expected` can be a fitted model: a
  [`glm()`](https://rdrr.io/r/stats/glm.html) or
  [`gnm::gnm()`](https://rdrr.io/pkg/gnm/man/gnm.html) with
  `family = poisson`, or a
  [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html). Its fitted
  frequencies are used, so models that are not hierarchical loglinear
  models (linear-by-linear association, quasi-symmetry, …) can be drawn
  directly, in all the mosaic layers and
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).
  Cells left out of a [`glm()`](https://rdrr.io/r/stats/glm.html) by
  `subset` or zero weights, such as structural zeros, are taken as
  fitted exactly. `residuals_type = "rstandard"` works with a
  [`glm()`](https://rdrr.io/r/stats/glm.html) fitted to the table shown.

- [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
  (and so
  [`ipf_plot()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md),
  [`ipf_panels()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md),
  [`ipf_gif()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md))
  gains `jitter_fill` and `jitter_stroke` for the points of
  `jitter = TRUE`: the fill of the outlined shapes 21 to 25 (a color, or
  `"fill"` for the cell’s fill) and the outline width. With a fill,
  `jitter_shape = "first"` uses the outlined square, circle, triangle
  and diamond. Black points with a white ring,
  `jitter_fill = "black", jitter_colour = "white"`, stay visible on dark
  tiles.

- Labels can show proportions:
  `geom_mosaic_text(display_values = "proportion")` gives the observed
  proportion within the parent tile (the innermost variable, given all
  the others) and `"joint"` the proportion of the total, as percentages
  (65.6%) or, with `percent = FALSE`, as proportions (0.656).

- The proportions are also new columns, `.proportion` and `.joint`, of
  the tiles, for use in
  [`after_stat()`](https://ggplot2.tidyverse.org/reference/aes_eval.html),
  and of the result of
  [`prodcalc()`](https://friendly.github.io/ggmosaic2/reference/prodcalc.md).

- New
  [`mosaic_tiles()`](https://friendly.github.io/ggmosaic2/reference/mosaic_tiles.md)
  returns the tiles of a mosaic plot as a data frame: the variables
  under their own names, positions, counts, proportions, and any
  expected frequencies and residuals. Use it to look up the numbers, or
  as the data of other layers, e.g. `ggfittext::geom_fit_text()`.

### Bug fixes

- [`after_stat()`](https://ggplot2.tidyverse.org/reference/aes_eval.html)
  and
  [`after_scale()`](https://ggplot2.tidyverse.org/reference/aes_eval.html)
  now work for `fill`, `alpha` and `colour` in the mosaic layers, as in
  `geom_mosaic(aes(alpha = after_stat(.n)))`. They were taken for
  variables to split the tiles by, and the layer was not drawn.
- [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
  and
  [`stat_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md):
  `colour` (or `color`) can now be mapped to a variable, as `fill` and
  `alpha` can, to color the tile outlines; before, the mapping was
  silently dropped. With `expected`, a mapped colour replaces the
  residual outline colors (the dashed lines for negative residuals
  remain).
- The residual legend shows the colors seen in the cells. It did not
  allow for the transparency of the tiles (`alpha = 0.8` by default), so
  it was darker than they were.

### Documentation

- New vignette, “Fitting and visualizing loglinear models with
  ggmosaic2”, on comparing a set of models in one display, models beyond
  hierarchical loglinear models (ordered categories, square tables),
  structural zeros and conditional views.
- Vignette “ggmosaic and Loglinear Models”: the model in which survival
  is jointly independent of class and sex is now given correctly, as
  `~ Class * Sex + Survived`. The vignette also shows the `shading`
  schemes.

## Version 0.6.0

CRAN release: 2026-12-06

This is a major release. A mosaic can now show a loglinear model by the
areas of its tiles as well as by their shading: with `area = "expected"`
the tiles have the sizes the model expects, and `jitter = TRUE` fills
them with one point per observation, so that cells crowded with points
hold more observations than the model expects (the “pressure” display of
Friendly, 1995).

The new
[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
follows iterative proportional fitting step by step, and
[`plot()`](https://rdrr.io/r/graphics/plot.default.html),
[`ipf_plot()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md)
and
[`ipf_gif()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md)
draw or animate how the fit develops;
[`mosaic_animate()`](https://friendly.github.io/ggmosaic2/reference/mosaic_animate.md)
animates any mosaic over the levels of a variable. `expected` also
accepts a table of fitted frequencies, and its formulas are read as
[`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html) reads them. A
new vignette, “Visualizing loglinear models: the pressure model”,
describes these displays.

### Expected-area mosaics and the pressure model

- Expected-area mosaics:
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
  [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
  and their `stat_*()` versions gain `area = c("observed", "expected")`.
  With `area = "expected"`, cell areas are the frequencies fitted by the
  `expected` model (as in `vcd::mosaic(type = "expected")`), while
  counts and residuals remain observed. `area` can be set for all layers
  in
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).

- `geom_mosaic(jitter = TRUE)` draws one point per observation inside
  each cell, from the same computation as the tiles, so points and tiles
  always agree. In an expected-area mosaic this is the “pressure”
  display of Friendly (1995): crowded cells hold more observations than
  the model expects. Points get a different shape for each category of
  the first
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  variable (`jitter_shape = "first"`), in black (`jitter_color`;
  `"fill"` uses the cell’s fill); see also `jitter_size` (default 1.5),
  `jitter_alpha` (default 1) and `seed`. The point color can be given as
  `jitter_color` or `jitter_colour`.

- Jittered points (`geom_mosaic(jitter = TRUE)`,
  [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md))
  now come from a separate random stream for each cell, so a cell’s
  points do not depend on the other cells and stay in place when its
  count changes (only appearing or disappearing). With the same `seed`,
  point positions therefore differ from earlier versions.

- New vignette, “Visualizing loglinear models: the pressure model”, on
  expected-area mosaics with jittered observations (Friendly, 1995),
  including an animation of iterative proportional fitting.

### Iterative proportional fitting

- New
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
  fits a loglinear model by iterative proportional fitting, as
  [`loglin()`](https://rdrr.io/r/stats/loglin.html) does, but keeps the
  fitted table after every step, so each step can be drawn with
  `geom_mosaic(expected = <table>, area = "expected")`. The data can be
  a table or a data frame in frequency or case form; the model is a
  `loglm()`-style formula or a
  [`loglin()`](https://rdrr.io/r/stats/loglin.html)-style list of
  margins. As in `loglm()`, a data frame gives a table of the model’s
  variables only.

- New
  [`ipf_plot()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md),
  [`ipf_gif()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md),
  [`ipf_panels()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md)
  and
  [`ipf_trace()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md)
  draw the result of
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md):
  one step as an expected-area mosaic with jittered observations, an
  animated GIF of the fit developing (needs gifski), selected steps side
  by side (needs patchwork), and G² by step.
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) on the result
  of
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
  draws the same static views, chosen by
  `type = c("mosaic", "panels", "trace")`. The help page describes how
  to use them with your own data.

### Animation

- New
  [`mosaic_animate()`](https://friendly.github.io/ggmosaic2/reference/mosaic_animate.md)
  animates any mosaic over the levels of a variable
  (`mosaic_animate(p, by = Dept, file = "ucb.gif")`), as an animated GIF
  (needs gifski), an MP4 video (needs av, much smaller), or a list of
  frames, e.g. for knitr’s `fig.show = "animate"`. Between states the
  cell frequencies are interpolated, so every frame is an exact mosaic,
  and a table of expected frequencies with a dimension for the states is
  interpolated too.

### Loglinear models in `expected`

- `expected` can also be a table of expected frequencies,
  e.g. `fitted(MASS::loglm(...))` or a step of iterative proportional
  fitting, as in `vcd::mosaic(expected = )`. Its dimensions are matched
  to the mosaic variables by name; others are summed over. With facets,
  each panel uses its own slice of the table.

- `expected` formulas are now read as by
  [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html) and
  [`vcd::mosaic()`](https://rdrr.io/pkg/vcd/man/mosaic.html): terms may
  name the variables (`~ Hair + Eye`) or give their positions
  (`~ 1 + 2`), counting the
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  variables in order, then `conds`. So `~ 1` means the first variable,
  as in `loglm()`, not an intercept. Numbers inside function calls, as
  in `~ cut(mpg, 3) + gear`, are left alone. `.` means all the
  variables, as in [`glm()`](https://rdrr.io/r/stats/glm.html): `~ .` is
  independence and `~ .^2` has all two-way terms (also in
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)).
  Formulas with no terms are an error.

- New `expected = "equal"` shortcut: the same expected frequency in
  every cell (equal probabilities, e.g. H0: pi_1 = … = pi_k), which no
  `loglm()` formula can express.

- [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
  and
  [`stat_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
  gain `expected`, now inherit `expected` from
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md)
  like the other mosaic layers, and accept `shape` mapped to a variable.

- The internal helpers behind `expected`,
  [`shortcut_to_formula()`](https://friendly.github.io/ggmosaic2/reference/shortcut_to_formula.md),
  [`build_model_formula()`](https://friendly.github.io/ggmosaic2/reference/build_model_formula.md)
  and
  [`fit_loglinear_model()`](https://friendly.github.io/ggmosaic2/reference/fit_loglinear_model.md),
  are now documented, with examples: what each shortcut means, how an
  `expected` formula is read, and how the model is fitted.

### Residual shading and labels

- New `residuals_type` argument in
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
  their `stat_*()` versions and
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md),
  as in
  [`vcdExtra::mosaic.glm()`](https://friendly.github.io/vcdExtra/reference/mosaic.glm.html):
  `"pearson"` (the default), `"deviance"` (whose squares sum to G²) or
  `"rstandard"` (standardized deviance residuals, adjusted for each
  cell’s leverage, so all have variance close to 1). They are used for
  the shading and for `geom_mosaic_text(display_values = "residual")`,
  and the legend title of
  [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)
  now names them (“Pearson Residual”, “Deviance Residual”, “Standardized
  Residual”). `"rstandard"` needs a fitted model, so it is not available
  when `expected` is a table.

- `scale_fill_residual(breaks = )`: numeric breaks now set the legend’s
  labeled values exactly, instead of being replaced by -4, 0, 4 and the
  observed extremes. This keeps the legend fixed across plots,
  e.g. animation frames.

- [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)
  gains `auto_contrast` (default `TRUE`): labels are drawn in black or
  white, whichever is easier to read against their cell (as in
  [`vcdExtra::color_table()`](https://friendly.github.io/vcdExtra/reference/color_table.html)),
  so labels on dark cells stay readable. Plots that don’t set a text
  color will now show white labels on dark cells; use
  `auto_contrast = FALSE` for black text throughout.

- [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)
  labels on residual-shaded mosaics no longer take the dark blue/dark
  red residual outline colors added in 0.5.1, which made labels hard to
  read on dark cells. Cell outlines are unchanged, and a color set on
  the text layer (e.g. `color = "white"`) or mapped with
  [`after_stat()`](https://ggplot2.tidyverse.org/reference/aes_eval.html)
  still takes effect.

- Residual outline colors no longer interfere with a color scale in
  another layer. Before, `geom_mosaic(expected = ...)` with, e.g.,
  `geom_mosaic_jitter(aes(color = Hair))` recolored the outlines and
  added “darkblue”/“darkred” levels to the points’ color scale.

- `geom_mosaic(expected = ...)` without a fill mapping no longer fails
  to draw when
  [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)
  is not added: the residual scale is supplied automatically. As a
  result,
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)
  labels on such plots now get their `auto_contrast` color. A fixed fill
  (e.g. `fill = "white"`) is kept, with no residual fill scale or
  legend.

- [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)’s
  legend no longer labels an observed minimum or maximum that would
  print the same as a reference value or supplied limit. Previously, a
  mosaic with no association (O = E) showed a stray “-0.0” beside “0.0”,
  and an extreme just past a limit (e.g. 4.03 with `limits = c(-4, 4)`)
  showed a second “+4.0”.

### Minor changes and bug fixes

- [`scale_x_productlist()`](https://friendly.github.io/ggmosaic2/reference/scale_x_productlist.md)
  and
  [`scale_y_productlist()`](https://friendly.github.io/ggmosaic2/reference/scale_x_productlist.md)
  accept a user-supplied secondary axis again
  (`sec.axis = sec_axis(...)` or a formula); with ggplot2 4.x any
  `sec.axis` gave an error (haleyjeppson/ggmosaic#26).

- Non-integer counts with a model in `expected` (from non-integer
  weights) no longer give a “non-integer x” warning from
  [`glm()`](https://rdrr.io/r/stats/glm.html) for every cell; the fit
  was not affected.

- [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
  now rounds non-integer cell counts (from non-integer weights) to the
  nearest whole number of points, as `geom_mosaic(jitter = TRUE)` does.
  Before, it truncated them, so a cell with a count below 1 got no
  points.

## Version 0.5.1

CRAN release: 2026-09-16

- Addressed CRAN review feedback: added `\value` documentation to the
  `GeomMosaic`, `GeomMosaicJitter`, `GeomMosaicText`, `StatMosaic`,
  `StatMosaicJitter`, and `StatMosaicText` ggproto objects; fixed a
  broken
  [`prodcalc()`](https://friendly.github.io/ggmosaic2/reference/prodcalc.md)
  example (a stray
  [`library(productplots)`](https://github.com/hadley/productplots) call
  was masking its `offset` argument) and unwrapped it; and replaced
  `\dontrun` with `\donttest` for the larger
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
  example block.

- Added
  [`facet_mosaic_grid()`](https://friendly.github.io/ggmosaic2/reference/facet_mosaic_grid.md)
  for mosaic-aware faceting (haleyjeppson/ggmosaic#78): each facet panel
  gets independent x/y product scales and category axes drawn at
  panel-specific positions, and it supports multiple mosaic layers,
  [`theme_mosaic()`](https://friendly.github.io/ggmosaic2/reference/theme_mosaic.md),
  [`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html),
  manual product scales, margins, and residual shading.

- Mosaic layers
  ([`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
  [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md))
  now resolve their plot mapping at build time, like ordinary `ggplot2`
  layers, so an
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html) mapping
  added or changed after a mosaic layer has already been added is now
  picked up correctly instead of being frozen at the point the layer was
  added.

- Added
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md)
  for sharing `divider`, `offset`, and `expected` across sibling mosaic
  layers in one plot, so multi-layer plots
  (e.g. [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md) +
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md))
  no longer need the same argument repeated on every layer. An explicit
  layer argument, including `expected = NULL`, still overrides the
  plot-level setting.

- Improved Pearson residual shading: negative residuals are now dark red
  and positive residuals dark blue, with matching dashed/solid cell
  outlines (disable via `color = NA`, or override
  color/linetype/linewidth directly). Added a custom residual legend
  with signed labels, observed extrema, supplied limits, reference
  values at -4/0/+4, endpoint color squishing, and collision-aware
  ticks/labels, in both vertical and horizontal layouts.

- Fixed mosaic spacing: `offset` is now the fixed gap at the deepest
  split, with gaps increasing by a factor of 1.5 toward outer splits
  (previously inconsistent), converted to local rectangle coordinates
  and safely constrained for very small cells; `offset` is validated as
  a single finite, non-negative value. **This changes spacing output
  relative to earlier versions.**

- Fixed namespace-only use (haleyjeppson/ggmosaic#82): calls such as
  [`ggmosaic2::geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
  and
  [`ggmosaic2::product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  now work without
  [`library(ggmosaic2)`](https://friendly.github.io/ggmosaic2/).

- Variables mapped only to `fill` or `alpha` (and `color` in
  [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md))
  remain available to the mosaic calculation and point aesthetics, but
  are no longer shown on the automatic product axes; only variables
  mapped through `x` or `conds` are labeled there
  (haleyjeppson/ggmosaic#39, haleyjeppson/ggmosaic#77). Variables can
  now be created within
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  and factors can be reordered for display.

- [`theme_mosaic()`](https://friendly.github.io/ggmosaic2/reference/theme_mosaic.md)
  now passes additional arguments through `...` to
  [`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html).

- Added the `introducing-ggmosaic2` vignette.

- Lightened the default
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
  tile fill (`grey30` -\> `grey55`).

- Fixed `inst/CITATION` for the `ggmosaic2` fork: retitled from
  `ggmosaic`, authors and year are now pulled from `DESCRIPTION` instead
  of hardcoded, and a broken multi-URL field is fixed.

- Deprecated
  [`ggmosaic_app()`](https://friendly.github.io/ggmosaic2/reference/ggmosaic_app.md),
  kept only for the historical record.

- The `introducing-ggmosaic2` vignette was edited for clarity and
  detail.

## Version 0.5.0

`ggmosaic2` is a standalone continuation of `ggmosaic`, which was
removed from CRAN around November 2025 and appeared unmaintained (the
loglinear-models/residual-shading pull request below,
<https://github.com/haleyjeppson/ggmosaic/pull/86>, was never acted on).

Rather than take over the original package name, this work continues
independently as `ggmosaic2`, maintained by Michael Friendly, with
original authors Haley Jeppson, Heike Hofmann, and Di Cook retained as
authors in `DESCRIPTION`.

The version number picks up from the last CRAN/fork release (0.4.1)
rather than resetting, since this carries forward that code and history
rather than starting fresh. Everything below this entry is inherited
`ggmosaic` history, prior to the fork.

- Fixed stale `ggmosaic::` self-references left over from the rename
  (`vignettes/ggmosaic.Rmd`, the bundled Shiny apps under
  `inst/shiny/`), which broke building since `ggmosaic` is no longer on
  CRAN. Also pointed `_pkgdown.yml` at the new package’s own site.

## Version 0.4.1

Extensive changes to introduce fitting loglinear models and
residual-based shading, described in
<https://github.com/haleyjeppson/ggmosaic/pull/86>

- added labeling for cells (obs/exp/res)
- added loglinear-models vignette to explain this
- added vignette on forms of frequency data
- fix error from ggmosaic vignette related to
  [`tapply()`](https://rdrr.io/r/base/tapply.html) in `R/divide.R`

## Version 0.3.4

- updated for compatible with ggplot2 3.5.0

## Version 0.3.3

- A geom,
  [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md),
  and an associated stat,
  [`stat_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md),
  has been added.

- A geom,
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
  and an associated stat,
  [`stat_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  has been added.

- [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)
  now supports using labels and ggrepel
  ([@gregeleu](https://github.com/gregeleu),
  [\#50](https://github.com/friendly/ggmosaic2/issues/50)).

- A theme for mosaic plots,
  [`theme_mosaic()`](https://friendly.github.io/ggmosaic2/reference/theme_mosaic.md),
  has been added.

## Version 0.3.0

### Breaking changes

- ggmosaic 0.3.0 is now compatible with ggplot2 3.3.0 and tidyr 1.0.0.
