# Translate a model shortcut to a loglinear model formula

The `expected` argument of
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
[`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md),
[`geom_mosaic_jitter()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_jitter.md)
and
[`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md)
names the loglinear model whose expected frequencies are used for
residual shading (or, with `area = "expected"`, for the cell areas).
Instead of a formula, it can be one of four shortcut strings.
`shortcut_to_formula()` is the internal helper that turns a shortcut
into the model formula fitted, as a Poisson GLM, to the cell counts of
the mosaic. Users don't need to call it; it is documented to show what
each shortcut means.

## Usage

``` r
shortcut_to_formula(shortcut, vars, conds = NULL)
```

## Arguments

- shortcut:

  Character: `"independence"`, `"conditional"`, `"saturated"` or
  `"equal"`.

- vars:

  Character vector of the mosaic
  ([`product()`](https://friendly.github.io/ggmosaic2/reference/product.md))
  variable names.

- conds:

  Character vector of the conditioning variable names (optional;
  required for `"conditional"`).

## Value

A formula.

## Details

The formulas are model formulas for the cell frequencies, in the
notation of [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html):
`+` joins terms and `A:B` is the association between `A` and `B`. A
model fits its terms' margins exactly, and the residuals show the
association it leaves out. With mosaic variables `A` and `B`
(`x = product(A, B)`) and a conditioning variable `C`
(`conds = product(C)`):

|  |  |  |
|----|----|----|
| Shortcut | Formula | Model |
| `"independence"` | `~ A + B + C` | mutual independence: main effects only, no association |
| `"conditional"` | `~ A + B + C + A:C + B:C` | `A` and `B` independent within each level of `C` |
| `"saturated"` | `~ A * B * C` | all terms; fits exactly, so all residuals are 0 |
| `"equal"` | `~ 1` (intercept only) | the same expected frequency in every cell |

The shortcuts are not case sensitive and may be abbreviated (`"indep"`).
`"conditional"` needs at least one `conds` variable. For other models,
give the formula itself, e.g. `expected = ~ A*C + B` (joint independence
of `B` from `A` and `C`), or `expected = ~ .^2` (all two-way
associations).

The formula for `"equal"` is `~ 1` in the GLM sense, an intercept only,
and is used only internally. In a formula a user gives as `expected`,
`~ 1` means the first variable, as in
[`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html).

## See also

[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
for formulas and tables as `expected`;
[`ipf_steps()`](https://friendly.github.io/ggmosaic2/reference/ipf_steps.md)
to fit such a model step by step.

## Examples

``` r
vars <- c("Hair", "Eye")
ggmosaic2:::shortcut_to_formula("independence", vars)
#> ~Hair + Eye
#> <environment: 0x5da83c257d78>
ggmosaic2:::shortcut_to_formula("saturated", vars)
#> ~Hair * Eye
#> <environment: 0x5da83bcca788>
ggmosaic2:::shortcut_to_formula("conditional", vars, conds = "Sex")
#> ~Hair + Eye + Sex + Hair:Sex + Eye:Sex
#> <environment: 0x5da841305050>
ggmosaic2:::shortcut_to_formula("equal", vars)
#> ~1
#> <environment: 0x5da83d698678>

# In a plot: Hair and Eye independent within each Sex
library(ggplot2)
hec <- as.data.frame(HairEyeColor)
ggplot(hec) +
  geom_mosaic(aes(x = product(Eye, Hair), conds = product(Sex),
                  weight = Freq),
              expected = "conditional") +
  scale_fill_residual()
```
