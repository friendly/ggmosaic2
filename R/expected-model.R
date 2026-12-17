# A fitted model given as `expected` becomes a table of expected frequencies
# (see expected-table.R) when the layer or the settings are created, so that
# facets, `area = "expected"` and mosaic_animate() treat it as any other
# table. Anything else is returned unchanged.
resolve_expected_model <- function(expected) {
  if (inherits(expected, "glm")) {  # and gnm
    expected_from_glm(expected)
  } else if (inherits(expected, "loglm")) {
    expected_from_loglm(expected)
  } else {
    expected
  }
}

# `expected` argument of the layer constructors: inherit from
# mosaic_settings() when omitted.
mosaic_expected_param <- function(expected, expected_missing) {
  if (expected_missing) .mosaic_inherit_setting else resolve_expected_model(expected)
}

expected_from_loglm <- function(model) {
  fit <- model$fitted
  if (is.null(fit)) {
    # fitted() refits (and cat()s a message), which needs the data
    utils::capture.output(
      fit <- tryCatch(stats::fitted(model), error = function(e) {
        stop("Cannot get the fitted frequencies of the loglm() model given as ",
             "`expected` (", conditionMessage(e), "). Fit it with ",
             "`fitted = TRUE`.", call. = FALSE)
      })
    )
  }
  as.table(fit)
}

# The fitted frequencies of a Poisson glm() or gnm(), cross-classified by the
# variables of its data. Cells that were left out of the fit (by `subset` or
# zero weights) are taken as fitted exactly: their expected frequency is the
# observed one, which is 0 for structural zeros.
#
# The attribute "ggmosaic_model" holds tables, of the same dimensions, for
# `residuals_type = "rstandard"`: the standardized residuals, the observed
# frequencies, and the number of rows of the data in each cell.
expected_from_glm <- function(model) {
  if (!model$family$family %in% c("poisson", "quasipoisson")) {
    stop("A model given as `expected` must be a model for frequencies, with ",
         "`family = poisson`, not ", model$family$family, ". For other models, ",
         "give a table of expected frequencies.", call. = FALSE)
  }
  weights <- model$prior.weights
  if (!is.null(weights) && !all(weights %in% c(0, 1))) {
    stop("A model given as `expected` cannot have prior weights other than 0 ",
         "and 1. Give a table of expected frequencies instead.", call. = FALSE)
  }

  formula <- stats::formula(model)
  data <- model$data
  if (is.environment(data) || is.null(data)) {
    data <- stats::get_all_vars(formula, environment(formula))
  }
  data <- as.data.frame(data)

  # rows of the data that were fitted, by row name
  fit <- model$fitted.values
  rows <- match(names(fit), rownames(data))
  if (length(fit) != length(rows) || anyNA(rows)) {
    stop("Cannot match the fitted values of the model given as `expected` to ",
         "its data. Give a table of expected frequencies instead.",
         call. = FALSE)
  }
  observed <- as.vector(eval(formula[[2]], data, environment(formula)))
  expected <- observed
  expected[rows] <- fit
  rstandard <- numeric(nrow(data))
  # by name: with na.exclude, rstandard() has the omitted rows as well
  rstandard[rows] <- standardized_residuals(model)[names(fit)]
  if (!is.null(weights)) {
    excluded <- rows[weights == 0]
    expected[excluded] <- observed[excluded]
    rstandard[excluded] <- 0
  }

  used <- !is.na(observed) & !is.na(expected)
  vars <- model_table_variables(data[used, , drop = FALSE], formula)
  factors <- lapply(data[vars], as.factor)
  if (prod(vapply(factors, nlevels, integer(1))) > 1e6) {
    stop("The data of the model given as `expected` have too many ",
         "combinations of ", paste(vars, collapse = ", "), ". Give a table of ",
         "expected frequencies instead, e.g. ",
         "`xtabs(fitted(model) ~ A + B, data = )`.", call. = FALSE)
  }
  factors <- lapply(factors, `[`, used)
  tabulate_cells <- function(x) {
    as.table(tapply(x[used], factors, sum, default = 0))
  }

  structure(
    tabulate_cells(expected),
    ggmosaic_model = list(
      rstandard = tabulate_cells(rstandard),
      observed = tabulate_cells(observed),
      rows = tabulate_cells(rep(1, nrow(data)))
    )
  )
}

# The variables that classify the frequencies in a model's data: all the
# categorical ones, whether or not they are in the model, and numeric ones
# that are in it (such as scores or years), but not the response.
model_table_variables <- function(data, formula) {
  candidates <- setdiff(names(data), all.vars(formula[[2]]))
  in_model <- all.vars(formula[[3]])
  keep <- vapply(candidates, function(v) {
    x <- data[[v]]
    is.null(dim(x)) && !anyNA(x) &&
      (is.factor(x) || is.character(x) || is.logical(x) || v %in% in_model)
  }, logical(1))
  vars <- candidates[keep]
  if (!length(vars)) {
    stop("The data of the model given as `expected` have no classifying ",
         "variables.", call. = FALSE)
  }
  vars
}

# Standardized Pearson residuals of a glm or gnm ("adjusted" residuals), for
# `residuals_type = "rstandard"`. The type is given explicitly because the
# default of rstandard() for a glm changed from deviance to Pearson (between R
# 4.5.2 and 4.6.1), and the gnm method has deviance residuals only. A cell
# fitted exactly has leverage 1, giving 0/0 or n/0: no residual.
standardized_residuals <- function(model) {
  res <- if (inherits(model, "gnm")) {
    leverage <- stats::hatvalues(model)
    leverage[leverage > 1 - 1e-8] <- 1  # (1 only up to rounding)
    res <- stats::residuals(model, type = "pearson")[names(leverage)]
    ifelse(leverage == 1, 0,
           res / sqrt(summary(model)$dispersion * (1 - leverage)))
  } else {
    suppressWarnings(stats::rstandard(model, type = "pearson"))
  }
  res[!is.finite(res)] <- 0
  res
}

# Can `residuals_type = "rstandard"` be used with `expected`, a table?
check_rstandard_table <- function(expected) {
  if (is.null(attr(expected, "ggmosaic_model"))) {
    stop('`residuals_type = "rstandard"` needs a model fitted to the data, ',
         "for the leverages, so it cannot be used when `expected` is a table ",
         'or a loglm() model. Use "pearson" or "deviance", or give the model ',
         "as a formula or a glm().", call. = FALSE)
  }
}

# The standardized residuals of a glm for the cells `index` of a mosaic, whose
# variables are the dimensions `margin` of the model's table. They belong to
# the cells the model was fitted to, so each mosaic cell must be one of those,
# with the same observed frequency `n`.
model_rstandard <- function(tables, margin, index, n) {
  cells <- lapply(tables, function(x) as.vector(margin.table(x, margin)[index]))
  if (any(cells$rows > 1)) {
    stop('`residuals_type = "rstandard"` needs a mosaic of all the variables ',
         "that classify the data of the model given as `expected`, with one ",
         'row of data for each cell. Use "pearson" or "deviance" instead.',
         call. = FALSE)
  }
  if (!isTRUE(all.equal(cells$observed, as.vector(n)))) {
    stop('`residuals_type = "rstandard"` needs the model given as `expected` ',
         "to be fitted to the frequencies shown in the mosaic. Use \"pearson\" ",
         'or "deviance" instead.', call. = FALSE)
  }
  cells$rstandard
}
