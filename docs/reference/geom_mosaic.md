# Mosaic plots.

A mosaic plot is a convenient graphical summary of the conditional
distributions in a contingency table and is composed of spines in
alternating directions.

## Usage

``` r
geom_mosaic(
  mapping = NULL,
  data = NULL,
  stat = "mosaic",
  position = "identity",
  na.rm = FALSE,
  divider = mosaic(),
  offset = 0.01,
  show.legend = NA,
  inherit.aes = TRUE,
  expected = NULL,
  area = c("observed", "expected"),
  residuals_type = c("pearson", "deviance", "rstandard"),
  jitter = FALSE,
  jitter_shape = "first",
  jitter_colour = "black",
  jitter_size = 1.5,
  jitter_alpha = 1,
  jitter_fill = NA,
  jitter_stroke = 0.5,
  seed = NA,
  jitter_color = NULL,
  ...
)

stat_mosaic_text(
  mapping = NULL,
  data = NULL,
  geom = "Text",
  position = "identity",
  na.rm = FALSE,
  divider = mosaic(),
  show.legend = NA,
  inherit.aes = TRUE,
  offset = 0.01,
  expected = NULL,
  area = c("observed", "expected"),
  residuals_type = c("pearson", "deviance", "rstandard"),
  ...
)

stat_mosaic(
  mapping = NULL,
  data = NULL,
  geom = "mosaic",
  position = "identity",
  na.rm = FALSE,
  divider = mosaic(),
  show.legend = NA,
  inherit.aes = TRUE,
  offset = 0.01,
  expected = NULL,
  area = c("observed", "expected"),
  residuals_type = c("pearson", "deviance", "rstandard"),
  ...
)
```

## Arguments

- mapping:

  Set of aesthetic mappings created by
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html). If
  specified and `inherit.aes = TRUE` (the default), it is combined with
  the default mapping at the top level of the plot. You must supply
  `mapping` if there is no plot mapping.

