# Animating IPF: the pressure model in motion

Goal: show iterative proportional fitting (IPF) of a loglinear model as an
expected-area mosaic with jittered observations (Friendly 1995, sec. 3.2):
start from all cells equal, then free one set of partitions at a time and let
that margin balance, until the fitted table is reached. G² (the "energy")
falls at every step.

## Status

- `ipf_steps()` (`R/ipf.R`) and the plotting helpers `ipf_plot()`,
  `ipf_gif()`, `ipf_panels()`, `ipf_trace()` (`R/ipf-plot.R`, 2026-12-05)
  are exported from the package and tested in `tests/ipf.R`. The prototypes
  `dev/ipf.R` and `dev/ipf-animate.R` were removed then. The vignette
  `vignettes/pressure-model.Rmd` shows selected steps and the GIF, which
  `dev/make-ipf-gif.R` pre-renders into `vignettes/fig/ipf-hec.gif`.
- `ipf_steps(table, formula)` runs IPF in R and keeps the fitted table
    after every single-margin step, with G² and X².
    - Margins and their order follow `MASS::loglm()` (generating class,
      lowest order first); variables by name or position.
    - Checked against `loglin()`/`loglm()`: fits agree to ~1e-14; G² and
      the number of cycles are identical for six models on HairEyeColor.
  - `ipf_visible_cycles(steps, tol = 0.01)`: the leading cycles in which G²
    falls by at least `tol` (as a fraction of G²). For `~ (Hair+Eye+Sex)^2`
    that is 2 of 5 cycles; G² goes 475 → 21.8 → 11.8 → 7.6 in cycle 1.
- `R/ipf-plot.R`
  - `ipf_plot()` draws one frame: `geom_mosaic(expected = <table>,
    area = "expected", jitter = TRUE)` with a fixed seed, so each point
    keeps its relative place in its cell.
  - `ipf_gif()` animates the visible cycles step by step, then glides once
    from there to the converged fit. Between steps the fitted tables are
    interpolated linearly; the caption gives the G² of the table drawn.
  - `ipf_panels()` gives static small multiples for print; `ipf_trace()`
    plots G² by step.
- Package changes this needed (in `R/`):
  - `expected` accepts a table of expected frequencies (as
    `vcd::mosaic(expected = )`).
  - `scale_fill_residual(breaks = )` fixes the legend labels, so the
    legend does not jump from frame to frame.

## Rendering: direct frames vs gganimate

The prototype draws each frame itself (`ragg::agg_png()` + `print()`) and
assembles them with `gifski::gifski()`. That is simple and uses every
`geom_mosaic()` feature (axes from the mosaic scales, residual legend,
jitter), but it is outside the ggplot2/gganimate idiom: the frame schedule,
tweening and easing are hand-made.

### Could it be done with gganimate?

gganimate works the other way round. One plot holds the data for *all*
states, with a column naming the state; `transition_states()` builds the
plot once per state and tweens the *built layer data* (positions, colours)
between states with tweenr.

The obstacle: in `geom_mosaic()` the IPF step is not data, it is a layer
*parameter* (`expected = <table>`), fixed for the layer. A state column
cannot select a different expected table, and the geometry is computed in the
stat, before gganimate sees it.

Ways round it:

1. **Precompute, then animate plain geoms.** For each IPF step, take the
   built layer data of the mosaic (`layer_data()` of the tile layer and of
   the points), add `step`, and `rbind`. Then
   ```r
   ggplot(frames) +
     geom_rect(aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax,
                   fill = .residual, group = cell)) +
     geom_point(aes(x, y, group = obs_id)) +
     transition_states(step) + ease_aes("cubic-in-out")
   ```
   - Points need a stable id (`group`) so each one is tweened to itself.
   - Axis labels would not move: the mosaic's axis breaks come from one
     build. They would have to be drawn as `geom_text()` labels whose
     positions are part of the data, so they tween too.
   - Gains: easing, `transition_reveal()` for a growing G² trace,
     `animate(renderer = av_renderer())` for MP4, `anim_save()`.
   - Loses: `geom_mosaic()` as the single source of the drawing; the
     residual legend and outlines would have to be rebuilt.
2. **Let `geom_mosaic()` take the step from the data.** E.g. an aesthetic
   or a `by`-style argument naming a column, with `expected` a data frame
   holding one fitted table per value of that column
   (`as.data.frame()` of each step, `rbind`ed with `step`). The stat would
   then compute one mosaic per step, and gganimate could use
   `transition_states(step)` directly. This is the cleanest in the
   ggplot2 world but changes the stat's contract (several mosaics per
   panel), so it is a bigger design question.
3. **Facets first.** The same mechanism as (2) gives static small multiples
   via `facet_wrap(~ step)` for free, which is what the paper and the
   vignette PDF need anyway. That may be the best first step towards (2).

Worth trying (1) quickly to see how it looks with easing, and deciding on
(2)/(3) before the vignette.

## Open questions

- Tolerance for "visibly changing": 1% of G² per cycle by default.
- Should the final glide (cycles 3–5) be shown at all, or just a cut?
- Larger tables: label crowding in narrow columns (e.g. Sex within Hazel and
  Green); smaller points (`jitter_size`) for big N.
- Timing is in seconds: `ipf_gif(fps = 12, pause = 1.5, move = 1)` gives ~26 s
  (312 frames, 2.9 MB at 672×576); MP4 via `av` would be smaller.
