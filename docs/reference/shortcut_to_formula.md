# Translate shortcut strings to formulas

Translate shortcut strings to formulas

## Usage

``` r
shortcut_to_formula(shortcut, vars, conds = NULL)
```

## Arguments

- shortcut:

  Character: "independence", "saturated", "conditional", or "equal"

- vars:

  Character vector of margin variable names

- conds:

  Character vector of conditioning variable names (optional)

## Value

Formula object. For "equal" this is `~ 1` in the GLM sense (intercept
only: the same expected frequency in every cell), which is only used
internally; a user formula `~ 1` means the first variable, as in
[`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html).
