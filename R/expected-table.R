# Is `expected` a table of expected frequencies (rather than a model)?
# Tables and arrays with named dimensions, and data frames with a `Freq`
# column, such as as.data.frame(table).
is_expected_table <- function(expected) {
  is.array(expected) || is.table(expected) ||
    (is.data.frame(expected) && "Freq" %in% names(expected))
}

# A table of expected frequencies as a table: data frames with a `Freq`
# column (as.data.frame(table)) are cross-tabulated, arrays become tables.
# The dimensions must be named, to be matched to variables.
as_expected_table <- function(expected) {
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
  expected
}

# Expected frequencies supplied as a table: look them up for each cell of the
# finest cross-classification (`finest`, with the observed counts in `.n`)
# and add `.expected` and `.residual`, like fit_loglinear_model().
# Dimensions of the table are matched to the mosaic variables by name; any
# dimension not in the mosaic is summed over.
expected_from_table <- function(finest, vars, expected, variable_labels = NULL,
                                residuals_type = "pearson") {
  if (residuals_type == "rstandard") {
    check_rstandard_table(expected)
  }
  model_tables <- attr(expected, "ggmosaic_model")  # from a glm
  expected <- as_expected_table(expected)
  dims <- names(dimnames(expected))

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
  margin <- match(labels, dims)
  expected <- margin.table(expected, margin)
  levels_in_table <- dimnames(expected)

  # Look up each cell by position. (Indexing with a character matrix fails
  # with "subscript out of bounds" when a level is absent from the table.)
  index <- matrix(NA_integer_, nrow = nrow(finest), ncol = length(vars))
  unknown <- character()
  for (i in seq_along(vars)) {
    values <- as.character(finest[[vars[i]]])
    if (anyNA(values)) {
      stop("The data has missing values (NA) in '", labels[[i]], "', for ",
           "which the `expected` table has no frequencies. Remove them ",
           "from the data first.", call. = FALSE)
    }
    index[, i] <- match(values, levels_in_table[[i]])
    # A level of the data that the table lacks is allowed only if it is unused
    # (every cell at that level has a zero count, as for a factor with an
    # unused level); such cells get an expected frequency of 0.
    lacking <- is.na(index[, i])
    used <- lacking & !is.na(finest$.n) & finest$.n != 0
    absent <- unique(values[used])
    if (length(absent)) {
      unknown <- c(unknown, sprintf(
        "The `expected` table has no level %s for '%s'",
        paste(sprintf("'%s'", absent), collapse = ", "), labels[[i]]
      ))
    }
  }
  if (length(unknown)) {
    stop(paste(unknown, collapse = "\n"), call. = FALSE)
  }

  unused <- !stats::complete.cases(index)  # cells at a level the table lacks
  index[unused, ] <- 1L  # (any cell; replaced below)

  value <- as.vector(expected[index])
  value[unused] <- 0
  if (anyNA(value)) {
    rows <- which(is.na(value))
    bad <- unique(do.call(paste, c(
      lapply(seq_along(vars), function(i) levels_in_table[[i]][index[rows, i]]),
      sep = ", "
    )))
    stop("The `expected` table has NA for cell(s): ",
         paste(utils::head(bad, 5), collapse = "; "), call. = FALSE)
  }

  finest$.expected <- value
  finest$.residual <- if (residuals_type == "rstandard") {
    res <- numeric(nrow(finest))
    res[!unused] <- model_rstandard(model_tables, margin,
                                    index[!unused, , drop = FALSE],
                                    finest$.n[!unused])
    res
  } else {
    cell_residuals(finest$.n, finest$.expected, residuals_type)
  }
  finest$.residual[unused] <- 0
  # nothing observed and nothing expected: no residual (not an epsilon)
  finest$.residual[!is.na(finest$.n) & finest$.n == 0 & finest$.expected == 0] <- 0
  finest
}


# ---- facets ---------------------------------------------------------------
# The stat works one panel at a time, so with facets each panel needs its own
# expected frequencies: the table restricted to the panel's facet values.
# Summing over the facet variables (as for any dimension outside the mosaic)
# would compare every panel with the pooled table.

