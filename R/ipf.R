#' Iterative proportional fitting, step by step
#'
#' Fits a loglinear model to a contingency table by iterative proportional
#' fitting (IPF), as [stats::loglin()] does, but keeps the fitted table after
#' every step, where one step rescales the fit to match one of the model's
#' margins. The steps can be drawn as expected-area mosaics
#' (`geom_mosaic(expected = <table>, area = "expected")`) to show the fit
#' developing: in the "pressure" model of Friendly (1995), each step frees one
#' set of partitions and lets that margin come to balance, and G² (the energy
#' needed to hold the partitions) falls.
#'
#' @param table The data, in any of the three forms of frequency data: a
#'   contingency table (a `table` or array with named `dimnames`, e.g.
#'   [HairEyeColor]); a data frame in frequency form, with one row per cell
#'   and a column of counts (e.g. `as.data.frame(HairEyeColor)`); or a data
#'   frame in case form, with one row per observation. In a data frame, the
#'   counts are the column named on the left of `formula` (`Freq ~ Hair +
#'   Eye`), otherwise a column `Freq` if there is one; without either, each
#'   row counts once. As in [MASS::loglm()], the table has only the
#'   variables in the model; other columns are summed over. Variable numbers
#'   in `formula`, and `.`, refer to all the columns except the counts.
#' @param formula The loglinear model, as for [MASS::loglm()]: variables by
#'   name or by position (`~ Hair*Eye + Sex` or `~ 1*2 + 3`); `.` stands for
#'   all the variables, as in [stats::glm()]: `~ .` is mutual independence
#'   and `~ .^2` fits all two-way margins. A left-hand side only names the
#'   counts in a data frame, and is otherwise ignored. Alternatively, a
#'   list of margins, each a character vector of variable names, as for the
#'   `margin` argument of [stats::loglin()]. An empty `list()` is the
#'   equal-probability model: the starting table, with no steps.
#' @param eps,iter Convergence, as in [stats::loglin()]: stop after the first
#'   cycle (one step for each margin) in which no fitted margin differed from
#'   the observed margin by more than `eps`, or after `iter` cycles.
#'
#' @details
#' The margins fitted are the model's generating class (its highest-order
#' terms), in the order [MASS::loglm()] uses: lower-order margins first. IPF
#' starts from a table with all cells equal (step 0), so the first steps go
#' from the equal-probability model towards the model fitted. The final fit
#' agrees with [stats::loglin()] and [MASS::loglm()] with the same `eps` and
#' `iter`.
#'
#' For models with a closed-form fit (e.g. mutual or joint independence), the
#' first cycle reaches the fit exactly; a second cycle confirms convergence.
#'
#' @return An object of class `"ipf_steps"`, a list with:
#'   \describe{
#'     \item{`steps`}{A data frame with one row per step: `step` (0 for the
#'       start), `cycle`, `margin` (the margin just fitted, e.g.
#'       `"Hair:Eye"`), `G2` and `X2` (likelihood-ratio and Pearson
#'       chi-square of the fit at that step, leaving out cells with a zero
#'       fit), and `deviation` (the largest
#'       difference between the fitted and observed margin before the step).}
#'     \item{`fits`}{A list of fitted tables, `fits[[k + 1]]` for step `k`.}
#'     \item{`margins`}{The margins fitted, a list of character vectors.}
#'     \item{`table`}{The observed table.}
#'     \item{`converged`, `cycles`}{Whether IPF converged, and the number of
#'       cycles run.}
#'   }
#'
#' @references Friendly, M. (1995). Conceptual and visual models for
#'   categorical data. *The American Statistician*, 49(2), 153–160.
#'   \doi{10.1080/00031305.1995.10476134}
#'
#' @seealso [stats::loglin()], [MASS::loglm()], [geom_mosaic()]
#' @importFrom MASS loglm
#' @export
#' @examples
#' # No three-way interaction: no closed form, so IPF iterates
#' steps <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
#' steps
#'
#' # The fit after the first step, which matches the Hair x Eye margin
#' ftable(steps$fits[[2]])
#'
#' # The same from a data frame in frequency form
#' hec <- as.data.frame(HairEyeColor)
#' ipf_steps(hec, Freq ~ (Hair + Eye + Sex)^2)$cycles
#'
#' # Draw a step as an expected-area mosaic with the observations as points
#' ggplot(hec, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
#'   geom_mosaic(expected = steps$fits[[2]], area = "expected",
#'               jitter = TRUE, jitter_colour = "black", seed = 1995) +
#'   scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4)) +
#'   labs(subtitle = "After step 1: Hair x Eye balanced") +
#'   theme_mosaic()
ipf_steps <- function(table, formula, eps = 0.1, iter = 20L) {
  from_data <- is.data.frame(table)
  if (from_data) {
    table <- ipf_table(table, formula)
  }
  table <- as.table(table)
  varnames <- names(dimnames(table))
  if (is.null(varnames) || any(!nzchar(varnames))) {
    stop("`table` needs named dimensions.", call. = FALSE)
  }
  margins <- if (is.list(formula)) {
    lapply(formula, function(m) if (is.numeric(m)) varnames[m] else m)
  } else {
    ipf_margins(formula, varnames)
  }
  unknown <- setdiff(unlist(margins), varnames)
  if (length(unknown)) {
    stop("Variable(s) not in the table: ", paste(unknown, collapse = ", "),
         call. = FALSE)
  }
  if (from_data && length(margins)) {
    # as loglm(formula, data): a data frame gives a table of the model's
    # variables only, summed over the other columns
    keep <- varnames[varnames %in% unlist(margins)]
    if (length(keep) < length(varnames)) {
      table <- margin.table(table, keep)
      varnames <- keep
    }
  }
  margin_labels <- vapply(margins, paste, character(1), collapse = ":")

  fit <- table
  fit[] <- sum(table) / length(table)
  fits <- list(fit)
  info <- data.frame(step = 0L, cycle = 0L, margin = "start",
                     t(ipf_fit_stats(table, fit)), deviation = NA_real_)

  converged <- length(margins) == 0
  cycle <- 0L
  while (!converged && cycle < iter) {
    cycle <- cycle + 1L
    cycle_dev <- 0
    for (k in seq_along(margins)) {
      idx <- match(margins[[k]], varnames)
      observed <- apply(table, idx, sum)
      fitted <- apply(fit, idx, sum)
      deviation <- max(abs(fitted - observed))
      cycle_dev <- max(cycle_dev, deviation)
      ratio <- ifelse(fitted > 0, observed / fitted, 0)
      fit <- sweep(fit, idx, ratio, "*", check.margin = FALSE)

      fits[[length(fits) + 1L]] <- fit
      info <- rbind(info, data.frame(
        step = nrow(info), cycle = cycle, margin = margin_labels[k],
        t(ipf_fit_stats(table, fit)), deviation = deviation
      ))
    }
    converged <- cycle_dev < eps
  }

  structure(
    list(steps = info, fits = fits, margins = margins, table = table,
         converged = converged, cycles = cycle),
    class = "ipf_steps"
  )
}

