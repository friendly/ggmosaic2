# Iterative proportional fitting, one margin at a time, keeping every step.
#
# stats::loglin() runs IPF in C (C_LogLin) and returns only the final fit, so
# this is a small R version that records the fitted table after each margin
# adjustment, for animating the pressure model (Friendly 1995, sec. 3.2,
# eq. 3): each step frees one set of partitions and lets that margin balance.
#
# The margins and their order follow MASS::loglm(): the formula's terms are
# reduced to the generating class (highest-order terms not contained in
# another term), sorted by order. Variables may be named or numbered, as in
# loglm(): ~ 1*2 + 3 is ~ Hair*Eye + Sex for HairEyeColor.
#
#   source("dev/ipf.R")
#   steps <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
#   steps            # one row per step: cycle, margin, G2, X2, deviation
#   steps$fits[[3]]  # the fitted table after step 2 (fits[[1]] is the start)

# Generating class of a loglinear model formula, as in MASS::loglm1.default():
# a list of character vectors of variable names, lowest order first.
ipf_margins <- function(formula, varnames) {
  formula <- ggmosaic2:::number_model_variables(formula, varnames)
  trms <- stats::terms(formula)
  factors <- attr(trms, "factors") > 0
  if (length(factors) == 0) {
    return(list())  # no terms: the equal-probability model
  }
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

# Goodness of fit of `fit` to `table`
ipf_fit_stats <- function(table, fit) {
  pos <- table > 0 & fit > 0
  c(G2 = 2 * sum(table[pos] * log(table[pos] / fit[pos])),
    X2 = sum((table - fit)^2 / fit))
}

# IPF with every step kept.
#   table    a contingency table (array with named dimnames)
#   formula  loglinear model, as for MASS::loglm(); or a list of margins
#   eps, iter  convergence, as loglin(): stop after the first cycle in which
#            no fitted margin differs from its observed margin by more than
#            `eps`, or after `iter` cycles
# Step 0 is the start: all cells equal (scaled to the table total), the
# equal-probability model. Each later step adjusts one margin.
ipf_steps <- function(table, formula, eps = 0.1, iter = 20L) {
  table <- as.table(table)
  varnames <- names(dimnames(table))
  margins <- if (is.list(formula)) formula else ipf_margins(formula, varnames)
  margin_labels <- vapply(margins, paste, character(1), collapse = ":")

  fit <- array(sum(table) / length(table), dim(table), dimnames(table))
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

print.ipf_steps <- function(x, ...) {
  cat("IPF:", length(x$margins), "margins (",
      paste(vapply(x$margins, paste, character(1), collapse = ":"),
            collapse = ", "),
      "),", x$cycles, "cycles,", if (x$converged) "converged" else "NOT converged",
      "\n")
  print(x$steps, digits = 4, row.names = FALSE)
  invisible(x)
}

# Cycles worth animating: the leading cycles in which G2 falls by at least
# `tol` (a fraction of the G2 at the end of the cycle). Later cycles still
# move the fit, but too little to see; an animation can cut from the end of
# the last visible cycle to the converged fit. Always at least one cycle.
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
