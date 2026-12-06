# Turn the `expected` argument into a model formula

Internal step of the mosaic layers (via
[`prodcalc()`](https://friendly.github.io/ggmosaic2/reference/prodcalc.md)):
when `expected` is a formula or a shortcut string,
`build_model_formula()` turns it into the loglinear model formula that
[`fit_loglinear_model()`](https://friendly.github.io/ggmosaic2/reference/fit_loglinear_model.md)
then fits to the mosaic's cell counts. Users give `expected` to
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
and the other mosaic layers, and don't need to call this; it is
documented to show how an `expected` formula is read.

## Usage

``` r
build_model_formula(expected, vars, conds = NULL, variable_labels = NULL)
```

## Arguments

- expected:

  A formula, a shortcut string (`"independence"`, `"conditional"`,
  `"saturated"`, `"equal"`), or `NULL`.

- vars:

  Character vector of the internal names of the
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  variables. (Older-style names such as `"x__Class"`, from direct
  [`prodcalc()`](https://friendly.github.io/ggmosaic2/reference/prodcalc.md)
  calls, have their prefix stripped when there are no
  `variable_labels`.)

- conds:

  Character vector of the internal names of the `conds` variables
  (optional).

- variable_labels:

  Optional named character vector mapping the internal names to the
  names or expressions in the user's mapping.

## Value

A formula in the internal variable names, or `NULL`.

## Details

Inside the layer, the mosaic variables have internal names
(`.mosaic_x1`, `.mosaic_x2`, ... for the
[`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
variables in `x`, and similar names for `conds`), and `variable_labels`
maps these to the names or expressions the user wrote (`Hair`,
`cut(mpg, 3)`). The user's formula is a loglinear model in the notation
of [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html), with the
terms read as follows:

- A variable can be named as in the plot's mapping (`~ Hair + Eye`), or
  by its position (`~ 1 + 2`). Positions count the
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md)
  variables in order, then the `conds` variables. So `~ 1` is the first
  variable, not an intercept, as in `loglm()`.

- `.` stands for all the variables, as in
  [`glm()`](https://rdrr.io/r/stats/glm.html): `~ .` is mutual
  independence, `~ .^2` has all two-way associations and `~ . - Hair`
  leaves a variable out.

- `A:B` is the association of `A` and `B`; `A*B` is `A + B + A:B`.

The result is the same formula in the internal names, with its terms
expanded (`~ .mosaic_x1 + .mosaic_x2 + .mosaic_x1:.mosaic_x2`). A
formula with no terms, or naming a variable not in the mosaic, is an
error. A shortcut string is passed to
[`shortcut_to_formula()`](https://friendly.github.io/ggmosaic2/reference/shortcut_to_formula.md),
and `NULL` (no model) gives `NULL`. Tables of expected frequencies are
handled elsewhere, without a formula.

## See also

[`shortcut_to_formula()`](https://friendly.github.io/ggmosaic2/reference/shortcut_to_formula.md),
[`fit_loglinear_model()`](https://friendly.github.io/ggmosaic2/reference/fit_loglinear_model.md),
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
for all the forms `expected` can take.

## Examples

``` r
# As inside geom_mosaic(aes(x = product(Hair, Eye), conds = product(Sex)))
vars <- c(".mosaic_x1", ".mosaic_x2")
labels <- c(.mosaic_x1 = "Hair", .mosaic_x2 = "Eye", .mosaic_cond1 = "Sex")
build <- function(expected) {
  f <- ggmosaic2:::build_model_formula(expected, vars, ".mosaic_cond1",
                                       variable_labels = labels)
  print(f, showEnv = FALSE)
}
build(~ Hair + Eye + Sex)    # by name
#> ~.mosaic_x1 + .mosaic_x2 + .mosaic_cond1
build(~ 1 + 2 + 3)           # by position: the same model
#> ~.mosaic_x1 + .mosaic_x2 + .mosaic_cond1
build(~ Hair*Sex + Eye)      # Eye jointly independent of Hair and Sex
#> ~.mosaic_x1 + .mosaic_cond1 + .mosaic_x2 + .mosaic_x1:.mosaic_cond1
build(~ .^2)                 # all two-way associations
#> ~.mosaic_x1 + .mosaic_x2 + .mosaic_cond1 + .mosaic_x1:.mosaic_x2 + 
#>     .mosaic_x1:.mosaic_cond1 + .mosaic_x2:.mosaic_cond1
build("conditional")         # a shortcut
#> ~.mosaic_x1 + .mosaic_x2 + .mosaic_cond1 + .mosaic_x1:.mosaic_cond1 + 
#>     .mosaic_x2:.mosaic_cond1
```
