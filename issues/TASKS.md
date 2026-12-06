# ggmosaic2 — development tasks

Broken out from the cross-package working list in `C:\Dropbox\R\TASKS-all.md` (2026-07-30).
Update here as items are finished; sync back to the main list only if it's useful to see
ggmosaic2 status at a glance.

Scanned `issues/` (25 files — no `dev/` or `extra/` folder here) on 2026-07-30, cross-checked
against `R/`, `NEWS.md`, and `man/`. Unlike most other packages reviewed, almost everything
documented here is already shipped — this folder reads more like a development log than a
backlog. Gavin Klorfine (collaborator/author) is now working on a separate `GK-work` branch (not
yet merged to `master`), with his own open list in `issues/GK-ideas.md` there.

As these items are resolved, check them off as [X].

## Pick up here (as of 2026-12-05, evening)

State: `master` at 9ba5220 + pkgdown commit, version 0.6.0, all pushed. `R CMD check` 0/0/0, all
tests pass. The 0.6.0 work (expected-area mosaics, jitter, `ipf_steps()`, `ipf_plot()` family,
`plot()` method, pressure-model vignette) is done; what remains is polish, under
"Expected-area mosaics ... / Next" below.

On another machine:

1. Dropbox and git together: check for "conflicted copy" files in `.git/` before trusting
   `git status`; then `git pull` (expect pkgdown "Update pkgdown site (GHA)" commits).
2. Reinstall the package there (`R CMD INSTALL .` or `devtools::install()`, *with* docs) so
   `?ipf_plot` and `plot(<ipf_steps>)` exist; `ipf_gif()` needs gifski (ragg optional),
   `ipf_panels()` needs patchwork.
3. Close the pressure-model vignette in RStudio on the other machine first: an unsaved buffer
   there will overwrite edits when saved.

Decided (2026-12-05): no gganimate. Instead `mosaic_animate(plot, by = <variable>)`, animating
any mosaic over a variable; now in the package (`R/mosaic-animate.R`, tests in
`tests/mosaic-animate.R`, examples in `dev/mosaic-animate-demo.R`). See "mosaic_animate()" below.

Before release: `R CMD check --as-cran`, review the vignette text, and decide whether the
per-frame-delay GIF (magick) is worth it (the GIF is not in the tarball, 2.3 MB).

## Resolved / shipped

Verified against current `R/` source, not just the docs' own claims.

- [X] Loglinear model residual shading — the core feature motivating this fork. `expected`
  parameter on `geom_mosaic()`/`stat_mosaic()`, with `"independence"`/`"saturated"`/`"conditional"`
  shortcuts or a custom formula, Pearson residuals via `scale_fill_residual()`. Confirmed in
  `R/loglinear.R`, `R/scale-residual.R`, `R/calculate.R`.
  Docs: `PULL_REQUEST.md`, `README.md`, `loglinear-residual-shading-plan.md`,
  `implementation-summary.md`
  
- [X] `display_values`/`format_digits` on `geom_mosaic_text()` — show observed/expected/residual
  values in cells instead of just labels. Confirmed in `R/geom-mosaic-text.R`.
  Doc: `display-values-feature.md`
  
- [X] Text-aesthetics fix — `fontface`/`family`/`angle`/`hjust`/`vjust`/`lineheight` are now real
  controllable aesthetics on `geom_mosaic_text()` instead of hardcoded. Confirmed in
  `R/geom-mosaic-text.R` (`default_aes`, values pulled from data not literals).
  Doc: `text-aesthetics-fix.md`
  
- [X] ggplot2 4.0+ compatibility — `make_title()` signature fix in `R/scale-product.R`, namespace
  qualification (`ggmosaic::mosaic()`/`ggmosaic::ddecker()`) to avoid `vcd::mosaic()` collision,
  array-dimension handling fix in `R/divide.R`. Confirmed in source; `check-fixes.md` itself
  states `devtools::check()` passes clean.
  
- [X] `%>%` → `|>` and `unite_()` → `unite()` migration — confirmed zero remaining `%>%` or
  `unite_(` in `R/`.
  Doc: `shading-tests.md` (the `%>%` bug report), `check-fixes.md` (notes the `unite_()` item)
