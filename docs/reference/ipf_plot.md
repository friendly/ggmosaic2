# Draw and animate the steps of iterative proportional fitting

These functions draw the result of
[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
as expected-area mosaics: each tile has the area its fitted frequency
gives it, is shaded by its Pearson residual, and holds one jittered
point per observation. This is the "pressure" model of Friendly (1995):
where the points are crowded, the fit gives the cell too little room,
and each IPF step moves one set of partitions so that its margin comes
to balance.

## Usage

``` r
ipf_plot(
  steps,
  step = NULL,
  mapping = NULL,
  ...,
  limits = c(-4, 4),
  breaks = c(-4, -2, 0, 2, 4),
  seed = 1995,
  title = NULL,
  subtitle = NULL,
  base_size = 12
)

ipf_gif(
  steps,
  file,
  mapping = NULL,
  ...,
  fps = 8,
  pause = 1.5,
  move = 1,
  tol = 0.01,
  width = 7,
  height = 6,
  res = 96,
  progress = interactive()
)

ipf_panels(steps, at = NULL, mapping = NULL, ..., ncol = 3, base_size = 9)

ipf_trace(steps, tol = 0.01, base_size = 12)

# S3 method for class 'ipf_steps'
plot(x, type = c("mosaic", "panels", "trace"), ...)
```

## Arguments

- steps:

  The result of
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md).

- step:

  The step to draw: 0 is the start (all cells equal), and the last step,
  the default, is the converged fit. Steps are numbered as in the `step`
  column of `steps$steps`.

- mapping:

  The mosaic variables, as an
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html) mapping
  such as `aes(x = product(Sex, Hair, Eye))`; `conds` can be used too.
  Only the table's variables can appear, and a `weight` is added. The
  default is
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  of all the table's variables in reverse order, so the first variable
  gives the columns, the second the rows, and so on. A mapping that
  leaves out some variables shows the fit summed over them.

- ...:

  Other arguments to
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  for example `jitter_color`, `jitter_size`, `jitter_alpha`,
  `jitter_shape`, `jitter_fill`, `jitter_stroke`, `offset` or
  `jitter = FALSE`. Unlike in
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  `jitter = TRUE` and `jitter_size = 1.2` by default. `expected` and
  `area` are set by these functions.

