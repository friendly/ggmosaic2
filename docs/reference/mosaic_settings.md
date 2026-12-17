# Settings for mosaic plot layers

Set the divider, gap size, and model used to calculate expected
frequencies for mosaic layers in a plot. A value set directly in a layer
takes priority.

## Usage

``` r
mosaic_settings(divider, offset, expected, area, residuals_type)
```

## Arguments

- divider:

  A divider function, a character vector naming divider functions, or a
  list of divider functions.

- offset:

  A single non-negative number giving the gap at the deepest split. Gaps
  increase by a factor of 1.5 toward the outermost split.

- expected:

  The log-linear model used to calculate expected frequencies and
  Pearson residuals. Supply a formula (read as by
  [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html): variables
  by name or by position, see
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)),
  one of `"independence"`, `"saturated"`, `"conditional"`, or `"equal"`,
  a fitted model (from [`glm()`](https://rdrr.io/r/stats/glm.html),
  [`gnm::gnm()`](https://rdrr.io/pkg/gnm/man/gnm.html) or
  [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html)), or a
  table of expected frequencies. The conditional model requires one or
  more variables mapped to `conds`. Supply `NULL` to turn off model
  fitting, including a model set by an earlier call to
  `mosaic_settings()`.

- area:

  Which frequencies determine the cell areas: `"observed"` or
  `"expected"` (the frequencies fitted by the `expected` model, which
  must then be set as well).

- residuals_type:

  The residuals for shading and labels: `"pearson"`, `"deviance"` or
  `"rstandard"` (see
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)).

## Value

An object of class `"ggmosaic_settings"` that can be added to a ggplot
with `+`.

## Details

A layer inherits a setting only when its corresponding argument is
omitted. Settings are resolved in this order: an explicitly supplied
layer argument (including `expected = NULL`), the plot's
`mosaic_settings()` value, and the layer default
([`mosaic()`](https://friendly.github.io/ggmosaic2/reference/mosaic.md),
`0.01`, `NULL`, `"observed"`, or `"pearson"`).

All the settings except `residuals_type` are inherited by
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`stat_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
[`stat_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md),
and
[`stat_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md).
Setting `expected` and `area` here is the simplest way to keep the
tiles, labels, and jittered points of an expected-area mosaic in the
same cells. `residuals_type` is inherited by
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`stat_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)
and
[`stat_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
(points do not use residuals).

The position of `mosaic_settings()` among the layers in a plot has no
effect. If it is added more than once, the last supplied value for each
setting is used; omitted arguments do not change earlier settings.
Settings are local to the plot and do not change package or session
defaults. They share configuration, not computations or fitted model
objects, between layers.

## See also

[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`stat_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
[`stat_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md),
[`stat_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md),
[`mosaic()`](https://friendly.github.io/ggmosaic2/reference/mosaic.md),
and
[`ddecker()`](https://friendly.github.io/ggmosaic2/reference/ddecker.md)

## Author

Gavin Klorfine

## Examples

``` r
data(titanic)

ggplot(titanic, aes(x = product(Class, Sex))) +
  mosaic_settings(
    expected = "independence",
    divider = c("vspine", "hspine"),
    offset = 0.005
  ) +
  geom_mosaic() +
  geom_mosaic_text(display_values = "residual") +
  scale_fill_residual() +
  theme_mosaic()


# An explicit layer argument overrides the plot setting. Here NULL turns
# model fitting off for the mosaic layer.
ggplot(titanic, aes(x = product(Class, Sex), fill = Survived)) +
  mosaic_settings(expected = "independence") +
  geom_mosaic(expected = NULL)


# Expected-area mosaic: tiles and points share the model and the layout
hec <- as.data.frame(HairEyeColor)
ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  mosaic_settings(expected = "independence", area = "expected") +
  geom_mosaic(aes(fill = Hair), alpha = 0.2, color = NA) +
  geom_mosaic_jitter(aes(color = Hair, shape = Hair), seed = 1995) +
  theme_mosaic()

```