- data:

  The data to be displayed in this layer. There are three options:

  If `NULL`, the default, the data is inherited from the plot data as
  specified in the call to
  [`ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html).

  A `data.frame`, or other object, will override the plot data. All
  objects will be fortified to produce a data frame. See
  [`fortify()`](https://ggplot2.tidyverse.org/reference/fortify.html)
  for which variables will be created.

  A `function` will be called with a single argument, the plot data. The
  return value must be a `data.frame`, and will be used as the layer
  data. A `function` can be created from a `formula` (e.g.
  `~ head(.x, 10)`).

- stat:

  The statistical transformation to use on the data for this layer. When
  using a `geom_*()` function to construct a layer, the `stat` argument
  can be used to override the default coupling between geoms and stats.
  The `stat` argument accepts the following:

  - A `Stat` ggproto subclass, for example `StatCount`.

  - A string naming the stat. To give the stat as a string, strip the
    function name of the `stat_` prefix. For example, to use
    [`stat_count()`](https://ggplot2.tidyverse.org/reference/geom_bar.html),
    give the stat as `"count"`.

  - For more information and other ways to specify the stat, see the
    [layer
    stat](https://ggplot2.tidyverse.org/reference/layer_stats.html)
    documentation.

- position:

  A position adjustment to use on the data for this layer. This can be
  used in various ways, including to prevent overplotting and improving
  the display. The `position` argument accepts the following:

  - The result of calling a position function, such as
    [`position_jitter()`](https://ggplot2.tidyverse.org/reference/position_jitter.html).
    This method allows for passing extra arguments to the position.

  - A string naming the position adjustment. To give the position as a
    string, strip the function name of the `position_` prefix. For
    example, to use
    [`position_jitter()`](https://ggplot2.tidyverse.org/reference/position_jitter.html),
    give the position as `"jitter"`.

  - For more information and other ways to specify the position, see the
    [layer
    position](https://ggplot2.tidyverse.org/reference/layer_positions.html)
    documentation.

- na.rm:

  If `FALSE` (the default), removes missing values with a warning. If
  `TRUE` silently removes missing values.

- divider:

  Divider function. The default divider function is mosaic() which will
  use spines in alternating directions. The four options for
  partitioning:

  - `vspine` Vertical spine partition: width constant, height varies.

  - `hspine` Horizontal spine partition: height constant, width varies.

  - `vbar` Vertical bar partition: height constant, width varies.

  - `hbar` Horizontal bar partition: width constant, height varies.

  When omitted, `divider` can be inherited from
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).

- offset:

  Set the fixed gap at the deepest split. Gaps increase by a factor of
  1.5 toward the outermost split. When omitted, the value can be
  inherited from
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).

- show.legend:

  logical. Should this layer be included in the legends? `NA`, the
  default, includes if any aesthetics are mapped. `FALSE` never
  includes, and `TRUE` always includes. It can also be a named logical
  vector to finely select the aesthetics to display. To include legend
  keys for all levels, even when no data exists, use `TRUE`. If `NA`,
  all levels are shown in legend, but unobserved levels are omitted.

- inherit.aes:

  If `FALSE`, overrides the default aesthetics, rather than combining
  with them. This is most useful for helper functions that define both
  data and aesthetics and shouldn't inherit behaviour from the default
  plot specification, e.g.
  [`annotation_borders()`](https://ggplot2.tidyverse.org/reference/annotation_borders.html).

- expected:

  Optional specification for loglinear model residual shading. Can be a
  formula, a character shortcut, or NULL (default, no model). Formulas
  are read as by
  [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html) and
  [`vcd::mosaic()`](https://rdrr.io/pkg/vcd/man/mosaic.html): terms are
  the mosaic's variables, by name (`~ Hair + Eye`) or by position
  (`~ 1 + 2`), so `~ 1` means the first variable, not an intercept. A
  `.` stands for all the variables, as in
  [`glm()`](https://rdrr.io/r/stats/glm.html): `~ .` is independence and
  `~ .^2` has all two-way terms. Positions count the
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  variables in order, then the `conds` variables. Shortcuts:
  `"independence"` (all main effects), `"conditional"` (independence
  given `conds`), `"saturated"`, and `"equal"` (the same expected
  frequency in every cell, which no `loglm()` formula can express).
  `expected` can also be a table (or array) of expected frequencies,
  e.g. `fitted(MASS::loglm(...))` or a step of iterative proportional
  fitting, as in `vcd::mosaic(expected = )`. Its dimensions are matched
  to the mosaic variables by name (`names(dimnames(x))`); dimensions not
  in the mosaic are summed over. A data frame with a `Freq` column, as
  from `as.data.frame(table)`, is accepted too. Or `expected` can be a
  fitted model for frequencies: a
  [`glm()`](https://rdrr.io/r/stats/glm.html) or
  [`gnm::gnm()`](https://rdrr.io/pkg/gnm/man/gnm.html) with
  `family = poisson`, or a
  [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html). Its fitted
  frequencies are used as such a table. Cells left out of a
  [`glm()`](https://rdrr.io/r/stats/glm.html) (by `subset` or zero
  weights), such as structural zeros, are taken as fitted exactly. With
  facets, each panel is compared with its own slice of the table, so the
  table needs a dimension for each facet variable that splits the layer
  (an error names any it lacks). Models given as a formula or shortcut
  are fitted separately in each panel. When omitted, the value can be
  inherited from
  [`mosaic_settings`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).
  An explicitly supplied layer value takes priority; in particular,
  `expected = NULL` turns off a plot-level model for that layer. When
  specified, residuals (see `residuals_type`) are calculated and
  automatically mapped to fill (unless fill aesthetic is explicitly
  set). Use with
  [`scale_fill_residual`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)
  for a diverging color scale. Positive residuals receive a solid dark
  blue outline and negative residuals a dashed dark red outline by
  default. Residuals within numerical tolerance of zero receive a solid
  black outline. Set `color = NA` to remove the outlines from both the
  cells and the residual legend. A fixed `fill` (e.g. `fill = "white"`)
  keeps the outlines but replaces the residual shading, with no fill
  scale or legend.

- area:

  Which frequencies determine the cell areas. `"observed"` (the default)
  gives the usual mosaic. `"expected"` sizes each cell by the frequency
  fitted by the `expected` model (which must be given), as in
  `vcd::mosaic(type = "expected")`: the display of what the model
  predicts, against which observed counts (`jitter = TRUE`) or residual
  shading can be judged. When omitted, the value can be inherited from
  [`mosaic_settings`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).

- residuals_type:

  The residuals used for shading (and for
  `geom_mosaic_text(display_values = "residual")`), as in
  [`vcdExtra::mosaic.glm()`](https://friendly.github.io/vcdExtra/reference/mosaic.glm.html):
  `"pearson"` (the default), \\(n - m) / \sqrt{m}\\ for observed count
  \\n\\ and expected frequency \\m\\; `"deviance"`, whose squares sum to
  the likelihood-ratio \\G^2\\; or `"rstandard"`, standardized Pearson
  residuals, adjusted for each cell's leverage so that all have variance
  close to 1. `"rstandard"` needs a model fitted to the data: a formula,
  a shortcut, or a [`glm()`](https://rdrr.io/r/stats/glm.html) of the
  same table. It cannot be used when `expected` is a table of
  frequencies or a `loglm()`. The legend title of
  [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)
  follows the type. See
  [`fit_loglinear_model()`](https://friendly.github.io/ggmosaic2/reference/fit_loglinear_model.md)
  for the formulas. When omitted, the value can be inherited from
  [`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).

