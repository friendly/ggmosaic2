# Calculate frequencies.

Calculate frequencies.

## Usage

``` r
prodcalc(
  data,
  formula,
  divider = mosaic(),
  cascade = 0,
  scale_max = TRUE,
  na.rm = FALSE,
  offset = 0.01,
  expected = NULL,
  variable_labels = NULL,
  area = c("observed", "expected"),
  residuals_type = "pearson"
)
```

## Arguments

- data:

  input data frame

- formula:

  formula specifying display of plot

- divider:

  divider function

- cascade:

  cascading amount, per nested layer

- scale_max:

  Logical vector of length 1. If `TRUE` maximum values within each
  nested layer will be scaled to take up all available space. If
  `FALSE`, areas will be comparable between nested layers.

- na.rm:

  Logical vector of length 1 - should missing levels be silently
  removed?

- offset:

  Numeric value specifying the fixed gap at the deepest split (default:
  0.01). Gaps increase by a factor of 1.5 toward the outermost split.

- expected:

  Optional. Specification for loglinear model to calculate residuals.
  Can be:

  - NULL (default): No model fitting

  - Formula: Custom model specification, as for
    [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html) (e.g.,
    `~ A + B` or `~ 1 + 2` for independence)

  - Character: Shortcut - "independence", "saturated", "conditional", or
    "equal"

  - Table of expected frequencies, or a fitted model: see
    [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)

  When specified, adds `.expected` and `.residual` columns to output.

- variable_labels:

  Optional named character vector mapping internal variable names to the
  expressions shown to users. Used internally by the ggplot2 layer
  wrappers.

- area:

  Which table determines the cell areas: `"observed"` (default) uses the
  observed frequencies; `"expected"` uses the frequencies fitted by the
  `expected` model, which must then be supplied. Observed counts (`.n`)
  and residuals do not depend on `area`.