# The names that a facet expression uses as data columns: a symbol, `.data$x`
# or `.data[["x"]]` use one; other expressions use the variables among the
# arguments of their calls (not function names, nor `.env` objects). Some may
# be other objects than columns.
facet_expr_columns <- function(expr) {
  if (rlang::is_quosure(expr)) {
    expr <- rlang::quo_get_expr(expr)
  }
  if (is.symbol(expr)) {
    return(if (identical(expr, quote(.data)) || identical(expr, quote(.env))) {
      character()
    } else {
      as.character(expr)
    })
  }
  if (is.call(expr)) {
    # `.env$x` and `.env[["x"]]` are objects, not columns
    if ((identical(expr[[1]], quote(`$`)) || identical(expr[[1]], quote(`[[`))) &&
        identical(expr[[2]], quote(.env))) {
      return(character())
    }
    if (identical(expr[[1]], quote(`$`)) && identical(expr[[2]], quote(.data))) {
      return(as.character(expr[[3]]))
    }
    if (identical(expr[[1]], quote(`[[`)) && identical(expr[[2]], quote(.data)) &&
        is.character(expr[[3]])) {
      return(expr[[3]])
    }
    return(unique(unlist(lapply(as.list(expr)[-1], facet_expr_columns))))
  }
  character()
}

# The single data column that a facet expression is, if it is just a column
# (a symbol, `.data$x` or `.data[["x"]]`): `vars(group = Sex)` is the
# variable Sex, in a layout column called "group".
facet_simple_column <- function(quo) {
  expr <- rlang::quo_get_expr(quo)
  simple <- is.symbol(expr) ||
    (is.call(expr) && length(expr) == 3 &&
       (identical(expr[[1]], quote(`$`)) || identical(expr[[1]], quote(`[[`))) &&
       identical(expr[[2]], quote(.data)))
  columns <- if (simple) facet_expr_columns(expr) else character()
  # `.data[[nm]]`: nm is a variable of the quosure's environment, if it names
  # a single column
  if (simple && is.call(expr) && identical(expr[[1]], quote(`[[`)) &&
      !is.character(expr[[3]])) {
    index <- tryCatch(rlang::eval_tidy(expr[[3]], env = rlang::quo_get_env(quo)),
                      error = function(e) NULL)
    if (is.character(index) && length(index) == 1 && !is.na(index)) {
      return(index)
    }
  }
  if (length(columns) == 1) columns else NULL
}

# The facet variables of a facet, by layout column: for each, the table
# dimension it is matched to (the variable itself when the facet is a plain
# column, as in `vars(group = Sex)`, else the column name), its quosure, and
# whether the facet has margins for it (the "(all)" panels of
# facet_grid(margins = ).
facet_specs <- function(facet) {
  params <- facet$params
  quos <- unlist(lapply(list(params$facets, params$rows, params$cols),
                        as.list), recursive = FALSE)
  if (!length(quos) || is.null(names(quos))) {
    return(list())
  }
  # As in ggplot2, a margin on a variable also marginalises the variables
  # after it in the same direction (rows or cols).
  margins <- params$margins
  may_be_all <- character()
  for (direction in list(params$rows, params$cols)) {
    columns <- names(direction)
    if (isTRUE(margins)) {
      margin_columns <- columns
    } else if (is.character(margins)) {
      margin_columns <- intersect(columns, margins)
    } else {
      margin_columns <- character()
    }
    for (column in margin_columns) {
      may_be_all <- c(may_be_all, columns[seq(match(column, columns), length(columns))])
    }
  }
  specs <- lapply(seq_along(quos), function(i) {
    quo <- quos[[i]]
    column <- names(quos)[[i]]
    dim <- if (rlang::is_quosure(quo)) facet_simple_column(quo) else NULL
    list(
      dim = dim %||% column,
      quo = quo,
      margin = column %in% may_be_all
    )
  })
  stats::setNames(specs, names(quos))
}