- jitter:

  If `TRUE`, draw one point for each observation, scattered uniformly
  within its cell. With `area = "expected"` this shows the observed
  counts against the space the model allots them: crowded cells have
  more observations than expected (positive residuals), sparse cells
  fewer (Friendly, 1995). Points and tiles come from the same
  computation, so they always agree. For point aesthetics mapped to
  variables (with legends), use
  [`geom_mosaic_jitter`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
  as a separate layer instead. With non-integer weights, each cell's
  count is rounded to the nearest whole number of points, so the total
  number of points can differ slightly from the sum of the weights.

- jitter_shape:

  Point shapes. `"first"` (the default) gives a different shape to each
  category of the first variable in
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md):
  first the filled square, circle, triangle and diamond (shapes 15 to
  18), which stay visible when small, then open shapes (1, 2, 5, 13,
  ...). Otherwise a single shape (number or name) for all points. For
  other shapes, or a legend, map `shape` in
  [`geom_mosaic_jitter`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
  and use
  [`scale_shape_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html).

- jitter_colour, jitter_color:

  Point color: either spelling works. A single color, `"black"` by
  default, or `"fill"` for each cell's fill color, drawn opaque. Points
  of the fill color are hard to see in cells shaded near white
  (residuals near 0).

- jitter_size:

  Point size, default 1.5 (as in
  [`ggplot2::geom_point()`](https://ggplot2.tidyverse.org/reference/geom_point.html)).
  Reduce it for large tables or small cells.

- jitter_alpha:

  Point opacity, from 0 (invisible) to 1 (opaque, the default). It is
  separate from the tiles' `alpha`: `alpha = 0.15` fades the tiles but
  leaves the points opaque.

- jitter_fill:

  Fill color of the points, used only by the outlined shapes 21 to 25,
  whose border is `jitter_colour`. `NA` (the default) draws the usual
  solid shapes; a color, or `"fill"` for each cell's fill color, makes
  `jitter_shape = "first"` use the outlined square, circle, triangle and
  diamond (22, 21, 24, 23) instead of 15 to 18. A point with a white
  ring, visible on dark and light tiles alike, is
  `jitter_fill = "black", jitter_colour = "white"`.

- jitter_stroke:

  Width of the points' outline, default 0.5 (as in
  [`ggplot2::geom_point()`](https://ggplot2.tidyverse.org/reference/geom_point.html)).

- seed:

  Random seed for the point positions. The default, `NA`, picks one when
  the layer is created, so the points do not move when the plot is
  redrawn or resized. It follows
  [`set.seed()`](https://rdrr.io/r/base/Random.html), and creating the
  layer does not use up any random numbers.

- ...:

  other arguments passed on to `layer`. These are often aesthetics, used
  to set an aesthetic to a fixed value, like `color = 'red'` or
  `size = 3`. They may also be parameters to the paired geom/stat.

- geom:

  The geometric object to use to display the data for this layer. When
  using a `stat_*()` function to construct a layer, the `geom` argument
  can be used to override the default coupling between stats and geoms.
  The `geom` argument accepts the following:

  - A `Geom` ggproto subclass, for example `GeomPoint`.

  - A string naming the geom. To give the geom as a string, strip the
    function name of the `geom_` prefix. For example, to use
    [`geom_point()`](https://ggplot2.tidyverse.org/reference/geom_point.html),
    give the geom as `"point"`.

  - For more information and other ways to specify the geom, see the
    [layer
    geom](https://ggplot2.tidyverse.org/reference/layer_geoms.html)
    documentation.

## Value

A `ggplot2` layer that can be added to a plot.

## Details

Variables mapped only to `fill`, `alpha` or `color` retain their
historical role as innermost mosaic partitions, but they are not shown
on the automatic product axes. Position axes label only variables
explicitly mapped through `x` or `conds`. If an aesthetic variable is
also included in
[`product()`](https://friendly.github.io/ggmosaic2/reference/product.md),
it remains eligible for an axis label.

Product variables are ordered from innermost to outermost. With the
default mosaic divider, reversing two variables swaps their horizontal
and vertical roles; for example, `product(predictions, actual)` places
`actual` on the primary x axis.

An aesthetic can also show a value computed for the tiles, such as
`aes(alpha = after_stat(.proportion))`. This does not split them
further. The values are the observed count `.n`, its proportion within
the parent tile `.proportion` and of the panel total `.joint`, and, with
`expected`, `.expected` and `.residual`. See
[`mosaic_tiles()`](https://friendly.github.io/ggmosaic2/reference/mosaic_tiles.md)
to get them as a data frame.

## Aesthetics

Besides the mosaic variables (`x = product(...)`, `conds`) and `weight`,
`geom_mosaic()` understands these aesthetics for the tiles. Each can be
set to a fixed value in the layer (e.g. `alpha = 0.3`) or, for `fill`,
`alpha` and `color`, mapped to a variable (see Details).

- `fill`:

  Tile color. Default `"grey55"`; with `expected` and no mapping, the
  residuals (Pearson by default, see `residuals_type` and
  [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)).

- `alpha`:

  Tile transparency, default `0.8`. It applies to the tile fill and,
  when `color` is not set, to the outline, which is then drawn in the
  fill color. It does not apply to residual outlines or to the points of
  `jitter = TRUE` (use `jitter_alpha`).

- `color`:

  Tile outline. Default `NA`, which draws the outline in the tile's fill
  color (with `alpha`), so it blends into the tile. With `expected`, the
  default is dark blue (solid) for positive and dark red (dashed) for
  negative residuals, and setting `color = NA` in the layer removes
  these outlines (also from the residual legend). A mapped `color` (e.g.
  `aes(color = Hair)`; `colour` works too) colors the outlines by that
  variable, in place of the residual colors; the residual linetypes
  remain. Thin outlines show it poorly: increase `linewidth`.

- `linetype`, `linewidth`:

  Outline type and width; defaults `"solid"` and `0.1` (`0.4` for
  residual outlines).

## Computed variables

- x:

  location of center of the rectangle

- y:

  location of center of the rectangle

&nbsp;

- xmin:

  location of bottom left corner

- xmax:

  location of bottom right corner

- ymin:

  location of top left corner

- ymax:

  location of top right corner

## References

Friendly, M. (1995). Conceptual and visual models for categorical data.
*The American Statistician*, 49(2), 153–160.
[doi:10.1080/00031305.1995.10476134](https://doi.org/10.1080/00031305.1995.10476134)

## Author

Gavin Klorfine

## Examples

``` r

data(titanic)

ggplot(data = titanic, aes(x = product(Class), fill = Survived)) +
  geom_mosaic()

# good practice: use the 'dependent' variable (or most important variable)
# as fill variable

# if there is only one variable inside `product()`,
# `product()` can be omitted
ggplot(data = titanic, aes(x = Class, fill = Survived)) +
  geom_mosaic()


ggplot(data = titanic,
       aes(x = product(Class, Age), fill = Survived)) +
  geom_mosaic()


ggplot(data = titanic,
       aes(x = product(Class), conds = product(Age), fill = Survived)) +
  geom_mosaic()


# if there is only one variable inside `product()`,
# `product()` can be omitted
ggplot(data = titanic, aes(x = Class, conds = Age, fill = Survived)) +
  geom_mosaic()


ggplot(data = titanic,
       aes(x = product(Survived, Class), fill = Age)) +
  geom_mosaic()


# Variables can be transformed directly inside mosaic aesthetics
ggplot(data = mtcars,
       aes(x = product(factor(gear)), fill = factor(cyl))) +
  geom_mosaic()


# A fill-only variable colors and partitions the tiles without appearing on
# a position axis. Reverse the product order to put `actual` on the x axis.
set.seed(19790801)
predictions <- sample(iris$Species)
confusion <- as.data.frame(table(actual = iris$Species, predictions))
confusion$is_correct <- ifelse(
  confusion$actual == confusion$predictions,
  "Correct prediction", "Incorrect prediction"
)
ggplot(confusion, aes(
    weight = Freq,
    x = product(predictions, actual),
    fill = is_correct
  )) +
  geom_mosaic()


# Wrapped in donttest: still runs under R CMD check --run-donttest and is
# exercised by the package's tests to make sure it works.
# \donttest{
data(happy)

ggplot(data = happy, aes(x = product(happy))) +
  geom_mosaic(divider = "hbar")


ggplot(data = happy, aes(x = product(happy))) +
  geom_mosaic() +
  coord_flip()


# weighting is important
ggplot(data = happy, aes(weight = wtssall, x = product(happy))) +
  geom_mosaic()


ggplot(data = happy,
       aes(weight = wtssall, x = product(health), fill = happy)) +
  geom_mosaic() +
  theme(axis.text.x=element_text(angle=35))


ggplot(data = happy,
       aes(weight = wtssall, x = product(health), fill = happy)) +
  geom_mosaic(na.rm = TRUE)


ggplot(data = happy,
       aes(weight = wtssall, x = product(health, sex, degree), fill = happy)) +
  geom_mosaic(na.rm = TRUE)


# here is where a bit more control over the spacing of the bars is helpful:
# set labels manually:
ggplot(data = happy,
       aes(weight = wtssall, x = product(age), fill = happy)) +
  geom_mosaic(na.rm = TRUE, offset = 0) +
  scale_x_productlist("Age", labels=c(17+1:72))


# thin out labels manually:
labels <- c(17+1:72)
labels[labels %% 5 != 0] <- ""
ggplot(data = happy,
       aes(weight = wtssall, x = product(age), fill = happy)) +
  geom_mosaic(na.rm = TRUE, offset = 0) +
  scale_x_productlist("Age", labels=labels)


ggplot(data = happy,
       aes(weight = wtssall, x = product(age), fill = happy,
           conds = product(sex))) +
  geom_mosaic(divider = mosaic("v"), na.rm = TRUE, offset = 0.001) +
  scale_x_productlist("Age", labels=labels)


ggplot(data = happy,
       aes(weight = wtssall, x = product(age), fill = happy)) +
  geom_mosaic(na.rm = TRUE, offset = 0) +
  facet_grid(sex~.) +
  scale_x_productlist("Age", labels=labels)


ggplot(data = happy,
       aes(weight = wtssall, x = product(happy, finrela, health))) +
  geom_mosaic(divider = mosaic("h"))


ggplot(data = happy,
       aes(weight = wtssall, x = product(happy, finrela, health))) +
  geom_mosaic(offset = .005)


# Spine example
ggplot(data = happy,
       aes(weight = wtssall, x = product(health), fill = health)) +
 geom_mosaic() +
 facet_grid(happy~.)


# Residual shading with independence model
ggplot(data = titanic, aes(x = product(Class, Sex))) +
  geom_mosaic(expected = "independence") +
  scale_fill_residual()


# Custom model formula: survival jointly independent of class and sex
ggplot(data = titanic, aes(x = product(Class, Sex, Survived))) +
  geom_mosaic(expected = ~ Class * Sex + Survived) +
  scale_fill_residual()


# The same model with standardized residuals, adjusted for each cell's
# leverage
ggplot(data = titanic, aes(x = product(Class, Sex, Survived))) +
  geom_mosaic(expected = ~ Class * Sex + Survived,
              residuals_type = "rstandard") +
  scale_fill_residual(limits = c(-4, 4))

# } # end of donttest

# A fitted model: linear-by-linear association of hair and eye color, with
# the levels in order from dark to light, which no loglm() formula expresses
dark_light <- as.data.frame(margin.table(HairEyeColor, c("Hair", "Eye")))
dark_light$Eye <- factor(dark_light$Eye, c("Brown", "Hazel", "Green", "Blue"))
linear <- glm(Freq ~ Hair + Eye + as.numeric(Hair):as.numeric(Eye),
              family = poisson, data = dark_light)
ggplot(dark_light, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = linear) +
  scale_fill_residual(limits = c(-4, 4))


# Expected-area mosaic with one point per observation (Friendly, 1995,
# Fig. 6): cell areas show the frequencies expected under independence,
# so cells crowded with points have more observations than expected.
hec <- as.data.frame(HairEyeColor)
ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(aes(fill = Hair), expected = "independence",
              area = "expected", alpha = 0.15, jitter = TRUE, seed = 1995) +
  theme_mosaic() +
  theme(legend.position = "none")


# The same with residual shading
ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected",
              jitter = TRUE, jitter_color = "black", seed = 1995) +
  scale_fill_residual() +
  theme_mosaic()
```