- [X] Loglinear-models and frequency-table-forms vignettes — both exist in `vignettes/` and are
  referenced from `NEWS.md` 0.4.1.
  Docs: `vignette-summary.md`, `loglin-vignette-additions.md`

- [X] Fixed issue [#82](https://github.com/haleyjeppson/ggmosaic/issues/82) from `haleyjeppson/ggmosaic`, where one couldn't use ggmosaic code without importing it into the current namespace.

## Open / not yet done

- [X] `loglinear-residual-shading-plan.md`'s `residuals_type` option
  (`c("pearson", "deviance", "rstandard")`, matching `vcdExtra::mosaic.glm()`). Done
  2026-12-06: in `geom_mosaic()`, `geom_mosaic_text()`, their stats and `mosaic_settings()`;
  "rstandard" is `rstandard()` of the Poisson GLM (deviance-based, as in vcdExtra) and errors
  with a table as `expected`; the legend title names the type. Tests in
  `tests/residuals-type.R`.
- [ ] Convenience functions from vcdExtra for specifying and fitting loglinear models (e.g.
  `joint()`, `conditional()`, `mutual()`, `saturated()`, `loglin2formula()`): which would help
  here, for `expected` and `ipf_steps()`?
  
- [X] Deprecation warnings noted in `check-fixes.md`'s "Future Enhancements": `continuous_scale()`
  `scale_name`/`trans` args in `R/scale-product.R` (should be `transform`). Confirmed fixed: both
  `scale_x_productlist()`/`scale_y_productlist()` now pass `transform = transform` with no
  `scale_name`/`trans` left, as part of the ggplot2 4.0 migration.
  
- [X] No formal test suite (`tests/testthat/`) — `check-fixes.md` explicitly recommends adding
  tests for `divide_once()` edge cases, namespace conflicts, and ggplot2 version compatibility;
  none exist yet, only the manual scripts in `issues/`. Low priority.
  
- [ ] Consider a `Conflicts`-style note in `DESCRIPTION` documenting the `vcd::mosaic()` /
  `ggmosaic::mosaic()` name collision (`check-fixes.md` recommendation).
  
- [ ] `vignette-outline-extended-topics.md` — a wishlist of 8 additional vignette topics
  (statistical testing, model diagnostics, real-world applications, etc.); none written yet beyond
  the outline itself.
  
- [X] From Gavin's `issues/GK-ideas.md` on the `GK-work` branch (not yet merged):
  - [X] `rot_labels` argument for `R/theme-mosaic.R`
  - [X] `.gitignore` the knitted `.html` files under `issues/` (several present:
    `implementation-summary.html`, `loglinear-models-quick-reference.html`,
    `vignette-outline-extended-topics.html`)
  - [ ] `CLAUDE.md`/`AGENTS.md` for the repo (Gavin's note: write by hand rather than `/init`,
    or use `/init`'s output as a starting point)
  - [X] New package logo — already done (checked off on his list)

- [X] Revise the `README.Rmd` file. 
  - [X] Add appropriate badges
  - [X] Add dynamic version number and pkgdown build date
  - [X] The main example, HairEyeColor should start with just a basic display, default shading
  - [X] Illustrate point density, use of `geom_mosaic_jitter()`
  - [X] Edit or delete the out of date section "Version compatibility issues with ggplot2"
  - [X] Show an example using the `fill = ` aesthetic, which was the only shading in original `ggmosiac`
  
- [X] Edit package citation -- Keep original Jeppson & Hoffman _R Journal_ citation

- [X] Elide or remove the stale `R/ggmosaic_app/R`. No idea it this works
  Checked 2026-09-03: confirmed broken — `system.file("shiny", example, package = "ggmosaic")`
  in `R/ggmosaic_app.R` still references the old package name instead of `"ggmosaic2"`, so it
  can't find its Shiny app directory. Also confirmed identical in the upstream
  `haleyjeppson/ggmosaic` repo (same `R/ggmosaic_app.R`, same `inst/shiny/{models,mosaics}`),
  so this was carried over verbatim by the fork rather than introduced here.
  Resolved 2026-09-03: rather than delete, marked `ggmosaic_app()` deprecated (`.Deprecated()`
  warning at call time, roxygen note explaining it's inherited from `ggmosaic` and unmaintained,
  `@keywords internal`) and kept `R/ggmosaic_app.R`, `man/ggmosaic_app.Rd`, `inst/shiny/`, and
  `inst/plotly-shiny/` in place for the historical record, per the user's call — it stays
  exported but broken/unfixed, with `_pkgdown.yml`'s "Templates & apps" section noting the
  deprecation.

- [ ] Cleanup `issues/`: Many are historical & solved-- perhaps move to a `done/ subfolder.
  - [ ] Going forward, should we do this as formal issues in the GH repo, so progress is visible to others?
  
  GK: Created `issues/solved/` subfolder. I think using formal issues is a good idea.

## Expected-area mosaics, the pressure model, and IPF animation (2026-12-04)

Motivated by Friendly (1995), "Conceptual and visual models for categorical data"
(`https://friendly.github.io/papers/amstat95.pdf`) and the notes in `dev/pressure-model.md`.
Version bumped to 0.5.1.9100, then released as 0.6.0 (2026-12-05). All merged to `master` on
2026-12-04 and 2026-12-05.

- [X] Expected-area mosaics: `area = c("observed", "expected")` on all six mosaic layer
  constructors and in `mosaic_settings()`; counts and residuals stay observed.
- [X] `geom_mosaic(jitter = TRUE)`: one point per observation in each cell, from the same
  computation as the tiles. Options `jitter_shape` (default: shape by first `product()`
  variable, mainly filled symbols 15–18, 1, 2, 5, 13, ...), `jitter_colour` (alias `jitter_color`), `jitter_size`
  (default 1.5), `jitter_alpha` (default 1), `seed`.
- [X] `expected` formulas read as by `MASS::loglm()`/`vcd::mosaic()`: by name or position
  (`~ 1` is the first variable, not an intercept); new `"equal"` shortcut for equal
  probabilities.
- [X] `expected` can be a table of expected frequencies (e.g. `fitted(loglm(...))` or an IPF
  step), matched by dimension name; other dimensions summed over.
- [X] `scale_fill_residual(breaks = )` fixes the legend labels (needed for animation frames).
- [X] Fixes: residual outline colours no longer trip the colour scale; a residual fill scale is
  added automatically when `expected` is set and no fill scale is given.
- [X] Documented the `alpha` (tiles only), `colour`, `linetype`, `linewidth` aesthetics of
  `geom_mosaic()`.
- [X] New exported `ipf_steps()` (`R/ipf.R`): IPF keeping every single-margin step; matches
  `loglin()`/`loglm()`. Tests in `tests/ipf.R`, `tests/expected-area.R`.
- [X] New vignette `vignettes/pressure-model.Rmd`, "Visualizing loglinear models: the pressure
  model" (replaces the draft `dev/expected-area-gallery.Rmd`), with selected IPF steps and the
  animation. The GIF (`vignettes/fig/ipf-hec.gif`, 1.5 MB at `fps = 8`) is made by
  `dev/make-ipf-gif.R`; it is in `.Rbuildignore`, used directly by pkgdown, and linked from
  GitHub `master` in other builds (the tarball is 2.3 MB, measured 2026-12-05).
- [X] Vignette section "The idea: pressure and energy", following Friendly (1995, sec. 2.2): a
  ggplot2 redrawing of the paper's Fig. 2 (71 red-haired people at ambient pressure and
  compressed to height p = 0.12; pressure ↔ observation density, energy −log p ↔ −log
  likelihood), and a subsection "Fitting = minimum energy, subject to constraints" (movable
  partitions, df, G²/2 as the extra energy). The equal-probability example now gives
  G² = 165.6 on 3 df.
- [X] Citations from the authoritative bib files (`C:\Dropbox\localtexmf\bibtex\bib`: `vita.bib`,
  `graphics.bib`, `statistics.bib`): `Friendly:95`, `Friendly:97` (published 1998, *Visualization
  of Categorical Data*, pp. 17–35) and `Sall:91b` added to `vignettes/vcd.bib`; the vignette
  uses pandoc citations with `apa.csl`. DOI added to the `geom_mosaic()` and `ipf_steps()`
  references.
- [X] `NEWS.md`: the heading must carry a version number (pkgdown drops NEWS sections without
  one); now `## Version 0.6.0`. Update it when the version changes.
- [X] Prototype animation helpers `ipf_plot()`, `ipf_gif()` (timed in seconds: `pause`, `move`,
  `fps`), `ipf_panels()`, `ipf_trace()`. Animation stops step-by-step once a cycle lowers G² by
  < 1% (`ipf_visible_cycles()`), then glides to the converged fit. Moved into the package on
  2026-12-05 (see below); `dev/ipf-animate.R` and `dev/ipf.R` removed.

### Pre-release review (2026-12-04)

- [X] `ipf_steps()`: X2 was `NaN` once a zero observed margin was fitted (0/0 in cells fitted as
  0); now summed over cells with a positive fit. Test added in `tests/ipf.R`. (`loglm()`'s own
  `pearson` is `NaN` in that case.)
- [X] MASS moved from Suggests to Imports (`importFrom(MASS, loglm)` via `ipf_steps()`), so
  `tests/ipf.R` and `tests/expected-area.R` can call `MASS::loglm()` without a guard.
- [X] `jitter_color = "fill"` default made points nearly invisible in cells with residual ≈ 0;
  the default is now `"black"` (2026-12-05).
- [X] `ipf_steps()` inputs: data frames in frequency form (counts from the formula's response,
  else `Freq`) or case form (`ipf_table()`, via `xtabs()`); a formula response is otherwise
  ignored; bad variable numbers give an error naming `formula` and suggesting `list()`
  (`number_model_variables(context = "ipf")`). Tests in `tests/ipf.R`.
- [X] Prefix regex stripped `x__` before `x__fill__` (`x__fill__Hair` -> `fill__Hair`), in both
  `expected_from_table()` and the old-style path of `build_model_formula()` (direct `prodcalc()`
  calls only). Now one helper, `strip_mosaic_prefix()`, longest prefixes first; tested.
- [X] Document that `jitter = TRUE` rounds point counts per cell for non-integer weights
  (`@param jitter` of `geom_mosaic()`).
- [X] `geom_mosaic_jitter()` handled non-integer counts differently: `runif(d$.n)` truncated
  (2.7 -> 2 points) and cells with `.n < 1` got none (`R/stat-mosaic-jitter.R`). It now rounds,
  as `geom_mosaic(jitter = TRUE)` does; documented in its details. Test in
  `tests/expected-area.R`.
- [X] Release: version 0.6.0, DESCRIPTION `Date: 2026-12-05`, NEWS heading `## Version 0.6.0` (2026-12-05).
- [X] Renamed `R/*.r` to `R/*.R` (geom-mosaic, margin, stat-mosaic, stat-mosaic-jitter), 2026-12-05.
- [X] Fixes to the expected-area/IPF commits (Gavin, `issues/expected-area-ipf-fixes.md`): the six
  design decisions listed there are confirmed (2026-12-05), including `.` = all main effects and
  label boxes over fixed-fill tiles taking the drawn tile colour.
- [X] `pressure-model.Rmd`: the sentence saying jittered points "differ between two calls of
  `geom_mosaic()`" now says they follow `set.seed()` and differ only if random numbers are drawn
  between the calls (2026-12-05).
- [X] Package size: Gavin's notes gave 5.0 MB, but `R CMD build` on 2026-12-05 gives 2.29 MB. The
  largest file is `inst/doc/introducing-ggmosaic2.html` (1.35 MB); the GIF is not in the tarball.
- [X] Pressure-model vignette: Sex relabeled `M`/`F` (`HEC` table) so the labels fit in narrow
  columns; "Comparison with vcd" uses `gp = vcd::shading_Friendly`, with a note that vcd shades
  in steps where `scale_fill_residual()` is continuous (2026-12-05).
- [X] American spelling in all docs, vignettes and NEWS (color, colored, labeled);
  `geom_mosaic(jitter_color =)` added as an alias for `jitter_colour` (it used to warn
  "Duplicated aesthetics"); the `ipf_*()` functions accept either spelling (2026-12-05).

### Next

- [X] Moved the `ipf_*()` helpers into the package (`R/ipf-plot.R`, 2026-12-05): `ipf_plot(steps,
  step, mapping, ...)`, `ipf_gif(steps, file, mapping, ...)`, `ipf_panels()`, `ipf_trace()`, one
  help page with a "Using your own data" section in Details. Default mapping is `product()` of all
  variables; `...` goes to `geom_mosaic()`; default `fps = 8`. gifski and ragg in Suggests.
  `ipf_steps()` on a data frame now keeps only the model's variables, as `loglm()` does.
- [X] Re-rendered `vignettes/fig/ipf-hec.gif` with `M`/`F` labels at `fps = 8` (1.5 MB).
- [X] `examples/HEC-animation.R`: GIFs for `~ (Hair + Eye + Sex)^2` and mutual independence
  (`examples/*.gif` git-ignored).
- [X] `plot()` method for `ipf_steps`: `type = c("mosaic", "panels", "trace")`, default the
  converged fit; `...` goes to `ipf_plot()`/`ipf_panels()`/`ipf_trace()` (2026-12-05).
- [X] `geom_mosaic()` default `jitter_color` changed from `"fill"` to `"black"` (2026-12-05).
- [ ] Maybe: per-frame GIF delays (magick) so pauses are one frame each, for much smaller files.
- [X] ~~gganimate version~~ (`dev/ipf-animation.md` options 1–3): dropped for `mosaic_animate()`.
  The experiment answered option 3: `geom_mosaic(expected = <table with a step dimension>) +
  facet_wrap(~ step)`, with the data repeated per step, already draws one mosaic per step
  (each panel exactly its step's fit).

### mosaic_animate() (prototype 2026-12-05; in `R/` 2026-12-06)

`mosaic_animate(plot, by, states = NULL, file = NULL, fps, pause, move, ease = TRUE, label)`:
one state per level of `by` (a column of the plot's data). Between states the *frequencies* are
interpolated over the complete table, and so is any `expected` table with a `by` dimension, so
every frame is an exact mosaic (nested tiles, axis labels move with the cells). `.gif` (gifski) or
`.mp4` (av); `file = NULL` returns the frames (for knitr `fig.show = "animate"`). Leaving states
out of `states` glides over them (IPF: key steps, then the converged fit). Checks in the demo:
a held frame equals the plain plot of that state's data; the caller's plot is unchanged; points
are stable; IPF through it reproduces each step's fit.

Findings to carry into `R/`:
- [X] Stable points: each cell's jitter comes from its own streams (one for x, one for y),
  seeded from `seed` and the cell's key (panel + label), in both `geom_mosaic(jitter = TRUE)` and
  `geom_mosaic_jitter()` (`cell_uniforms()` in `R/utilities.R`). A cell keeping k points keeps
  their positions; cells don't depend on each other (absent zero cells don't shift others);
  facet panels get different patterns. Point layout changed for every jittered plot: redrew
  `vignettes/fig/ipf-hec.gif` (`dev/make-ipf-gif.R`) and the README jitter figure; NEWS says so.
- [X] "node stack overflow" when copying a layer with `ggproto(NULL, p$layers[[i]])`: not a
  ggmosaic2 or ggplot2 bug. `ggproto()` keeps its parent as an unevaluated expression,
  re-evaluated in the caller's frame on each inherited lookup; after `p$layers[[i]] <- <child>`
  that expression returns the child, which becomes its own parent, and ggplot2's
  `layer$constructor` lookup recurses forever. Same with `geom_point()`. Nothing to fix for
  release; `copy_layer()` in the prototype uses `env_clone()` (or a child made inside a
  function would do). Explained in `copy_layer()`'s comment.
- [X] Non-integer counts with a model in `expected` (Poisson `glm()`): `dpois()` warned
  "non-integer x" for every cell (AIC only; the fit is fine), also for users with non-integer
  weights. Now dropped in `fit_loglinear_model()` (`muffle_noninteger_warnings()`, other
  warnings pass); test in `tests/expected-area.R`.
- [X] MP4 tested (R 4.6.2, av 0.9.6): UCB by Dept, 20 s, 161 frames, H.264 672x576, 0.88 MB
  vs 1.93 MB for the GIF.
- [X] Moved to `R/`: exported, documented (`?mosaic_animate`), tested (holds = plain plots,
  interpolated moves, `states`/`label`/errors, weight in layer or none, `expected` tables with a
  `by` dimension directly and via `mosaic_settings()`, stable points, GIF and MP4 files); av in
  Suggests; pkgdown reference section "Animation"; NEWS.
- [ ] `ipf_gif()` as a wrapper around `mosaic_animate()` (keeping its G² captions via `label`):
  only once `mosaic_animate()` is shown to handle everything `ipf_gif()` does (compare with
  `dev/mosaic-animate-demo.R`, which writes both versions of the IPF animation).
- [ ] Static counterpart `+ facet_wrap(~ by)`: product-axis labels are placed from one panel
  (haleyjeppson/ggmosaic#78); needs `facet_mosaic_grid()` or a wrap version.
- [ ] Vignette polish: maybe MP4 via `av` instead of GIF; review the text. (Overlapping Sex
  labels fixed by `M`/`F`.)
- [ ] `jitter_scale` (one point per *k* observations, as in `vcdExtra::labeling_points(scale = )`)
  for large tables; zero cells / tiny expected counts not handled specially yet.
- [ ] Symbol order follows factor levels (HairEyeColor: Black, Brown, Red, Blond); the paper
  started with Blond.

## Outstanding issues inherited from the original `ggmosaic`

Source: the open issues on the
[`haleyjeppson/ggmosaic` GitHub issues page](https://github.com/haleyjeppson/ggmosaic/issues),
reviewed 2026-08-01. Issues already addressed in `ggmosaic2` are omitted (along with an issue related to accessing it off of CRAN).

- [X] Keep variables mapped only to fill, alpha, or jitter colour off automatic
  product axes
  ([#39](https://github.com/haleyjeppson/ggmosaic/issues/39)). These aesthetics
  retain their historical role as mosaic partitions, but only variables
  explicitly mapped through `product()` or `conds` are now axis-eligible.

- [X] Make product-axis ticks and labels facet-specific
  ([#78](https://github.com/haleyjeppson/ggmosaic/issues/78)). The positions should be computed
  from each facet's proportions rather than reused from another panel. Implemented with
  `facet_mosaic_grid()`, which assigns separate x and y product scales to every panel.

- [ ] Repair user-supplied secondary axes on `scale_x_productlist()` and
  `scale_y_productlist()` ([#26](https://github.com/haleyjeppson/ggmosaic/issues/26)). The
  original reversed test was corrected, but the current code looks up ggplot2's removed internal
  `is.sec_axis()` and therefore still errors with ggplot2 4.0.3.

- [X] Support variables computed inside aesthetics
  ([#59](https://github.com/haleyjeppson/ggmosaic/issues/59)), such as
  `fill = factor(cyl)` or factor transformations inside `product()`. Mosaic layers now evaluate
  these expressions through safe internal variable names while retaining readable plot labels.

- [X] Respect user-specified factor ordering
  ([#77](https://github.com/haleyjeppson/ggmosaic/issues/77)), including reordering helpers such
  as `forcats::fct_inorder()` inside `product()`. This was resolved by the issue #59 aesthetic-
  mapping fix; precomputed ordered factors already retain their levels through the mosaic
  calculation.

- [ ] Allow `fill` to colour existing tiles without automatically becoming another partitioning
  variable ([#15](https://github.com/haleyjeppson/ggmosaic/issues/15)). Residual shading now has
  a dedicated solution, but arbitrary derived or external fill values can still introduce
  unintended subdivisions.

- [ ] Allow custom Plotly tooltip text
  ([#57](https://github.com/haleyjeppson/ggmosaic/issues/57)). The Plotly conversion currently
  hard-codes category labels and frequency instead of preserving a mapped `text` aesthetic.

- [ ] Permit different tile offsets for horizontal and vertical splits
  ([#28](https://github.com/haleyjeppson/ggmosaic/issues/28)); the current `offset` argument is a
  single value applied to both directions.

- [ ] Add a way to calculate and display differences in conditional probabilities
  ([#10](https://github.com/haleyjeppson/ggmosaic/issues/10)), or document a recommended workflow
  for deriving and plotting them.

## Reference/historical, not actionable

`PULL_REQUEST.md` and `README.md` are the original upstream PR description and this folder's own
index — useful context, not tasks.

`haireye-jitter.R`, `haireyecolor.R`, `vcd-comparison.R`, `side-by-side-comparison.R`,
`residual-shading-examples.R`, `quick-test.R`, `debug-labels.R`, `debug-model-fitting.R`,
`test-display-values.R`, `test-text-size.R`, `test-vignette-code.R` are worked examples/debug
scripts for the now-shipped features above — candidates for cleanup once nothing else needs them
for reference, not reviewed file-by-file for deletion yet.
