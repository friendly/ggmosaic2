# Revised outline: "Fitting and visualizing loglinear models with ggmosaic2"

A second pass on `vignette-outline-extended-topics.md`, following MF's notes there (2026-12-06):
a new vignette rather than more in "ggmosaic and Loglinear Models"; selective, not a book
(the statistics are in DDAR, Friendly & Meyer 2016); the emphasis on what ggmosaic2, with
vcdExtra, adds to an analysis.

## Purpose and scope

The existing vignettes show *how* to shade a mosaic by a model:

- `loglinear-models.Rmd`: `expected` (shortcuts, formulas, conditional independence),
  reading residuals, cell labels, the color scale, a three-model comparison for Titanic.
- `frequency-table-forms.Rmd`: table, frequency and case forms; residual shading basics.
- `pressure-model.Rmd`: expected-area mosaics, jittered points, IPF and its animation, a
  comparison with vcd.
- `introducing-ggmosaic2.Rmd`: what is new relative to ggmosaic.

The new vignette is about *analysis*: fitting several models, comparing them, and using
mosaics to see what each model leaves unexplained, until one fits. The division of labor:

| Task | Tool |
|---|---|
| Specify models | formulas; vcdExtra `joint()`, `conditional()`, `mutual()`, `markov()`, `saturated()`, `loglin2formula()` |
| Fit | `MASS::loglm()`, `glm(family = poisson)`, `gnm` for nonlinear models |
| Compare | vcdExtra `glmlist()`/`loglmlist()` + `LRstats()`, `anova()`, `seq_loglm()` |
| Visualize | ggmosaic2: `expected` (formula, shortcut or a table of fitted values), `residuals_type`, `area = "expected"`, `jitter`, facets, `mosaic_animate()` |

The themes throughout: 

* **any model R can fit can be _drawn_**, because `expected` accepts a table of
fitted frequencies. Hierarchical loglinear models can be given as formulas; everything else
(quasi-independence, linear-by-linear association, models with structural zeros) as
`fitted(model)`, cross-tabulated.

* **_how_ that is fit can be understood**, because the main algorithm for fitting these
models (IPF=iterative proportional fitting) can be shown as a physical model, in which
observations are molecules in a set of gas chambers that obey laws relating frequency
to pressure and energy.

Target length: about the size of `pressure-model.Rmd`. Each section: a question, a short
explanation (with a pointer to DDAR for more), code, a plot, what to see in it.

## Outline

### 1. Introduction

- The cycle: specify → fit → compare → look at residuals → revise.
- Mosaics complement the test statistics: G² says *whether* a model fits, the mosaic shows
  *where* and *how* it does not.
- Notation: bracket notation `[AB][C]` ↔ formula `~ A*B + C` ↔ `loglin()` margins
  `list(c("A","B"), "C")`. A small table of the common model types for three variables
  (mutual, joint, conditional independence, no three-way association, saturated).

### 2. Specifying models

- Formulas in `expected`, as for `loglm()`: by name or position, `.` and `.^2`.
- The shortcuts (`"independence"`, `"conditional"`, `"saturated"`, `"equal"`).
- vcdExtra's model functions generate the margins by model type and variable order, e.g.
  `joint(3, factors = c("Class", "Sex", "Survived"))` and `loglin2formula()` to turn the
  result into a formula for `expected`.
- Depends on the TASKS item "Convenience functions from vcdExtra": if `expected` (and
  `ipf_steps()`, which already does) accepts a list of margins, the vcdExtra output can be
  used directly.

### 3. Fitting and comparing a set of models

- Example: Titanic (`Class`, `Sex`, `Age`, `Survived`) or HairEyeColor.
- Fit a list of models (`glmlist()` or `loglmlist()`), tabulate with `LRstats()`: G², df,
  p, AIC, BIC. `anova()` for nested pairs.
- `seq_loglm()`: sequential models (each variable joined in turn), the basis of
  `vcdExtra::seq_mosaic()`.
- **Mosaics for the models side by side**: the same mosaic with each model's residuals, as small
  multiples (patchwork, or one `expected` table with a `model` dimension and
  `facet_wrap(~ model)`), with G²/df in each title. Possibly `mosaic_animate()` over models
  (check it handles a `by` variable that indexes models rather than data subsets).

### 4. Residuals: which kind, and how to read them

- `residuals_type`: Pearson (squares sum to X²), deviance (squares sum to G²), standardized
  (`"rstandard"`, adjusted for leverage, variance ≈ 1, so ±2 and ±4 are fair yardsticks in
  every cell). Show one model with all three, and where they differ (small cells, cells with
  high leverage).
- The color scale: `scale_fill_residual(limits = c(-4, 4))`, the legend title naming the type;
  comparison with vcd's stepped `shading_Friendly` (already in `pressure-model.Rmd`, so only a
  pointer).
- Correction to the old outline: "adjusted residuals" are standardized residuals (Haberman),
  not a multiple-testing adjustment. Many cells are inspected at once, so |r| > 2 alone is not
  "significant"; |r| > 4 is a better flag for a cell to look at.
