# Animate a mosaic over a variable

Draws a mosaic plot once for each level of a variable (the *states*) and
animates the changes between them, as an animated GIF, an MP4 video, or
a list of frames. Between two states the cell frequencies are
interpolated, so every frame is itself an exact mosaic: tiles stay
nested, residual shading and the axis labels change with the cells, and
jittered points (`geom_mosaic(jitter = TRUE)`,
[`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md))
stay in place, only appearing or disappearing as the counts change.

## Usage

``` r
mosaic_animate(
  plot,
  by,
  states = NULL,
  file = NULL,
  fps = 8,
  pause = 1.5,
  move = 1,
  ease = TRUE,
  label = NULL,
  width = 7,
  height = 6,
  res = 96,
  progress = interactive()
)
```

## Arguments

- plot:

  A ggplot with mosaic layers
  ([`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  [`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md),
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)),
  drawn from the plot's own data. Layers with their own `data` are not
  supported.

- by:

  The variable whose levels are the states: a column of the plot's data,
  unquoted (`by = Dept`) or as a string. It should not also be a mosaic
  variable.

- states:

  The levels of `by` to show, in the order shown. The default is all
  levels, in level order. Moves go between consecutive states, so
  leaving some out glides over them.

- file:

  The file to write: a name ending in `.gif` (needs the gifski package)
  or `.mp4` (needs the av package). `NULL` (the default) returns the
  frames instead, as a list of ggplots: printed in turn, for example in
  a knitr chunk with `fig.show = "animate"`, they give the animation.

- fps:

  Frames per second.

- pause, move:

  Timing in seconds: each state is held for `pause` (three times as long
  for the first and the last), and each move from one state to the next
  takes `move`.

- ease:

  If `TRUE` (the default), each move starts and ends slowly (smoothstep
  easing); `FALSE` moves at constant speed.

- label:

  The subtitle of each frame. `NULL` (the default) gives the state, e.g.
  "Dept: A", and the move, "Dept: A → B"; `FALSE` gives none (the plot's
  own subtitle is kept). Or a function of `from`, `to` (the two states,
  as character) and `t` (the fraction of the move, 0 when holding a
  state) returning the subtitle.

- width, height, res:

  Frame size in inches, and resolution in pixels per inch, for `file`.

- progress:

  Show a progress bar while drawing the frames for `file`?

## Value

With `file`, the file name, invisibly; otherwise the list of frames.

## Details

The frequencies are taken from the plot's data and its `weight` mapping
(each row counts once without one), summed over the mosaic variables and
`by`. Between states `a` and `b`, a fraction `t` of the way, each cell
has frequency \\(1 - t) n_a + t n_b\\. Cells that are empty in one state
are kept, with frequency 0, so the cells are the same in every frame.

A model in `expected` (a formula or shortcut) is fitted to each frame's
frequencies. A table of expected frequencies with a dimension named like
`by` is interpolated the same way (only its slice for the frame is
used), so a sequence of fitted tables, such as the steps of
[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md),
can be animated with the observed data repeated for each step. A table
without a `by` dimension is used as it is in every frame.

Mosaic variables should be columns or simple functions of columns (such
as `factor(cyl)`) that give the same categories from the summed
frequencies. With residual shading and no fill scale of the plot's own,
a residual scale with fixed limits and breaks (`-4` to `4`) is added, so
the legend does not change from frame to frame.

The same states can be shown side by side with `facet_wrap(~ by)`.

## See also

[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`ipf_gif()`](https://friendly.github.io/ggmosaic2/reference/ipf_plot.md)
for the animation of iterative proportional fitting.

## Examples

``` r
ucb <- as.data.frame(UCBAdmissions)
p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected",
              jitter = TRUE, seed = 1) +
  theme_mosaic()

# the frames: one plot per frame
frames <- mosaic_animate(p, by = Dept, fps = 4)
length(frames)
#> [1] 80
frames[[1]]                   # Dept A

frames[[length(frames) %/% 2]] # on the way


# \donttest{
if (requireNamespace("gifski", quietly = TRUE)) {
  gif <- mosaic_animate(p, by = Dept, file = tempfile(fileext = ".gif"))
}
# }
```
