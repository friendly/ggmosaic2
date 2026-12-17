# Diverging color scale for residuals

Provides a red-white-blue color scale centered at 0 for visualizing
residuals from loglinear models (Pearson residuals by default; see
`residuals_type` in
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)).
Designed for use with
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
when a model is supplied through the layer's `expected` argument or
through
[`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md).

## Usage

``` r
scale_fill_residual(
  ...,
  shading = getOption("ggmosaic2.shading", "graded"),
  low = "darkred",
  mid = "white",
  high = "darkblue",
  midpoint = 0,
  limits = NULL,
  name = ggplot2::waiver()
)

scale_fill_residuals(
  ...,
  shading = getOption("ggmosaic2.shading", "graded"),
  low = "darkred",
  mid = "white",
  high = "darkblue",
  midpoint = 0,
  limits = NULL,
  name = ggplot2::waiver()
)
```

## Arguments

- ...:

  Arguments passed to
  [`ggplot2::continuous_scale()`](https://ggplot2.tidyverse.org/reference/continuous_scale.html),
  or to
  [`ggplot2::scale_fill_gradient2()`](https://ggplot2.tidyverse.org/reference/scale_gradient.html)
  for `shading = "gradient"`, e.g. `breaks`, `labels`, `guide` or
  `na.value`.

- shading:

  How residuals are turned into colors: `"graded"` (the default),
  `"friendly"`, `"gradient"`, or a function. See *Shading schemes*. The
  default can be changed for a session with, e.g.,
  `options(ggmosaic2.shading = "friendly")`.

- low, mid, high:

  Colors for negative, zero and positive residuals in the `"gradient"`
  scheme (default: `"darkred"`, `"white"` and `"darkblue"`). Giving any
  of these, or `midpoint`, selects that scheme.

- midpoint:

  Center point of the `"gradient"` scheme (default: 0).

- limits:

  Range of residuals with colors of their own. Values beyond supplied
  limits receive the corresponding endpoint color.

- name:

  Legend title. By default it names the kind of residuals shown, from
  the mosaic layers' `residuals_type`: "Pearson Residual", "Deviance
  Residual" or "Standardized Residual" (or "Residual" if layers differ).

## Value

A `ggplot2` fill scale that can be added to a plot.

## Details

The default legend always labels -4, 0, and 4, and, where there is room,
-2 and 2, and -8 and 8 when there are residuals beyond them (but only
-4, 0, and 4 for the `"gradient"` scheme). It also labels supplied
limits and the observed minimum and maximum when those differ from the
limits. The legend extends to every labeled value, with solid endpoint
color beyond supplied limits. Its colors are those seen in the cells,
which are paler than the scale's own colors when the tiles are partly
transparent, as they are by default (`alpha = 0.8`). When the
contributing mosaic cells have outlines, positive residuals have a solid
dark blue outline, negative residuals have a dashed dark red outline,
and an unoutlined midpoint band (white by default) separates them at
zero. Setting `color = NA` on every contributing mosaic layer removes
these outlines from both the cells and the legend. Black ticks are drawn
outside the color bar, which stretches with the mosaic panel. Nearby
vertical labels are separated, and a thin elbow connects each displaced
label to its exact tick. The neighboring label uses a longer straight
tick so nearby text shares a common alignment. Automatically generated
numeric labels are rounded to one decimal place. Numeric `breaks`
(passed through `...`) replace these labeled values, and the legend then
spans exactly those breaks, whatever the data; this keeps the legend
fixed across plots or animation frames, e.g.
`scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4))`.
The legend can be hidden normally with
`theme(legend.position = "none")`.

## Shading schemes

- `"graded"`:

  Colors are fixed at residuals of 0, \\\pm\\1, 2, 4 and 8, and change
  smoothly between them: almost white up to 1, clearly tinted at 2, a
  full color at 4, and darker up to 8.

- `"friendly"`:

  Flat colors with cuts at 2 and 4, as in
  [`vcd::shading_Friendly()`](https://rdrr.io/pkg/vcd/man/shadings.html):
  white, light and full.

- `"gradient"`:

  An even gradient from `low` through `mid` to `high`, which reaches the
  end colors at the largest absolute residual, or at `limits`. This was
  the only scheme up to version 0.6.0.

- a function:

  It is given a vector of residuals and returns a color for each.
  Functions from vcd that need only the residuals, such as
  [`vcd::shading_Friendly`](https://rdrr.io/pkg/vcd/man/shadings.html),
  can be used; only their fill colors are taken.
  [`vcd::shading_hcl()`](https://rdrr.io/pkg/vcd/man/shadings.html) and
  [`vcd::shading_max()`](https://rdrr.io/pkg/vcd/man/shadings.html) need
  the whole table, and cannot be used.

Except in the `"gradient"` scheme, a color always means the same
residual, whatever the data, so plots can be compared without setting
`limits`. With `limits = c(-4, 4)`, the `"graded"` colors do not go
darker beyond 4.

## Author

Gavin Klorfine, Michael Friendly

## Examples

``` r
data(titanic)

# Independence model with residual shading
p <- ggplot(data = titanic, aes(x = product(Class, Sex))) +
  geom_mosaic(expected = "independence")
p + scale_fill_residual()


# Flat colors, with cuts at 2 and 4
p + scale_fill_residual(shading = "friendly")


# An even gradient between colors of your own
p + scale_fill_residual(low = "red", high = "blue")


# A function: only the sign, for residuals beyond 2
p + scale_fill_residual(
  shading = function(r) ifelse(abs(r) < 2, "white", ifelse(r < 0, "tomato", "skyblue"))
)


# No darker shades beyond 4
ggplot(data = titanic, aes(x = product(Class, Sex, Survived))) +
  geom_mosaic(expected = ~ Class * Sex + Survived) +
  scale_fill_residual(limits = c(-4, 4))
```
