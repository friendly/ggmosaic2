#' Translate shortcut strings to formulas
#'
#' @param shortcut Character: "independence", "saturated", "conditional", or
#'   "equal"
#' @param vars Character vector of margin variable names
#' @param conds Character vector of conditioning variable names (optional)
#' @return Formula object. For "equal" this is \code{~ 1} in the GLM sense
#'   (intercept only: the same expected frequency in every cell), which is
#'   only used internally; a user formula \code{~ 1} means the first
#'   variable, as in \code{MASS::loglm()}.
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

  # If expected is already a formula, map it to use prefixed variable names
  if (is.formula(expected)) {
    # Create a mapping from original names to prefixed names
    # vars and conds contain prefixed names like "x__Class", "x__Sex"
    # We need to strip prefixes to match against user's formula terms
    all_prefixed_vars <- c(vars, conds)

    # As in MASS::loglm() and loglin(), numbers in the formula are variable
    # positions: ~ 1 + 2 is ~ A + B. Replace them by the internal names
    # before terms(), which would otherwise read `1` as an intercept.
    expected <- number_model_variables(
      expected,
      mosaic_variable_order(all_prefixed_vars, variable_labels)
    )

    # Extract the formula terms (variable names from user's formula)
    formula_terms <- attr(terms(expected), "term.labels")
    if (length(formula_terms) == 0) {
      stop("The `expected` formula has no terms. For the model with equal ",
           "probabilities in all cells, use `expected = \"equal\"`.",
           call. = FALSE)
    }

    if (is.null(variable_labels)) {
      # Backwards-compatible path for direct prodcalc() calls and old-style
      # internal variable names.
      original_names <- strip_mosaic_prefix(all_prefixed_vars)
    } else {
      original_names <- unname(variable_labels[all_prefixed_vars])
      missing_labels <- is.na(original_names)
      original_names[missing_labels] <- all_prefixed_vars[missing_labels]
    }

    # Create mapping: original_name -> prefixed_name. Internal names map to
    # themselves (they come from numbered terms, see above).
    name_map <- c(
      setNames(all_prefixed_vars, original_names),
      setNames(all_prefixed_vars, all_prefixed_vars)
    )

    # Map each term in the user's formula
    # Terms can be simple (e.g., "Class") or interactions (e.g., "Class:Sex")
    mapped_terms <- sapply(formula_terms, function(term) {
      # Split by : for interactions
      if (grepl(":", term)) {
        parts <- strsplit(term, ":")[[1]]
        mapped_parts <- sapply(parts, function(p) {
          p_trimmed <- trimws(p)
          if (p_trimmed %in% names(name_map)) {
            name_map[[p_trimmed]]
          } else {
            stop("Variable '", p_trimmed, "' in formula not found in data", call. = FALSE)
          }
        })
        paste(mapped_parts, collapse = ":")
      } else {
        # Simple term
        term_trimmed <- trimws(term)
        if (term_trimmed %in% names(name_map)) {
          name_map[[term_trimmed]]
        } else {
          stop("Variable '", term_trimmed, "' in formula not found in data", call. = FALSE)
        }
      }
    })

    # Rebuild formula with mapped names
    new_formula_str <- paste("~", paste(mapped_terms, collapse = " + "))
    return(as.formula(new_formula_str))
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


# Is `expected` a table of expected frequencies (rather than a model)?
# Tables and arrays with named dimensions, and data frames with a `Freq`
# column, such as as.data.frame(table).
is_expected_table <- function(expected) {
  is.array(expected) || is.table(expected) ||
    (is.data.frame(expected) && "Freq" %in% names(expected))
}

# Expected frequencies supplied as a table: look them up for each cell of the
# finest cross-classification (`finest`, with the observed counts in `.n`)
# and add `.expected` and `.residual`, like fit_loglinear_model().
# Dimensions of the table are matched to the mosaic variables by name; any
# dimension not in the mosaic is summed over.
expected_from_table <- function(finest, vars, expected, variable_labels = NULL) {
  if (is.data.frame(expected)) {
    factors <- setdiff(names(expected), "Freq")
    expected <- stats::xtabs(
      stats::reformulate(sprintf("`%s`", factors), response = "Freq"),
      data = expected
    )
  }
  expected <- as.table(expected)
  dims <- names(dimnames(expected))
  if (is.null(dims) || any(!nzchar(dims))) {
    stop("A table given as `expected` needs named dimensions ",
         "(e.g. names(dimnames(x)) <- c(\"Hair\", \"Eye\")).", call. = FALSE)
  }

  labels <- if (is.null(variable_labels)) {
    stats::setNames(strip_mosaic_prefix(vars), vars)
  } else {
    variable_labels[vars]
  }
  labels[is.na(labels)] <- vars[is.na(labels)]
  missing_dims <- setdiff(labels, dims)
  if (length(missing_dims)) {
    stop("The `expected` table has no dimension for ",
         paste(sprintf("'%s'", missing_dims), collapse = ", "),
         ". Its dimensions are: ", paste(dims, collapse = ", "), ".",
         call. = FALSE)
  }

  # sum over dimensions that are not in the mosaic, in mosaic variable order
  expected <- margin.table(expected, match(labels, dims))

  index <- vapply(vars, function(v) as.character(finest[[v]]),
                  character(nrow(finest)))
  index <- matrix(index, nrow = nrow(finest))
  value <- expected[index]
  if (anyNA(value)) {
    bad <- unique(apply(index[is.na(value), , drop = FALSE], 1, paste,
                        collapse = ", "))
    stop("The `expected` table has no value for cell(s): ",
         paste(utils::head(bad, 5), collapse = "; "), call. = FALSE)
  }

  finest$.expected <- as.vector(value)
  expected_safe <- pmax(finest$.expected, .Machine$double.eps)
  finest$.residual <- (finest$.n - expected_safe) / sqrt(expected_safe)
  finest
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

    # Fit the model
    model <- glm(glm_formula, data = mod_data, family = poisson())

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

# Replace numbers in the right-hand side of a model formula by the names of
# the variables at those positions, as MASS::loglm() reads them: ~ 1*2 + 3
# becomes ~ A*B + C. Exponents (`(1 + 2 + 3)^2`) are left as they are.
# `context` only words the error for a number that names no variable:
# "expected" for the layers' `expected = `, "ipf" for ipf_steps().
number_model_variables <- function(formula, variables,
                                   context = c("expected", "ipf")) {
  context <- match.arg(context)
  replace <- function(e) {
    if (is.numeric(e) && length(e) == 1L) {
      if (e != round(e) || e < 1 || e > length(variables)) {
        n <- paste0(length(variables), " variable",
                    if (length(variables) != 1) "s")
        if (context == "ipf") {
          stop("`formula` refers to variable ", e, ", but the table has ", n,
               ". For equal probabilities in all cells, use ",
               "`formula = list()`.", call. = FALSE)
        }
        stop("`expected` refers to variable ", e, ", but the mosaic has ", n,
             ". For equal probabilities in all cells, use ",
             "`expected = \"equal\"`.", call. = FALSE)
      }
      return(as.name(variables[[e]]))
    }
    if (is.call(e)) {
      if (identical(e[[1]], as.name("^"))) {
        e[[2]] <- replace(e[[2]])
      } else if (length(e) > 1) {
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
