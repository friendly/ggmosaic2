# Fit a loglinear model to the cell counts and compute residuals

Internal step of the mosaic layers (via
[`prodcalc()`](https://friendly.github.io/ggmosaic2/reference/prodcalc.md)):
it fits the model given by `expected` to the mosaic's frequency table
and adds the expected frequencies and residuals that drive residual
shading
([`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md))
and, with `area = "expected"`, the cell areas. Users give `expected` to
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
and the other mosaic layers, and don't need to call this.

## Usage

``` r
fit_loglinear_model(data, vars, model_formula, residuals_type = "pearson")
```

## Arguments

- data:

  Data frame in frequency form: a column for each variable in `vars` and
  the observed counts in `.n`.

- vars:

  Character vector of the variable names: the
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  variables, then the `conds` variables.

- model_formula:

  A one-sided model formula in these names, as from
  [`build_model_formula()`](https://friendly.github.io/ggmosaic2/reference/build_model_formula.md)
  (e.g. `~ Hair + Eye`), or `~ 1` for equal expected frequencies.

- residuals_type:

  The residuals to compute: `"pearson"` (default), `"deviance"` or
  `"rstandard"`.

## Value

`data`, with columns `.expected` (expected frequencies under the model)
and `.residual` (residuals of the type asked for) added.

## Details

`data` is the table in frequency form: one row per combination of the
variables, with the observed count in `.n`. The model is fitted as a
Poisson GLM, `glm(.n ~ <terms of model_formula>, family = poisson)`,
which gives the same expected frequencies as
[`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html) or
[`loglin()`](https://rdrr.io/r/stats/loglin.html) for the same model.
Counts need not be whole numbers (from non-integer weights, or frames of
an animation).

For observed count \\n\\ and expected frequency \\m\\, the residual of a
cell is, by `residuals_type` (as in
[`vcdExtra::mosaic.glm()`](https://friendly.github.io/vcdExtra/reference/mosaic.glm.html)):

- `"pearson"`: \\(n - m) / \sqrt{m}\\. The squares sum to Pearson's
  \\X^2\\.

- `"deviance"`: \\\mathrm{sign}(n - m) \sqrt{2 \[n \log(n/m) - (n -
  m)\]}\\. The squares sum to the likelihood-ratio \\G^2\\.

- `"rstandard"`: standardized Pearson residuals, also called adjusted
  residuals (Haberman, 1973), `rstandard(type = "pearson")` of the GLM:
  the Pearson residual divided by \\\sqrt{1 - h}\\, where \\h\\ is the
  cell's leverage. These have variance close to 1, so \\\pm 2\\ is a
  fair yardstick in every cell. A cell fitted exactly (\\h = 1\\) gets
  0.

If the fit fails, it warns and returns the data with `.expected` equal
to `.n` and all residuals 0, so the plot is drawn without shading.

## See also

[`build_model_formula()`](https://friendly.github.io/ggmosaic2/reference/build_model_formula.md),
[`shortcut_to_formula()`](https://friendly.github.io/ggmosaic2/reference/shortcut_to_formula.md),
[`scale_fill_residual()`](https://friendly.github.io/ggmosaic2/reference/scale_fill_residual.md).

## Examples

``` r
# Hair and eye color: observed counts and independence
hec <- as.data.frame(margin.table(HairEyeColor, 1:2))
names(hec)[3] <- ".n"
fit <- ggmosaic2:::fit_loglinear_model(hec, c("Hair", "Eye"), ~ Hair + Eye)
head(fit)
#>    Hair   Eye  .n .expected   .residual
#> 1 Black Brown  68  40.13514  4.39839852
#> 2 Brown Brown 119 106.28378  1.23345810
#> 3   Red Brown  26  26.38514 -0.07497794
#> 4 Blond Brown   7  47.19595 -5.85099741
#> 5 Black  Blue  20  39.22297 -3.06937747
#> 6 Brown  Blue  84 103.86824 -1.94947682

# The same expected frequencies as loglm()
fit_tab <- xtabs(.expected ~ Hair + Eye, data = fit)
all.equal(c(fit_tab),
          c(fitted(MASS::loglm(~ Hair + Eye, margin.table(HairEyeColor, 1:2)))))
#> Re-fitting to get fitted values
#> [1] TRUE

# The same Pearson chi-square
sum(fit$.residual^2)
#> [1] 138.2898
chisq.test(margin.table(HairEyeColor, 1:2))$statistic
#> X-squared 
#>  138.2898 

# Deviance residuals: their squares sum to G^2
dev <- ggmosaic2:::fit_loglinear_model(hec, c("Hair", "Eye"), ~ Hair + Eye,
                                       residuals_type = "deviance")
sum(dev$.residual^2)
#> [1] 146.4436
MASS::loglm(~ Hair + Eye, margin.table(HairEyeColor, 1:2))$lrt
#> [1] 146.4436
```