#' @export
print.ipf_steps <- function(x, ...) {
  cat("IPF for margins {",
      paste(vapply(x$margins, paste, character(1), collapse = ":"),
            collapse = ", "),
      "}: ", x$cycles, " cycles, ",
      if (x$converged) "converged" else "NOT converged", "\n", sep = "")
  print(x$steps, digits = 4, row.names = FALSE)
  invisible(x)
}

# Generating class of a loglinear model formula, as in MASS::loglm1.default():
# a list of character vectors of variable names, lowest order first.
ipf_margins <- function(formula, varnames) {
  if (length(formula) == 3L) {
    formula <- formula[-2L]  # the response only names the counts
  }
  formula <- number_model_variables(formula, varnames, context = "ipf")
  trms <- stats::terms(formula)
  factors <- attr(trms, "factors") > 0
  if (length(factors) == 0) {
    return(list())  # no terms: the equal-probability model
  }
  # Names that are not syntactic (`Hair Colour`) come back from terms() with
  # backticks (as deparsed): use the plain names of the variables.
  rownames(factors) <- terms_variable_names(trms)
  unknown <- setdiff(rownames(factors), varnames)
  if (length(unknown)) {
    stop("Variable(s) not in the table: ", paste(unknown, collapse = ", "),
         call. = FALSE)
  }
  factors <- factors[, order(colSums(factors)), drop = FALSE]
  nt <- ncol(factors)
  ff <- crossprod(factors)
  keep <- rep(TRUE, nt)
  j <- 0L
  while ((j <- j + 1L) < nt) {
    keep[j] <- ff[j, j] > max(ff[j, (j + 1L):nt])
  }
  factors <- factors[, keep, drop = FALSE]
  lapply(seq_len(ncol(factors)), function(k) rownames(factors)[factors[, k]])
}

# A data frame in frequency or case form as a contingency table: the counts
# are the formula's response, else a column `Freq`, else one per row; every
# other column is a dimension.
ipf_table <- function(data, formula) {
  count <- NULL
  if (inherits(formula, "formula") && length(formula) == 3L) {
    count <- all.vars(formula[[2L]])
    if (length(count) != 1L || !count %in% names(data)) {
      stop("The left-hand side of `formula` must name the column of counts ",
           "in `table`.", call. = FALSE)
    }
  } else if ("Freq" %in% names(data)) {
    count <- "Freq"
  }
  factors <- setdiff(names(data), count)
  if (length(factors) == 0L) {
    stop("`table` has no columns besides the counts.", call. = FALSE)
  }
  tab <- stats::xtabs(
    stats::reformulate(sprintf("`%s`", factors), response = count),
    data = data
  )
  attr(tab, "call") <- NULL
  class(tab) <- "table"
  tab
}

# Goodness of fit of `fit` to `table`
ipf_fit_stats <- function(table, fit) {
  # Cells with fit 0 (from a zero observed margin) also have table 0: they
  # add nothing to either statistic, and would give 0/0 in X2.
  pos <- table > 0 & fit > 0
  fitted <- fit > 0
  c(G2 = 2 * sum(table[pos] * log(table[pos] / fit[pos])),
    X2 = sum((table[fitted] - fit[fitted])^2 / fit[fitted]))
}

# Cycles worth animating: the leading cycles in which G2 falls by at least
# `tol` (a fraction of the G2 at the end of the cycle). Later cycles still
# move the fit, but too little to see. Always at least one cycle.
ipf_visible_cycles <- function(steps, tol = 0.01) {
  d <- steps$steps
  if (steps$cycles == 0) return(0L)
  drop <- vapply(seq_len(steps$cycles), function(cy) {
    before <- d$G2[max(d$step[d$cycle < cy]) + 1L]
    after <- d$G2[max(d$step[d$cycle == cy]) + 1L]
    (before - after) / max(after, 1e-8)
  }, numeric(1))
  visible <- which(drop < tol)[1] - 1L
  if (is.na(visible)) visible <- steps$cycles
  max(1L, visible)
}
