#' Translate a model shortcut to a loglinear model formula
#'
#' The `expected` argument of [geom_mosaic()], [geom_mosaic_text()],
#' [geom_mosaic_jitter()] and [mosaic_settings()] names the loglinear model
#' whose expected frequencies are used for residual shading (or, with
#' `area = "expected"`, for the cell areas). Instead of a formula, it can be
#' one of four shortcut strings. `shortcut_to_formula()` is the internal
#' helper that turns a shortcut into the model formula fitted, as a Poisson
#' GLM, to the cell counts of the mosaic. Users don't need to call it; it is
#' documented to show what each shortcut means.
#'
#' The formulas are model formulas for the cell frequencies, in the
#' notation of [MASS::loglm()]: `+` joins terms and `A:B` is the association
#' between `A` and `B`. A model fits its terms' margins exactly, and the
#' residuals show the association it leaves out. With mosaic variables
#' `A` and `B` (`x = product(A, B)`) and a conditioning variable `C`
#' (`conds = product(C)`):
#'
#' | Shortcut | Formula | Model |
#' |---|---|---|
#' | `"independence"` | `~ A + B + C` | mutual independence: main effects only, no association |
#' | `"conditional"` | `~ A + B + C + A:C + B:C` | `A` and `B` independent within each level of `C` |
#' | `"saturated"` | `~ A * B * C` | all terms; fits exactly, so all residuals are 0 |
#' | `"equal"` | `~ 1` (intercept only) | the same expected frequency in every cell |
#'
#' The shortcuts are not case sensitive and may be abbreviated (`"indep"`).
#' `"conditional"` needs at least one `conds` variable. For other models,
#' give the formula itself, e.g. `expected = ~ A*C + B` (joint independence
#' of `B` from `A` and `C`), or `expected = ~ .^2` (all two-way
#' associations).
#'
#' The formula for `"equal"` is `~ 1` in the GLM sense, an intercept only,
#' and is used only internally. In a formula a user gives as `expected`,
#' `~ 1` means the first variable, as in [MASS::loglm()].
#'
#' @param shortcut Character: `"independence"`, `"conditional"`,
#'   `"saturated"` or `"equal"`.
#' @param vars Character vector of the mosaic (`product()`) variable names.
#' @param conds Character vector of the conditioning variable names
#'   (optional; required for `"conditional"`).
#' @return A formula.
#' @seealso [geom_mosaic()] for formulas and tables as `expected`;
#'   [ipf_steps()] to fit such a model step by step.
#' @examples
#' vars <- c("Hair", "Eye")
#' ggmosaic2:::shortcut_to_formula("independence", vars)
#' ggmosaic2:::shortcut_to_formula("saturated", vars)
#' ggmosaic2:::shortcut_to_formula("conditional", vars, conds = "Sex")
#' ggmosaic2:::shortcut_to_formula("equal", vars)
#'
#' # In a plot: Hair and Eye independent within each Sex
#' library(ggplot2)
#' hec <- as.data.frame(HairEyeColor)
#' ggplot(hec) +
#'   geom_mosaic(aes(x = product(Eye, Hair), conds = product(Sex),
#'                   weight = Freq),
#'               expected = "conditional") +
#'   scale_fill_residual()
#' @keywords internal
shortcut_to_formula <- function(shortcut, vars, conds = NULL) {
  shortcut <- match.arg(tolower(shortcut), mosaic_model_shortcuts)

  all_vars <- c(vars, conds)

  if (shortcut == "equal") {
    # Equal probabilities: every cell has expected frequency N / (number of
    # cells), e.g. H0: pi_1 = ... = pi_k (loglin(margin = list()))
    formula_str <- "~ 1"

  } else if (shortcut == "independence") {
    # Main effects only: ~ A + B + C
    formula_str <- paste("~", paste(all_vars, collapse = " + "))

  } else if (shortcut == "saturated") {
    # All interactions: ~ A * B * C
    formula_str <- paste("~", paste(all_vars, collapse = " * "))

  } else if (shortcut == "conditional") {
    # Conditional independence
    # Margins are independent given conditions
    # ~ marg1 + marg2 + cond + marg1:cond + marg2:cond
    if (length(conds) == 0) {
      stop("'conditional' shortcut requires conditioning variables (use conds aesthetic)",
           call. = FALSE)
    }
    main_effects <- paste(all_vars, collapse = " + ")
    # Create all interactions between margin vars and condition vars
    interactions <- paste(
      apply(expand.grid(vars, conds), 1, paste, collapse = ":"),
      collapse = " + "
    )
    formula_str <- paste("~", main_effects, "+", interactions)
  }

  as.formula(formula_str)
}