# Does a layer's own data have a facet variable? Decided as ggplot2 decides
# (its eval_facet()): ggplot2 repeats the data of a layer in every panel when
# the facet cannot be evaluated in it. A bare column name is looked up in the
# data; any other expression is evaluated in a data mask in which the columns
# that exist elsewhere in the plot (`possible`) but not in this data fail,
# while other names (objects of the environment) resolve as usual. Only that
# missing-column condition, or a NULL value, means absent; any other error is
# the user's and propagates. Nothing is read off the expression's text, so list
# members (`obj$tag`) and branches that are not evaluated play no part.
facet_in_data <- function(quo, data, possible = names(data), have = names(data)) {
  expr <- rlang::quo_get_expr(quo)
  if (rlang::is_quosure(quo) && is.symbol(expr)) {
    return(as.character(expr) %in% have)
  }
  env <- rlang::new_environment(as.list(data))
  missing_columns <- setdiff(possible, have)
  absent <- function(value) {
    rlang::abort("facet variable not in the data",
                 class = "ggmosaic2_missing_facet_var")
  }
  if (length(missing_columns)) {
    rlang::env_bind_active(
      env, !!!stats::setNames(rep(list(absent), length(missing_columns)),
                              missing_columns)
    )
  }
  mask <- rlang::new_data_mask(env)
  mask$.data <- rlang::as_data_pronoun(mask)
  # only a missing column means absent; any other error is the user's
  # (also when another function, such as case_when(), has wrapped it)
  value <- rlang::try_fetch(
    rlang::eval_tidy(quo, mask),
    ggmosaic2_missing_facet_var = function(e) NULL
  )
  !is.null(value)
}

# The facet variables (layout columns) that a layer's own data has; see
# facet_in_data(). `possible` is the plot-wide set of columns, as in
# layout$facet_params$.possible_columns. The layer's `layout` setting (the
# "layout" attribute of its data, as ggplot2 sets it) says which facets
# ggplot2 repeats the data over whatever the data have: all of them for
# "fixed", the column facets of facet_grid() for "fixed_rows", the row facets
# for "fixed_cols". NULL: cannot tell (all are used).
facet_vars_in_data <- function(facet, data, possible = names(data),
                               have = names(data)) {
  specs <- facet_specs(facet)
  if (!length(specs) || !is.data.frame(data)) {
    return(NULL)
  }
  layer_layout <- attr(data, "layout")
  grid <- all(c("rows", "cols") %in% names(facet$params))
  margins <- facet$params$margins
  if (grid && (identical(layer_layout, "fixed_rows") ||
               identical(layer_layout, "fixed_cols")) &&
      (isTRUE(margins) || (is.character(margins) && length(margins)))) {
    stop("A layer with `layout = \"", layer_layout, "\"` cannot have a table ",
         "as `expected` in a facet_grid() with margins: ggplot2 adds the ",
         "margins before it repeats the data. Use a model (a formula or ",
         "shortcut) instead, or `layout = \"fixed\"`, or no margins.",
         call. = FALSE)
  }
  has <- vapply(specs, function(spec) facet_in_data(spec$quo, data, possible, have),
                logical(1))
  if (identical(layer_layout, "fixed")) {
    has[] <- FALSE
  } else if (grid) {
    if (identical(layer_layout, "fixed_rows")) {
      has[intersect(names(facet$params$cols), names(has))] <- FALSE
    } else if (identical(layer_layout, "fixed_cols")) {
      has[intersect(names(facet$params$rows), names(has))] <- FALSE
    }
  }
  names(specs)[has]
}

# What facet_vars_in_data() needs of a layer's data: all of it (a facet
# expression can reach columns in ways that cannot be seen from its text, as in
# `lookup("Sex")`), and the names of the columns. The layer's `layout` setting
# is an attribute of the data. It is held in the layer's queue only for a
# table of expected frequencies in a faceted plot, until compute_statistic()
# takes it; after a build that fails before that, until the next build.
facet_data_needed <- function(data, facet) {
  if (!is.data.frame(data)) {
    return(NULL)
  }
  list(data = data, have = names(data))
}

# Names of the facet variables (layout columns) of a built layout; none
# without facets.
layout_facet_vars <- function(layout) {
  panels <- layout$layout
  vars <- tryCatch(layout$facet$vars(), error = function(e) NULL)
  if (is.null(vars)) {
    bookkeeping <- c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y", "COORD",
                     "AXIS_X", "AXIS_Y")
    vars <- setdiff(names(panels), bookkeeping)
  }
  intersect(vars, names(panels))
}