- limits, breaks:

  Limits and breaks of the residual fill scale (see
  [`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)).
  They are fixed, so that a color means the same residual in every step;
  residuals beyond the limits get the end color.

- seed:

  Seed for the jittered points. It is the same for every step, so each
  observation keeps its relative place in its cell and the points move
  with the partitions.

- title, subtitle:

  Plot title and subtitle. By default the title names the margins
  fitted, and the subtitle the step with its G².

- base_size:

  Base font size, for
  [`theme_mosaic()`](https://friendly.github.io/ggmosaic2/reference/theme_mosaic.md).

- file:

  Path of the GIF file to write.

- fps:

  Frames per second.

- pause, move:

  Timing in seconds: each step shown is held for `pause` (three times as
  long for the start and the final fit), and the move from one step to
  the next takes `move` (twice as long for the final glide over the
  remaining cycles).

- tol:

  The animation shows step by step the leading cycles in which G² falls
  by at least this fraction, then glides to the converged fit. In
  `ipf_trace()`, the later steps are drawn faded.

- width, height, res:

  Frame size in inches, and resolution in pixels per inch.

- progress:

  Show a progress bar while drawing the frames?

- at:

  The steps to draw. The default is the start, each step of the first
  cycle, and the converged fit.

- ncol:

  Number of columns of panels.

- x:

  The result of
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md).

- type:

  Which view [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  draws: `"mosaic"` (the default) a single step with `ipf_plot()`,
  `"panels"` several steps with `ipf_panels()`, or `"trace"` G² by step
  with `ipf_trace()`. Other arguments in `...`, such as `step`, `at` or
  `mapping`, go to that function. For an animation, use `ipf_gif()`.

## Value

`ipf_plot()` and `ipf_trace()` return a ggplot; `ipf_panels()` a
patchwork; `ipf_gif()` the file name, invisibly.
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws its view
and returns it invisibly.

## Details

- `ipf_plot()` draws one step.

- `ipf_gif()` writes an animated GIF: the steps of the cycles in which
  G² visibly falls, one after another with the fitted tables
  interpolated between them, then one glide to the converged fit.

- `ipf_panels()` draws several steps side by side, a static version of
  the animation for print.

- `ipf_trace()` plots G² against the step, the "energy" of the fit.

- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) on the result
  of
  [`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
  draws any of the static views, chosen by `type`: by default the
  converged fit, as `ipf_plot()` does.

### Using your own data

Two calls do it:
[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
for the fit, then one of these to draw it.

    steps <- ipf_steps(mydata, ~ A*B + C)
    ipf_plot(steps)                 # the converged fit
    ipf_panels(steps)               # selected steps
    ipf_gif(steps, "ipf.gif")       # the animation

`mydata` can be a table, a data frame of counts, or a data frame with
one row per observation; see
[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md).
A data frame should have only the variables of the table (and the
counts), so select those first. Factor levels give the order of the
categories; unused levels become empty categories.

What makes a good picture:

- **Size of the table.** Each step draws every cell of the table. Up to
  about 32 cells (e.g. 4 x 4 x 2) read well. With four variables, such
  as [Titanic](https://rdrr.io/r/datasets/Titanic.html), the labels
  crowd; map only some of the variables (`mapping`, which shows the fit
  summed over the others) or split the plot with `conds`.

- **Number of observations.** There is one point per observation. A few
  hundred to a few thousand work: for
  [UCBAdmissions](https://rdrr.io/r/datasets/UCBAdmissions.html) (4526)
  use smaller, paler points (`jitter_size = 0.3, jitter_alpha = 0.3`).
  With tens of thousands the points fill the tiles; leave them out
  (`jitter = FALSE`), which still shows the areas moving.

- **Zero cells.** Cells with no observations are fine. A zero in a
  fitted margin (no children in the Titanic crew) gives fitted zeros:
  empty tiles, with no residual.

- **Long labels.** Category names must fit in the narrowest column or
  row; abbreviate them in the data first (e.g. `"M"`, `"F"`).

- **Choice of model.** Models with a closed-form fit, such as mutual
  independence (`~ A + B + C`) or joint independence (`~ A*B + C`),
  reach the fit in the first cycle, one step per margin: the clearest
  view of what each margin does. Other models, such as
  `~ (A + B + C)^2`, need several cycles, though G² usually falls little
  after the first two.

- **Time and file size.** `ipf_gif()` draws each distinct frame once,
  and the time and size grow with the number of frames. Each cycle shown
  step by step adds about `fps * (pause + move)` frames per margin. As a
  guide, at `res = 80` and 6.5 x 5.5 inches, a two-way independence
  model takes 100 frames (4 seconds, 0.5 MB); `~ (Hair + Eye + Sex)^2`
  for [HairEyeColor](https://rdrr.io/r/datasets/HairEyeColor.html) 208
  frames (16 seconds, 1.7 MB); and all two-way margins of
  [Titanic](https://rdrr.io/r/datasets/Titanic.html), six margins over
  four cycles, 568 frames (65 seconds, 8.5 MB). For a model with many
  margins, raise `tol` to show fewer cycles one step at a time
  (`tol = 0.1` gives two cycles for Titanic, 328 frames) or shorten
  `pause` and `move`; lower `fps`, `res` or the size for a smaller file.
  Try `ipf_panels()` and `ipf_trace()` first: they are quick, and show
  which steps the animation will include.

## References

Friendly, M. (1995). Conceptual and visual models for categorical data.
*The American Statistician*, 49(2), 153–160.
[doi:10.1080/00031305.1995.10476134](https://doi.org/10.1080/00031305.1995.10476134)

## See also

[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md),
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md)

## Examples

``` r
steps <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)

# The start, after the first step, and the converged fit
ipf_plot(steps, step = 0)

ipf_plot(steps, step = 1)

ipf_plot(steps)


# Only Hair and Eye, summed over Sex; different point settings
ipf_plot(steps, step = 1, mapping = aes(x = product(Hair, Eye)),
         jitter_size = 0.8, jitter_alpha = 0.6)


# G2 by step
ipf_trace(steps)


# The same views with plot()
plot(steps)                       # the converged fit

plot(steps, step = 1)             # a step

plot(steps, type = "trace")


# \donttest{
if (requireNamespace("patchwork", quietly = TRUE)) {
  ipf_panels(steps)
}


# Mutual independence: one cycle reaches the fit
if (requireNamespace("gifski", quietly = TRUE)) {
  gif <- ipf_gif(ipf_steps(HairEyeColor, ~ Hair + Eye + Sex),
                 tempfile(fileext = ".gif"), res = 60)
}
# }
```