- Cell labels: `geom_mosaic_text(display_values = "residual")`; `repel = TRUE` for crowded
  plots (short; it is a plotting detail).

### 5. Models beyond hierarchical loglinear models

The section that shows the "any fitted model" theme.

- **Square tables, quasi-independence**: a mobility table (vcdExtra `Hauser79` or `Mobility`,
  or `Glass`); independence fails on the diagonal; fit quasi-independence with `glm()` (a
  diagonal factor), give `expected = xtabs(fitted(m) ~ ., ...)`. Then symmetry or
  quasi-symmetry, if short.
- **Ordered categories, linear-by-linear association**: `Mental` (mental impairment × parents'
  SES): independence vs the uniform association model (`glm()` with integer scores); the
  residual pattern of independence (opposite corners) disappears.
- Possibly RC models via `gnm` (one sentence and a pointer to DDAR if `gnm` is not to be a
  dependency).

### 6. Zero cells

- Sampling zeros: drawn as empty tiles; residuals are still defined; how `area = "expected"`
  shows them (a tile with no points).
- Structural zeros: fit with `glm(..., weights = )` or by dropping the cells; the expected table
  then has zeros, and those cells have no residual (check what ggmosaic2 draws: an empty tile,
  no outline).
- Example: a vcdExtra dataset with structural zeros, or a constructed one (small).

### 7. Conditional and partial views (Friendly, 1999)

- Conditional independence: `conds` and `"conditional"`, versus facets: when is each the
  right picture.
- UCBAdmissions: Admit × Gender overall (association) vs within Dept (none, except Dept A):
  Simpson's paradox. Facets by Dept with each panel's own model, and `mosaic_animate(by =
  Dept)` as a dynamic version.

### 8. Expected-area mosaics in model comparison (short)

- For the chosen model: `area = "expected"` with `jitter = TRUE` shows the remaining lack of fit
  as crowded or sparse cells; link to `pressure-model.Rmd` for the idea, IPF and animation.

### 9. Case studies (two, maybe three)

Each a complete, short analysis: question → models → `LRstats()` → mosaics → conclusion.

1. **UCBAdmissions** (if not fully done in section 7): gender bias, conditional independence.
2. **Mental** or **Hauser79**: an ordinal or square table, with the non-hierarchical models.
3. Optional: **Toxaemia**, **Abortion** or **Vietnam** (vcdExtra), a multi-way table needing a
   model search.

### 10. References

Agresti (2013); Friendly (1994, 1995, 1999); Friendly & Meyer (2016, DDAR), with DOIs, in
`vignettes/vcd.bib` (from the canonical bib files: `graphics.bib` has
`FriendlyMeyer:2016:DDAR`).

## Dropped from the first outline, and why

- **Interactive plots (plotly)**: plotly support is inherited and fragile (open ggmosaic #57);
  not about loglinear models.
- **Survey weights, `survey` package; `broom`**: general modeling topics, not specific to
  mosaics; `weight =` is already shown elsewhere.
- **QQ plots of residuals, overdispersion, Cook's D**: model diagnostics that do not need a
  mosaic; at most a pointer to DDAR.
- **Correspondence analysis**: a different display (the `ca` package); a pointer only.
- **"Real-world applications" (market segmentation, clinical trials, educational assessment)**:
  hypothetical data; the case studies use real datasets from base R, vcd and vcdExtra instead.
- **Graphical models, decomposable models, model search procedures**: covered by the model
  comparison in section 3, beyond that a pointer to DDAR.
- **Overlaying margins, percentages, confidence intervals** (old 2.3): not developed; leave out.
- **Implementation notes, "Try it yourself" exercises**: a vignette, not a course; the section
  structure above (question, explanation, code, plot, reading) is enough.

## To check or build in ggmosaic2 before writing

- [ ] `expected` accepting a list of margins (vcdExtra model functions), or document
  `loglin2formula()` as the bridge.
- [ ] An `expected` table from `glm()` fitted values: a short documented way to get it
  (`xtabs(fitted(m) ~ A + B, data = model.frame(m))`), or accept a `glm`/`loglm` object directly
  in `expected` and call `fitted()` on it.
- [ ] Structural zeros: what a cell with expected 0 and observed 0 looks like (tile, outline,
  label).
- [ ] Small multiples over models: an `expected` table with a `model` dimension and
  `facet_wrap(~ model)` (data repeated per model); and `mosaic_animate()` over models.
- [ ] A way to put G², df and p in a title or caption (ggmosaic2 computes them internally for
  `ipf_plot()`; a small exported helper may be worth it).
- [ ] Datasets: confirm `Mental`, `Hauser79`/`Mobility`, `Toxaemia` are in the installed
  vcdExtra and suitable. vcdExtra is already in Suggests (used in `frequency-table-forms.Rmd`);
  `gnm` is not, so RC models would add it or stay a pointer.