#' Build model formula from user specification
#'
#' @param expected Formula, character shortcut, or NULL
#' @param vars Character vector of margin variable names (with prefixes like x__Class)
#' @param conds Character vector of conditioning variable names (optional, with prefixes)
#' @param variable_labels Optional named character vector mapping internal
#'   variable names to their original expressions.
#' @return Formula object or NULL
#' @importFrom stats  as.formula glm poisson predict reformulate setNames terms
#' @keywords internal
build_model_formula <- function(expected, vars, conds = NULL,
                                variable_labels = NULL) {
  # If expected is NULL, no model
  if (is.null(expected)) {
    return(NULL)
  }

  # If expected is already a formula, map it to use internal variable names
  if (is.formula(expected)) {
    # vars and conds contain internal names like ".mosaic_x1" (or, from direct
    # prodcalc() calls, old-style "x__Class")
    all_prefixed_vars <- c(vars, conds)

    if (is.null(variable_labels)) {
      # Backwards-compatible path for direct prodcalc() calls and old-style
      # internal variable names.
      original_names <- strip_mosaic_prefix(all_prefixed_vars)
    } else {
      original_names <- unname(variable_labels[all_prefixed_vars])
      missing_labels <- is.na(original_names)
      original_names[missing_labels] <- all_prefixed_vars[missing_labels]
    }

    # Read the formula once, before terms(), so that terms() only ever sees
    # internal names (and subtraction such as `. - Hair` cancels correctly):
    # numbers are variable positions (as in MASS::loglm() and loglin(),
    # ~ 1 + 2 is ~ A + B, where terms() would read `1` as an intercept), `.`
    # is all the variables, and a variable's public name or expression
    # (`Hair`, `cut(mpg, 3)`, `base::factor(cyl == 4)`) becomes its internal
    # name.
    ordered <- match(mosaic_variable_order(all_prefixed_vars, variable_labels),
                     all_prefixed_vars)
    expected <- number_model_variables(
      expected, all_prefixed_vars[ordered], labels = original_names[ordered]
    )

    trms <- terms(expected)
    formula_terms <- attr(trms, "term.labels")
    if (length(formula_terms) == 0) {
      stop("The `expected` formula has no terms. For the model with equal ",
           "probabilities in all cells, use `expected = \"equal\"`.",
           call. = FALSE)
    }
    unknown <- setdiff(terms_variable_names(trms, in_terms_only = TRUE),
                       all_prefixed_vars)
    if (length(unknown)) {
      stop("Variable '", unknown[1], "' in formula not found in data",
           call. = FALSE)
    }

    # Rebuild formula; the term labels are internal names already
    return(as.formula(paste("~", paste(formula_terms, collapse = " + "))))
  }

  # If expected is a character, treat as shortcut
  if (is.character(expected) && length(expected) == 1) {
    return(shortcut_to_formula(expected, vars, conds))
  }

  # Otherwise, invalid input
  stop("'expected' must be a formula, a character shortcut ('independence', ",
       "'saturated', 'conditional', 'equal'), a table of expected ",
       "frequencies, or NULL", call. = FALSE)
}