- residuals_type:

  The residuals computed when `expected` is given: `"pearson"`
  (default), `"deviance"` or `"rstandard"` (standardized deviance
  residuals, not available when `expected` is a table). See
  [`fit_loglinear_model()`](https://friendly.github.io/ggmosaic2/reference/fit_loglinear_model.md).

## Value

A data frame giving rectangle boundaries (`l`, `r`, `b`, `t`) and
computed frequencies for each partition/cell. The deepest level (the
tiles) also has the observed count `.n`, and the observed proportions
`.proportion` (of the tile within its parent: the innermost variable,
given all the others) and `.joint` (of the total), whatever `area` is;
these are `NA` at the outer levels. With `na.rm = TRUE`, the dropped
cells do not count in the totals. Also `.expected`/`.residual` columns
when `expected` is supplied.

## Examples

``` r
data(happy)
prodcalc(happy, ~ happy, "hbar", offset = 0.005)
#>           happy   .wt       l       r b         t level    .n .proportion
#> 1 not too happy  7668 0.00000 0.24625 0 0.2284659     1  7668  0.11830777
#> 2  pretty happy 33563 0.25125 0.49750 0 1.0000000     1 33563  0.51783565
#> 3    very happy 18823 0.50250 0.74875 0 0.5608259     1 18823  0.29041565
#> 4          <NA>  4760 0.75375 1.00000 0 0.1418228     1  4760  0.07344092
#>       .joint
#> 1 0.11830777
#> 2 0.51783565
#> 3 0.29041565
#> 4 0.07344092
prodcalc(happy, ~ happy, "hspine", offset = 0.01)
#>           happy   .wt         l         r b t level    .n .proportion
#> 1 not too happy  7668 0.0000000 0.1147585 0 1     1  7668  0.11830777
#> 2  pretty happy 33563 0.1247585 0.6270591 0 1     1 33563  0.51783565
#> 3    very happy 18823 0.6370591 0.9187623 0 1     1 18823  0.29041565
#> 4          <NA>  4760 0.9287623 1.0000000 0 1     1  4760  0.07344092
#>       .joint
#> 1 0.11830777
#> 2 0.51783565
#> 3 0.29041565
#> 4 0.07344092

# cell areas proportional to the frequencies expected under independence
hec <- as.data.frame(HairEyeColor)
prodcalc(hec, Freq ~ Hair + Eye, expected = "independence", area = "expected")
#>      Eye        .wt         l         r         b         t level  Hair  .n
#> 1  Brown 220.000000 0.0000000 0.3548986 0.0000000 1.0000000     1  <NA>  NA
#> 2   Blue 215.000000 0.3698986 0.7167314 0.0000000 1.0000000     1  <NA>  NA
#> 3  Hazel  93.000000 0.7317314 0.8817568 0.0000000 1.0000000     1  <NA>  NA
#> 4  Green  64.000000 0.8967568 1.0000000 0.0000000 1.0000000     1  <NA>  NA
#> 5  Brown  40.135135 0.0000000 0.3548986 0.0000000 0.1769595     2 Black  68
#> 6  Brown 106.283784 0.0000000 0.3548986 0.1869595 0.6555743     2 Brown 119
#> 7  Brown  26.385135 0.0000000 0.3548986 0.6655743 0.7819088     2   Red  26
#> 8  Brown  47.195946 0.0000000 0.3548986 0.7919088 1.0000000     2 Blond   7
#> 9   Blue  39.222973 0.3698986 0.7167314 0.0000000 0.1769595     2 Black  20
#> 10  Blue 103.868243 0.3698986 0.7167314 0.1869595 0.6555743     2 Brown  84
#> 11  Blue  25.785473 0.3698986 0.7167314 0.6655743 0.7819088     2   Red  17
#> 12  Blue  46.123311 0.3698986 0.7167314 0.7919088 1.0000000     2 Blond  94
#> 13 Hazel  16.966216 0.7317314 0.8817568 0.0000000 0.1769595     2 Black  15
#> 14 Hazel  44.929054 0.7317314 0.8817568 0.1869595 0.6555743     2 Brown  54
#> 15 Hazel  11.153716 0.7317314 0.8817568 0.6655743 0.7819088     2   Red  14
#> 16 Hazel  19.951014 0.7317314 0.8817568 0.7919088 1.0000000     2 Blond  10
#> 17 Green  11.675676 0.8967568 1.0000000 0.0000000 0.1769595     2 Black   5
#> 18 Green  30.918919 0.8967568 1.0000000 0.1869595 0.6555743     2 Brown  29
#> 19 Green   7.675676 0.8967568 1.0000000 0.6655743 0.7819088     2   Red  14
#> 20 Green  13.729730 0.8967568 1.0000000 0.7919088 1.0000000     2 Blond  16
#>    .proportion      .joint  .expected   .residual
#> 1           NA          NA         NA          NA
#> 2           NA          NA         NA          NA
#> 3           NA          NA         NA          NA
#> 4           NA          NA         NA          NA
#> 5   0.30909091 0.114864865  40.135135  4.39839852
#> 6   0.54090909 0.201013514 106.283784  1.23345810
#> 7   0.11818182 0.043918919  26.385135 -0.07497794
#> 8   0.03181818 0.011824324  47.195946 -5.85099741
#> 9   0.09302326 0.033783784  39.222973 -3.06937747
#> 10  0.39069767 0.141891892 103.868243 -1.94947682
#> 11  0.07906977 0.028716216  25.785473 -1.73012546
#> 12  0.43720930 0.158783784  46.123311  7.04959022
#> 13  0.16129032 0.025337838  16.966216 -0.47735203
#> 14  0.58064516 0.091216216  44.929054  1.35328398
#> 15  0.15053763 0.023648649  11.153716  0.85225273
#> 16  0.10752688 0.016891892  19.951014 -2.22784430
#> 17  0.07812500 0.008445946  11.675676 -1.95368354
#> 18  0.45312500 0.048986486  30.918919 -0.34509961
#> 19  0.21875000 0.023648649   7.675676  2.28273672
#> 20  0.25000000 0.027027027  13.729730  0.61269815
```
