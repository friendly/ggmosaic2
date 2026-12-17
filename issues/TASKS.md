# ggmosaic2 — development tasks

Broken out from the cross-package working list in `C:\Dropbox\R\TASKS-all.md` (2026-07-30).
Sections: where things stand, what is left for the 0.6.0 release, what is for later, and what
is done (newest first). Tick items `[X]` when done and move them to "Done" from time to time.

## Pick up here (2026-12-06, evening)

**0.6.0 accepted by CRAN on 2026-12-06** ("on its way to CRAN"), from commit 9bb87af. Tagged
`v0.6.0` and released on GitHub (<https://github.com/friendly/ggmosaic2/releases/tag/v0.6.0>).
The version stays 0.6.0 until something new is added; then bump to `0.6.0.9000` with a
`## Version 0.6.0.9000` heading in NEWS (pkgdown drops NEWS sections without a version number).

On another machine:

1. Dropbox and git together: check for "conflicted copy" files in `.git/` before trusting
   `git status`; then `git pull` (expect pkgdown "Update pkgdown site (GHA)" commits after each
   push, touching only `docs/`).
2. Reinstall the package there (`R CMD INSTALL .` or `devtools::install()`, *with* docs).
   `ipf_gif()` and `mosaic_animate()` GIFs need gifski (ragg optional), MP4 needs av,
   `ipf_panels()` needs patchwork.
3. Close the pressure-model vignette in RStudio on the other machine first: an unsaved buffer
   there will overwrite edits when saved.

## Future (after 0.6.0)

### Loglinear models

- [ ] **Convenience functions from vcdExtra** for specifying loglinear models. vcdExtra has
  `joint()`, `conditional()`, `mutual()`, `markov()`, `saturated()` (return a `loglin()`-style
  list of margins, e.g. `joint(3, factors = c("Hair","Eye","Sex"))` is
  `list(c("Hair","Eye"), "Sex")`), `loglin2formula()`/`loglin2string()` (`~ Hair:Eye + Sex`),
  `seq_loglm()`/`seq_mosaic()` (a sequence of models, e.g. joint independence of each variable
  in turn), and `loglmlist()`/`glmlist()` + `LRstats()` to compare models. Questions:
  - Which of these would help ggmosaic2 users: accept a list of margins in `expected` (as
    `ipf_steps()` already does), more shortcuts (`"joint"`, `"markov"`), or a way to show a
    sequence of models (facets or `mosaic_animate()` over models)?
  - Depend on vcdExtra (Suggests), or write the few small helpers here?
  - Check that formulas like `~ Hair:Eye + Sex` (no main effects) give the same fit in
    `expected` as in `loglm()`.
    

### Residual shading

- [X] **Better default colors in `scale_fill_residual()`** (MF, 2026-12-17). Shades are often hard to
  tell apart: the white section in the middle is very narrow, with little range in the lighter
  shades. Causes: limits that stretch to the largest residual, color that starts too close to 0, and very
  dark end colors. Plan and alternatives in `dev/residual-colors.md`.
  - [X] Draw the alternatives for seven test models (`dev/residual-colors/residual-colors.R`; pages in
    `dev/residual-colors/residual-colors.pdf`; 2026-12-17).
  - [X] Choose a default: D8, colors fixed at 1, 2, 4 and 8 (MF, 2026-12-17).
  - [X] Implement: `shading` argument and option `ggmosaic2.shading` (`R/residual-shading.R`,
    `tests/residual-shading.R`); README figures and IPF GIFs redrawn; NEWS (2026-12-17).
  - [ ] **Reminder for MF: take another look at `ipf_plot()` and `mosaic_animate()`.** They still set
    `limits = c(-4, 4)` (and `breaks`), so their colors stop at 4: change to 8? MF has used them
    elsewhere, e.g. in the JDSSV article; here they are in `vignettes/pressure-model.Rmd`,
    `vignettes/fitting-loglinear-models.Rmd`, `README.Rmd`, `examples/HEC-animation.R`,
    `dev/make-ipf-gif.R` and `dev/mosaic-animate-demo.R`. Check those figures under the new default.

### Animation and the pressure display

- [ ] Smaller vignette animations: per-frame GIF delays (magick) so pauses are one frame each,
  or MP4 via `mosaic_animate()`/av (about half the size). 0.6.0 shipped the GIFs, linked from
  GitHub outside pkgdown.
- [ ] `ipf_gif()` as a wrapper around `mosaic_animate()` (keeping its G² captions via `label`):
  only once `mosaic_animate()` is shown to handle everything `ipf_gif()` does (compare with
  `dev/mosaic-animate-demo.R`, which writes both versions of the IPF animation).
  
- [ ] Static counterpart `+ facet_wrap(~ by)`: product-axis labels are placed from one panel
  (haleyjeppson/ggmosaic#78); needs `facet_mosaic_grid()` or a wrap version.
  
- [ ] `jitter_scale` (one point per *k* observations, as in `vcdExtra::labeling_points(scale = )`)
  for large tables; zero cells / tiny expected counts not handled specially yet.
  
- [ ] Symbol order follows factor levels (HairEyeColor: Black, Brown, Red, Blond); the paper
  started with Blond.

### Inherited from the original `ggmosaic`

Open issues on [`haleyjeppson/ggmosaic`](https://github.com/haleyjeppson/ggmosaic/issues),
reviewed 2026-08-01 (those fixed are under "Done").

- [X] Repair user-supplied secondary axes on `scale_x_productlist()` and
  `scale_y_productlist()` ([#26](https://github.com/haleyjeppson/ggmosaic/issues/26)): the code
  looked up ggplot2's removed internal `is.sec_axis()`, so any `sec.axis` errored; now tests
  `inherits(sec.axis, "AxisSecondary")` (2026-12-06). Test in
  `tests/product-axis-aesthetics.R`.
- [ ] Allow `fill` to color existing tiles without automatically becoming another partitioning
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

### Housekeeping and documentation

- [X] Note on the `vcd::mosaic()` / `ggmosaic2::mosaic()` name collision (`check-fixes.md`
  recommendation): in the details of `?mosaic` rather than DESCRIPTION, which has no such field
  (2026-12-06).
  
- [ ] New vignette `vignettes/fitting-loglinear-models.Rmd`, from
  `vignette-outline-extended-revised.md` (2026-12-17): first draft, for MF to review. Differs from
  the outline: case studies are worked into sections 3, 5 and 7, no Toxaemia; structural zeros use
  Titanic (no children in the crew).

- [X] `residuals_type = "rstandard"` is always standardized Pearson residuals (MF, 2026-12-17); it
  depended on the R version, because `rstandard.glm()`'s default `type` is "deviance" in R 4.5.2 but
  "pearson" in R 4.6.1.
- [ ] `vcdExtra::mosaic.glm(residuals_type = "rstandard")` calls `rstandard(x)` without `type` and
  needs the same fix there.

- [X] `loglinear-models.Rmd`: survival jointly independent of class and sex is now
  `~ Class * Sex + Survived` (was `~ Class + Sex`, which takes the levels of Survived as equally
  likely); 2026-12-17.

- [X] `expected` accepts a fitted model: Poisson `glm()`/`gnm()`, or `loglm()`
  (`R/expected-model.R`, `tests/expected-model.R`; 2026-12-17). A list of margins (vcdExtra's
  `joint()` etc.) still needs `loglin2formula()`.
  
- [X] `CLAUDE.md`/`AGENTS.md` for the repo (Gavin's note: write by hand rather than `/init`, or
  use `/init`'s output as a starting point).
  
- [ ] Clean up `issues/`: many files are historical and solved; Gavin created `issues/solved/`
  for them. See also "Reference/historical" at the end.
  
- [ ] Track work as GitHub issues in the repo, so progress is visible to others (Gavin agrees).

- [ ] Print legibility of dense mosaics (Bluesky reply to the 0.6.0 announcement, 2026-12-06,
  @alcyonecraft.bsky.social): suggests `cairo_pdf` with `base_size = 10.5` to keep cell labels
  at least 7 pt at journal width, and points to a "print-pt check" tool at
  alcyonecraft.github.io/tools.html. Check it out; maybe a note in a vignette or `?geom_mosaic_text`
  on sizing labels for print.

## Done

### After CRAN acceptance of 0.6.0 (2026-12-06)

- [X] Tagged `v0.6.0` (commit 9bb87af) and made the GitHub release with the NEWS 0.6.0 text;
  removed `CRAN-SUBMISSION`.

### 0.6.0 (2026-12-04 to 2026-12-06)

Motivated by Friendly (1995), "Conceptual and visual models for categorical data"
(`https://friendly.github.io/papers/amstat95.pdf`) and the notes in `dev/pressure-model.md`.

**Release (2026-12-06)**

- [X] `R CMD check --as-cran` (with remote CRAN-incoming checks and the manual): 0/0/0;
  win-builder R-devel (2026-11-17 r90926) and R-release (4.6.2): Status OK.
- [X] DESCRIPTION `Date: 2026-12-06`; `cran-comments.md` for the update from 0.5.1 (no reverse
  dependencies); pressure-model vignette introduction revised (MF) and typos fixed.
- [X] Last fixes: user-supplied `sec.axis` in `scale_*_productlist()` (ggmosaic #26); note on the
  `vcd::mosaic()` clash in `?mosaic`; mutual-independence IPF animation added to the vignette.
- [X] Submitted to CRAN, 2026-12-06.

**Residuals, docs, README (2026-12-06)**

- [X] `residuals_type = c("pearson", "deviance", "rstandard")`, as in `vcdExtra::mosaic.glm()`
  (from `loglinear-residual-shading-plan.md`), in `geom_mosaic()`, `geom_mosaic_text()`, their
  stats and `mosaic_settings()`. "rstandard" is `rstandard()` of the Poisson GLM
  (deviance-based, as in vcdExtra) and is an error with a table as `expected`; the legend title
  of `scale_fill_residual()` names the type. Tests in `tests/residuals-type.R`.
- [X] Help pages with examples for the internal model helpers `shortcut_to_formula()`,
  `build_model_formula()`, `fit_loglinear_model()`.
- [X] NEWS 0.6.0: summary paragraph and `###` subheadings.
- [X] README: "Features" section with links to the reference pages; CRAN downloads badge.
  CITATION: Friendly (1994, JASA) added "to cite the theory of mosaic displays".

**`mosaic_animate()` (prototype 2026-12-05; in `R/` 2026-12-06)**

`mosaic_animate(plot, by, states = NULL, file = NULL, fps, pause, move, ease = TRUE, label)`:
one state per level of `by` (a column of the plot's data). Between states the *frequencies* are
interpolated over the complete table, and so is any `expected` table with a `by` dimension, so
every frame is an exact mosaic (nested tiles, axis labels move with the cells). `.gif` (gifski) or
`.mp4` (av); `file = NULL` returns the frames (for knitr `fig.show = "animate"`). Leaving states
out of `states` glides over them (IPF: key steps, then the converged fit).

- [X] Decided (2026-12-05): no gganimate (`dev/ipf-animation.md` options 1–3) but
  `mosaic_animate()`, animating any mosaic over a variable. The facet experiment answered
  option 3: `geom_mosaic(expected = <table with a step dimension>) + facet_wrap(~ step)`, with
  the data repeated per step, already draws one mosaic per step.
- [X] Moved to `R/`: exported, documented (`?mosaic_animate`), tested (`tests/mosaic-animate.R`:
  holds = plain plots, interpolated moves, `states`/`label`/errors, weight in layer or none,
  `expected` tables with a `by` dimension directly and via `mosaic_settings()`, stable points,
  GIF and MP4 files); av in Suggests; pkgdown reference section "Animation"; NEWS.
- [X] Stable points: each cell's jitter comes from its own streams, seeded from `seed` and the
  cell's key (panel + label), in both `geom_mosaic(jitter = TRUE)` and `geom_mosaic_jitter()`
  (`cell_uniforms()` in `R/utilities.R`). Point layouts changed for every jittered plot:
  `vignettes/fig/ipf-hec.gif` and the README jitter figure redrawn; NEWS says so.
- [X] "node stack overflow" when copying a layer with `ggproto(NULL, p$layers[[i]])`: not a
  ggmosaic2 or ggplot2 bug (the child becomes its own parent); explained in `copy_layer()`'s
  comment in the prototype.
- [X] Non-integer counts with a model in `expected`: `dpois()`'s "non-integer x" warnings from
  `glm()` dropped in `fit_loglinear_model()` (`muffle_noninteger_warnings()`); test in
  `tests/expected-area.R`.
- [X] MP4 tested (R 4.6.2, av 0.9.6): UCB by Dept, 20 s, 161 frames, 0.88 MB vs 1.93 MB GIF.

**IPF helpers and `plot()` (2026-12-05)**

- [X] `ipf_*()` helpers moved into the package (`R/ipf-plot.R`): `ipf_plot()`, `ipf_gif()`,
  `ipf_panels()`, `ipf_trace()`, one help page with a "Using your own data" section. Default
  mapping is `product()` of all variables; `...` goes to `geom_mosaic()`; default `fps = 8`.
  gifski and ragg in Suggests. `dev/ipf-animate.R` and `dev/ipf.R` removed.
- [X] `plot()` method for `ipf_steps`: `type = c("mosaic", "panels", "trace")`.
- [X] `ipf_steps()` on a data frame keeps only the model's variables, as `loglm()` does.
- [X] Animation stops step-by-step once a cycle lowers G² by < 1% (`ipf_visible_cycles()`),
  then glides to the converged fit; timed in seconds (`pause`, `move`, `fps`).
- [X] `vignettes/fig/ipf-hec.gif` re-rendered with `M`/`F` labels at `fps = 8` (1.5 MB).
- [X] `examples/HEC-animation.R`: GIFs for `~ (Hair + Eye + Sex)^2` and mutual independence
  (`examples/*.gif` git-ignored).

**Expected-area mosaics and the pressure model (2026-12-04)**

- [X] Expected-area mosaics: `area = c("observed", "expected")` on all six mosaic layer
  constructors and in `mosaic_settings()`; counts and residuals stay observed.
- [X] `geom_mosaic(jitter = TRUE)`: one point per observation in each cell, from the same
  computation as the tiles. Options `jitter_shape` (default: shape by first `product()`
  variable), `jitter_color` (or `jitter_colour`; default `"black"`), `jitter_size` (1.5),
  `jitter_alpha` (1), `seed`.
- [X] `expected` formulas read as by `MASS::loglm()`/`vcd::mosaic()`: by name or position
  (`~ 1` is the first variable, not an intercept); `.` for all variables; new `"equal"`
  shortcut for equal probabilities.
- [X] `expected` can be a table of expected frequencies (e.g. `fitted(loglm(...))` or an IPF
  step), matched by dimension name; other dimensions summed over.
- [X] `scale_fill_residual(breaks = )` fixes the legend labels (needed for animation frames).
- [X] Fixes: residual outline colors no longer trip the color scale; a residual fill scale is
  added automatically when `expected` is set and no fill scale is given.
- [X] Documented the `alpha` (tiles only), `color`, `linetype`, `linewidth` aesthetics of
  `geom_mosaic()`.
- [X] New exported `ipf_steps()` (`R/ipf.R`): IPF keeping every single-margin step; matches
  `loglin()`/`loglm()`. Tests in `tests/ipf.R`, `tests/expected-area.R`.
- [X] New vignette `vignettes/pressure-model.Rmd`, "Visualizing loglinear models: the pressure
  model", with selected IPF steps and the animation. The GIF is made by `dev/make-ipf-gif.R`; it
  is in `.Rbuildignore`, used directly by pkgdown, and linked from GitHub `master` in other
  builds. Section "The idea: pressure and energy" follows Friendly (1995, sec. 2.2).
- [X] Citations from the authoritative bib files (`Friendly:95`, `Friendly:97`, `Sall:91b`) in
  `vignettes/vcd.bib`; pandoc citations with `apa.csl`; DOIs in the `geom_mosaic()` and
  `ipf_steps()` references.
- [X] `NEWS.md` heading must carry a version number (pkgdown drops NEWS sections without one).

**Pre-release review (2026-12-04/05)**

- [X] `ipf_steps()`: X2 was `NaN` once a zero observed margin was fitted; now summed over cells
  with a positive fit. Test in `tests/ipf.R`.
- [X] MASS moved from Suggests to Imports (`importFrom(MASS, loglm)` via `ipf_steps()`).
- [X] `jitter_color = "fill"` default made points nearly invisible in cells with residual ≈ 0;
  the default is now `"black"`.
- [X] `ipf_steps()` inputs: data frames in frequency or case form; bad variable numbers give an
  error naming `formula` and suggesting `list()`. Tests in `tests/ipf.R`.
- [X] Prefix regex stripped `x__` before `x__fill__`; now one helper, `strip_mosaic_prefix()`,
  longest prefixes first; tested.
- [X] `jitter = TRUE` rounds point counts per cell for non-integer weights (documented), and
  `geom_mosaic_jitter()` now does the same (it truncated). Test in `tests/expected-area.R`.
- [X] Release prep: version 0.6.0, DESCRIPTION `Date: 2026-12-05`, NEWS heading.
- [X] Renamed `R/*.r` to `R/*.R` (two-step `git mv`, because of `core.ignorecase`).
- [X] Gavin's fixes (`issues/expected-area-ipf-fixes.md`): the six design decisions there are
  confirmed, including `.` = all main effects and label boxes over fixed-fill tiles taking the
  drawn tile color.
- [X] `pressure-model.Rmd`: jittered points follow `set.seed()`; Sex relabeled `M`/`F` so labels
  fit; "Comparison with vcd" uses `gp = vcd::shading_Friendly` (vcd shades in steps,
  `scale_fill_residual()` is continuous).
- [X] Package size: `R CMD build` gives 2.29 MB (not 5.0 MB); the largest file is
  `inst/doc/introducing-ggmosaic2.html` (1.35 MB).
- [X] American spelling in all docs, vignettes and NEWS; `jitter_color` alias for
  `jitter_colour`; the `ipf_*()` functions accept either spelling.

### 0.5.x and earlier (verified against `R/` source, 2026-07-30 to 2026-09)

- [X] Loglinear model residual shading, the core feature motivating this fork: `expected` on
  `geom_mosaic()`/`stat_mosaic()`, with shortcuts or a formula, residuals via
  `scale_fill_residual()` (`R/loglinear.R`, `R/scale-residual.R`, `R/calculate.R`). Docs:
  `PULL_REQUEST.md`, `loglinear-residual-shading-plan.md`, `implementation-summary.md`.
- [X] `display_values`/`format_digits` on `geom_mosaic_text()`: observed/expected/residual values
  in cells. Doc: `display-values-feature.md`.
- [X] Text aesthetics (`fontface`, `family`, `angle`, `hjust`, `vjust`, `lineheight`) are real
  aesthetics on `geom_mosaic_text()`. Doc: `text-aesthetics-fix.md`.
- [X] ggplot2 4.0+ compatibility: `make_title()` signature, namespace qualification of
  `mosaic()`/`ddecker()` against `vcd::mosaic()`, array dimensions in `R/divide.R`;
  `continuous_scale()` now gets `transform` (no `scale_name`/`trans`).
- [X] `%>%` → `|>` and `unite_()` → `unite()`.
- [X] Loglinear-models and frequency-table-forms vignettes.
- [X] Namespace-only use (haleyjeppson/ggmosaic#82).
- [X] A test suite: scripts in `tests/` (now 17 files).
- [X] From Gavin's `GK-ideas.md`: `rot_labels` in `theme_mosaic()`; knitted `.html` under
  `issues/` git-ignored; new package logo.
- [X] README revised: badges, dynamic version and build date, basic HairEyeColor display first,
  `geom_mosaic_jitter()` point density, `fill =` example; stale ggplot2-compatibility section
  removed.
- [X] Package citation keeps the Jeppson & Hofmann *R Journal* paper.
- [X] `ggmosaic_app()` (inherited, broken: looks for its Shiny app in package `"ggmosaic"`):
  deprecated with `.Deprecated()`, kept for the record with `inst/shiny/` and
  `inst/plotly-shiny/` (2026-09-03).
- [X] Inherited ggmosaic issues fixed: variables mapped only to fill/alpha/jitter color kept off
  the product axes ([#39](https://github.com/haleyjeppson/ggmosaic/issues/39)); facet-specific
  product axes via `facet_mosaic_grid()`
  ([#78](https://github.com/haleyjeppson/ggmosaic/issues/78)); variables computed inside
  aesthetics ([#59](https://github.com/haleyjeppson/ggmosaic/issues/59)); user factor ordering
  ([#77](https://github.com/haleyjeppson/ggmosaic/issues/77)).

## Reference/historical, not actionable

`PULL_REQUEST.md` and `README.md` in `issues/` are the original upstream PR description and this
folder's own index: useful context, not tasks.

`haireye-jitter.R`, `haireyecolor.R`, `vcd-comparison.R`, `side-by-side-comparison.R`,
`residual-shading-examples.R`, `quick-test.R`, `debug-labels.R`, `debug-model-fitting.R`,
`test-display-values.R`, `test-text-size.R`, `test-vignette-code.R` are worked examples/debug
scripts for the shipped features above; candidates for cleanup once nothing needs them for
reference (not yet reviewed file by file).

Gavin Klorfine (collaborator/author) worked on a separate `GK-work` branch, with his own list in
`issues/GK-ideas.md` there.