#' Fit Poisson GLM and calculate Pearson residuals
#'
#' @param data Data frame with .n column (observed counts)
#' @param vars Character vector of all variable names (margins + conds)
#' @param model_formula Formula for the GLM
#' @return Data frame with added .expected and .residual columns
#' @keywords internal
#' @importFrom dplyr select all_of distinct left_join
fit_loglinear_model <- function(data, vars, model_formula) {
  # Check for reserved column names
  if (any(c(".expected", ".residual") %in% names(data))) {
    warning("Data contains reserved column names (.expected, .residual). ",
            "These will be overwritten.", call. = FALSE)
  }

  # Create aggregated dataset for modeling
  # Select only the variables needed for the model plus observed counts
  mod_data <- data |>
    dplyr::select(dplyr::all_of(c(vars, ".n"))) |>
    dplyr::distinct()

  # Fit Poisson GLM
  tryCatch({
    # Build GLM formula with .n as response
    model_terms <- attr(terms(model_formula), "term.labels")
    if (length(model_terms) == 0) {
      model_terms <- "1"  # equal-probability model, ~ 1
    }
    glm_formula <- reformulate(model_terms, response = ".n")

    # Fit the model. Non-integer counts (from non-integer weights, or frames
    # interpolated between states in an animation) are fine for the fit, but
    # glm()'s AIC calls dpois(), which warns "non-integer x" for every such
    # cell; the AIC is not used here.
    model <- muffle_noninteger_warnings(
      glm(glm_formula, data = mod_data, family = poisson())
    )

    # Calculate expected values (fitted values from the model)
    # Use newdata to ensure we get predictions for all rows, even if some were dropped during fitting
    mod_data$.expected <- predict(model, newdata = mod_data, type = "response")

    # Calculate Pearson residuals with protection against zero expected values
    # Use machine epsilon as minimum to avoid division by zero
    expected_safe <- pmax(mod_data$.expected, .Machine$double.eps)
    mod_data$.residual <- (mod_data$.n - expected_safe) / sqrt(expected_safe)

    # Join the expected values and residuals back to original data
    # Important: Only add .expected and .residual columns, don't modify existing vars
    # Select only the new columns plus join keys from mod_data
    join_data <- mod_data |>
      dplyr::select(dplyr::all_of(c(vars, ".expected", ".residual")))

    # Perform the join
    # The 'by' parameter ensures variable columns are used as keys and not duplicated
    result <- dplyr::left_join(
      data,
      join_data,
      by = vars
    )

    result

  }, error = function(e) {
    warning("Loglinear model fitting failed: ", e$message,
            "\nProceeding without residual shading.", call. = FALSE)
    # On error, set expected = observed and residuals = 0
    data$.expected <- data$.n
    data$.residual <- 0
    data
  })
}


# Evaluate `expr`, dropping only the "non-integer x" warnings of dpois() (see
# fit_loglinear_model()); any other warning still reaches the user.
muffle_noninteger_warnings <- function(expr) {
  withCallingHandlers(expr, warning = function(w) {
    if (grepl("non-integer x", conditionMessage(w), fixed = TRUE)) {
      invokeRestart("muffleWarning")
    }
  })
}

# Character shortcuts accepted by `expected` (layers and mosaic_settings())
mosaic_model_shortcuts <- c("independence", "saturated", "conditional", "equal")

# The mosaic variables in the order that numbers in an `expected` formula
# refer to: the product() variables in order (`.mosaic_x1`, `.mosaic_x2`,
# ...), then the `conds` variables, then any other variables (e.g. one mapped
# only to fill), which also split the cells. Without labels (direct prodcalc()
# calls), the order is margins then conditioning variables.
mosaic_variable_order <- function(all_vars, variable_labels = NULL) {
  if (is.null(variable_labels)) {
    return(all_vars)
  }
  position <- function(prefix) {
    hit <- regmatches(all_vars, regexec(paste0("^[.]mosaic_", prefix, "([0-9]+)$"), all_vars))
    vapply(hit, function(h) if (length(h)) as.numeric(h[2]) else NA_real_, numeric(1))
  }
  x <- position("x")
  cond <- position("cond")
  group <- ifelse(!is.na(x), 1, ifelse(!is.na(cond), 2, 3))
  index <- ifelse(!is.na(x), x, ifelse(!is.na(cond), cond, seq_along(all_vars)))
  all_vars[order(group, index)]
}