# `expected` (a table) restricted to a panel: `positions` gives, for each of
# the table dimensions `dims`, the position of the panel's level (NA: the
# dimension is not restricted, as for the "(all)" panels of
# facet_grid(margins = TRUE); 0: the table has no such level, which is all
# right for a panel with no observations: its expected frequencies are 0). The frequencies of the other levels of a
# restricted dimension are set to 0, so summing over it gives the panel's
# slice. All dimensions are kept, because a panel's data keeps every level of
# its facet variable (as empty cells), and when the facet variable is also a
# mosaic variable the lookup needs a value for each of them; dropping the
# dimension to length 1 would leave those empty cells without an expected
# frequency.
slice_expected_table <- function(expected, dims, positions) {
  keep <- array(TRUE, dim(expected))
  all_dims <- names(dimnames(expected))
  for (i in which(!is.na(positions))) {
    keep <- keep & (slice.index(expected, match(dims[[i]], all_dims)) ==
                      positions[[i]])
  }
  expected[!keep] <- 0
  model_tables <- attr(expected, "ggmosaic_model")
  if (!is.null(model_tables)) {
    attr(expected, "ggmosaic_model") <- lapply(model_tables, function(x) {
      x[!keep] <- 0
      x
    })
  }
  expected
}

# `expected` for a layer, given the plot's layout and the layer's data (with
# its PANEL, and the weights, if any): if it is a table and the plot is faceted
# by variables the layer's data has (`present`, as from facet_vars_in_data();
# NULL means all), an object of class "ggmosaic_panel_expected" holding the one
# table and, for each panel with data, where to slice it (the panel's table is
# made by panel_expected(), when needed). Otherwise `expected` is returned
# unchanged.
expected_by_panel <- function(expected, layout, data, present = NULL) {
  if (!is_expected_table(expected)) {
    return(expected)
  }
  facet_vars <- layout_facet_vars(layout)
  if (!is.null(present)) {
    facet_vars <- intersect(facet_vars, present)
  }
  panels <- unique(as.character(data$PANEL))
  if (!length(facet_vars) || !length(panels)) {
    return(expected)
  }

  expected <- as_expected_table(expected)
  specs <- facet_specs(layout$facet)
  dims <- vapply(facet_vars, function(v) specs[[v]]$dim %||% v, character(1))
  margin <- vapply(facet_vars, function(v) isTRUE(specs[[v]]$margin), logical(1))
  table_dims <- names(dimnames(expected))
  absent <- setdiff(dims, table_dims)
  if (length(absent)) {
    stop("With facets, an `expected` table needs a dimension for each facet ",
         "variable that the layer's data has, so that each panel is compared ",
         "with its own expected frequencies. The table has no dimension for ",
         paste(sprintf("'%s'", absent), collapse = ", "),
         ". Its dimensions are: ", paste(table_dims, collapse = ", "), ".",
         call. = FALSE)
  }

  # a panel without observations needs no expected frequencies
  weight <- if (is.null(data$weight)) rep(1, nrow(data)) else data$weight
  empty <- vapply(panels, function(panel) {
    w <- weight[as.character(data$PANEL) == panel]
    all(is.na(w) | w == 0)
  }, logical(1))

  panel_rows <- match(panels, as.character(layout$layout$PANEL))
  positions <- vapply(seq_along(facet_vars), function(j) {
    values <- as.character(layout$layout[[facet_vars[[j]]]][panel_rows])
    position <- match(values, dimnames(expected)[[dims[[j]]]])
    # the "(all)" panels of facet_grid(margins = ) use every level (NA); a
    # category that is really called "(all)" is not one of them
    is_margin <- margin[[j]] & !is.na(values) & values == "(all)"
    missing_level <- is.na(position) & !is_margin
    if (any(missing_level & !empty)) {
      stop("The `expected` table has no level '",
           values[missing_level & !empty][[1]], "' for the facet variable '",
           dims[[j]], "'.", call. = FALSE)
    }
    position[missing_level] <- 0L  # (empty panels: expected frequencies of 0)
    position[is_margin] <- NA_integer_
    position
  }, integer(length(panels)))
  positions <- matrix(positions, nrow = length(panels),
                      dimnames = list(panels, NULL))

  structure(
    list(table = expected, dims = unname(dims), positions = positions),
    class = "ggmosaic_panel_expected"
  )
}

# The `expected` to use for one panel's data (see expected_by_panel()).
panel_expected <- function(expected, data) {
  if (inherits(expected, "ggmosaic_panel_expected")) {
    panel <- as.character(data$PANEL[[1]])
    expected <- slice_expected_table(
      expected$table, expected$dims, expected$positions[panel, ]
    )
  }
  expected
}