# Old-style internal variable names (direct prodcalc() calls) without their
# prefix: "x__fill__Hair" -> "Hair". The longer prefixes come first in the
# pattern, since "x__" alone would also match "x__fill__..." and leave
# "fill__Hair".
strip_mosaic_prefix <- function(x) {
  gsub("^(x__fill__|x__alpha__|x__|conds[0-9]+__)", "", x)
}

# Read the right-hand side of a loglinear model formula as MASS::loglm() does,
# by replacing the shorthands for variables with their names:
#  * numbers are positions of variables: ~ 1*2 + 3 becomes ~ A*B + C. Only
#    direct operands of the formula operators (`+`, `*`, `:`, `-`, `/`,
#    `%in%`) and of parentheses, and the base of `^`, are read this way,
#    never the exponent (`(1 + 2 + 3)^2`) or the arguments of any other call,
#    so a computed variable such as `cut(mpg, 3)` or `factor(cyl == 4)` is
#    left alone.
#  * `.` is all the variables, as in glm() and MASS::loglm(): `~ .` is the
#    main effects `~ A + B + C` (independence) and `~ .^2` is
#    `~ (A + B + C)^2`, all terms up to order 2.
#  * with `labels` (the public name or expression of each variable, parallel
#    to `variables`), an operand that is a variable's label is replaced by
#    that variable, e.g. `cut(mpg, 3)` or `base::factor(cyl == 4)`.
# Variables are substituted as symbols, so names need not be syntactic.
# `context` fits the error message to the caller.
number_model_variables <- function(formula, variables,
                                   context = c("layer", "ipf"),
                                   labels = NULL) {
  context <- match.arg(context)
  n <- length(variables)
  symbols <- lapply(variables, as.name)
  all_terms <- Reduce(function(a, b) call("+", a, b), symbols)
  operators <- c("+", "*", ":", "-", "/", "%in%", "(")
  # Redundant parentheses around a variable do not make it another variable:
  # `product((cut(mpg, 3)), gear)` is labelled "(cut(mpg, 3))", which is
  # `cut(mpg, 3)` in a formula (the formula side is read through `(` by the
  # walker below). Labels that are not wrapped, and wrapped bare symbols, are
  # kept as they are.
  strip_parentheses <- function(label) {
    parsed <- tryCatch(str2lang(label), error = function(e) NULL)
    if (!is.call(parsed) || !identical(parsed[[1]], as.name("("))) return(label)
    while (is.call(parsed) && identical(parsed[[1]], as.name("(")) &&
           length(parsed) == 2L) {
      parsed <- parsed[[2]]
    }
    # A bare symbol inside could be a column literally named "(Hair)" (a
    # backticked name is labelled by its name), so only calls are unwrapped.
    if (!is.call(parsed)) return(label)
    paste(deparse(parsed, width.cutoff = 500L), collapse = " ")
  }
  if (!is.null(labels)) {
    labels <- vapply(labels, strip_parentheses, character(1), USE.NAMES = FALSE)
  }
  # rlang::as_label() cuts long calls, leaving a bare `...` where the rest was
  # (`factor(...)`, `base::factor(...)`, `... + y`, `{ ... }`), so such a label
  # may stand for several different variables and can't be matched to an
  # expression. A name that merely contains dots (`Eye...colour`, or a string
  # such as `x[["a...b"]]`) is not abbreviated.
  is_abbreviated <- function(label) {
    parsed <- tryCatch(str2lang(label), error = function(e) NULL)
    !is.null(parsed) && "..." %in% all.names(parsed)
  }
  abbreviated <- if (is.null(labels)) logical() else {
    vapply(labels, is_abbreviated, logical(1), USE.NAMES = FALSE)
  }
  by_position <- function(hits, text) {
    stop("`expected` refers to the variable `", text, "` by a name that is ",
         "abbreviated or shared by several variables (positions ",
         paste(hits, collapse = ", "), "). Refer to it by position instead, ",
         "e.g. `~ 1 + 2`.", call. = FALSE)
  }
  as_variable <- function(e) {
    if (is.null(labels)) return(NULL)
    # Operators are not variables, except that a parenthesised expression may
    # be a variable's exact label, e.g. `(cyl)` mapped in product()
    if (is.call(e) && is.name(e[[1]]) &&
        as.character(e[[1]]) %in% setdiff(operators, "(")) return(NULL)
    text <- if (is.name(e)) as.character(e) else {
      paste(deparse(e, width.cutoff = 500L), collapse = " ")
    }
    # An exact match of the full text of a variable that is not abbreviated
    hits <- which(labels == text & !abbreviated)
    if (length(hits) == 0L) {
      # The same expression as rlang::as_label() prints it (e.g. a `.data$x`
      # label), still only for labels that are not abbreviated
      hits <- which(labels == rlang::as_label(e) & !abbreviated)
    }
    if (length(hits) == 1L) return(symbols[[hits]])
    if (length(hits) > 1L) by_position(hits, text)
    # Does the expression match only through an abbreviated label?
    cut_hits <- which(abbreviated & labels %in% c(text, rlang::as_label(e)))
    if (length(cut_hits)) by_position(cut_hits, text)
    NULL
  }
  replace <- function(e) {
    if (is.numeric(e) && length(e) == 1L) {
      if (e != round(e) || e < 1 || e > n) {
        stop("`", if (context == "ipf") "formula" else "expected",
             "` refers to variable ", e, ", but the ",
             if (context == "ipf") "table has " else "mosaic has ",
             n, " variable", if (n != 1) "s", ". ",
             if (context == "ipf") {
               "For equal probabilities in all cells, use `formula = list()`."
             } else {
               "For equal probabilities in all cells, use `expected = \"equal\"`."
             }, call. = FALSE)
      }
      return(symbols[[e]])
    }
    if (is.name(e) && identical(e, as.name("."))) {
      if (n == 0L) return(e)
      # `.` is the sum of all variables, as in glm() and MASS::loglm()
      return(call("(", all_terms))
    }
    var <- as_variable(e)
    if (!is.null(var)) return(var)
    if (is.call(e) && is.name(e[[1]])) {
      op <- as.character(e[[1]])
      if (op == "^" && length(e) == 3L) {
        e[[2]] <- replace(e[[2]])
        # terms() rejects a power of 1, which is the base itself
        if (identical(e[[3]], 1) || identical(e[[3]], 1L)) return(e[[2]])
      } else if (op %in% operators && length(e) > 1L) {
        for (i in 2:length(e)) {
          e[[i]] <- replace(e[[i]])
        }
      }
    }
    e
  }
  rhs <- length(formula)
  formula[[rhs]] <- replace(formula[[rhs]])
  formula
}

# Plain names of the variables of a terms object (terms() gives non-syntactic
# names with backticks); with `in_terms_only`, only those that appear in a
# term, leaving out any response.
terms_variable_names <- function(trms, in_terms_only = FALSE) {
  vars <- vapply(
    as.list(attr(trms, "variables"))[-1],
    function(v) if (is.name(v)) as.character(v) else paste(deparse(v), collapse = " "),
    character(1)
  )
  factors <- attr(trms, "factors")
  if (in_terms_only) {
    if (length(factors) == 0) return(character(0))
    vars <- vars[rowSums(factors) > 0]
  }
  vars
}
