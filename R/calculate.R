#' Calculate frequencies.
#'
#' @param data input data frame
#' @param formula formula specifying display of plot
#' @param divider divider function
#' @param cascade cascading amount, per nested layer
#' @param scale_max Logical vector of length 1. If \code{TRUE} maximum values
#'   within each nested layer will be scaled to take up all available space.
#'   If \code{FALSE}, areas will be comparable between nested layers.
#' @param na.rm Logical vector of length 1 - should missing levels be
#'   silently removed?
#' @param offset Numeric value specifying the fixed gap at the deepest split
#'   (default: 0.01). Gaps increase by a factor of 1.5 toward the outermost
#'   split.
#' @param expected Optional. Specification for loglinear model to calculate
#'   residuals. Can be:
#'   \itemize{
#'     \item NULL (default): No model fitting
#'     \item Formula: Custom model specification, as for \code{MASS::loglm()}
#'       (e.g., \code{~ A + B} or \code{~ 1 + 2} for independence)
#'     \item Character: Shortcut - "independence", "saturated", "conditional",
#'       or "equal"
#'     \item Table of expected frequencies, or a fitted model: see
#'       [geom_mosaic()]
#'   }
#'   When specified, adds \code{.expected} and \code{.residual} columns to output.
#' @param variable_labels Optional named character vector mapping internal
#'   variable names to the expressions shown to users. Used internally by the
#'   ggplot2 layer wrappers.
#' @param area Which table determines the cell areas: \code{"observed"}
#'   (default) uses the observed frequencies; \code{"expected"} uses the
#'   frequencies fitted by the \code{expected} model, which must then be
#'   supplied. Observed counts (\code{.n}) and residuals do not depend on
#'   \code{area}.
#' @param residuals_type The residuals computed when `expected` is given:
#'   `"pearson"` (default), `"deviance"` or `"rstandard"` (standardized
#'   deviance residuals, not available when `expected` is a table). See
#'   [fit_loglinear_model()].
#' @return A data frame giving rectangle boundaries (\code{l}, \code{r},
#'   \code{b}, \code{t}) and computed frequencies for each partition/cell.
#'   The deepest level (the tiles) also has the observed count `.n`, and the
#'   observed proportions `.proportion` (of the tile within its parent: the
#'   innermost variable, given all the others) and `.joint` (of the total),
#'   whatever `area` is; these are `NA` at the outer levels. With `na.rm =
#'   TRUE`, the dropped cells do not count in the totals. Also \code{.expected}/\code{.residual} columns when \code{expected} is
#'   supplied.
#' @keywords internal
#' @export
#' @examples
#' data(happy)
#' prodcalc(happy, ~ happy, "hbar", offset = 0.005)
#' prodcalc(happy, ~ happy, "hspine", offset = 0.01)
#'
#' # cell areas proportional to the frequencies expected under independence
#' hec <- as.data.frame(HairEyeColor)
#' prodcalc(hec, Freq ~ Hair + Eye, expected = "independence", area = "expected")
prodcalc <- function(data, formula, divider = mosaic(), cascade = 0, scale_max = TRUE,
                     na.rm = FALSE, offset = 0.01, expected = NULL,
                     variable_labels = NULL,
                     area = c("observed", "expected"),
                     residuals_type = "pearson") {

  area <- match.arg(area)
  residuals_type <- validate_residuals_type(residuals_type)
  expected <- resolve_expected_model(expected)
  if (area == "expected" && is.null(expected)) {
    stop("`area = \"expected\"` requires a model: supply `expected` ",
         "(a formula or \"independence\", \"conditional\", \"saturated\", \"equal\").",
         call. = FALSE)
  }

  vars <- parse_product_formula(stats::as.formula(formula))
  all_vars <- c(vars$marg, vars$cond)

  if (length(vars$wt) == 1) {
    data$.wt <- data[[vars$wt]]
  } else {
    data$.wt <- 1
  }
  margin <- getFromNamespace("margin", "productplots")

  # Finest cross-classification: one observed count per full combination
  finest <- margin(data, all_vars)
  finest <- dplyr::rename(finest, .n = ".wt")

  # Fit the model once, on the finest table, before the geometry is built so
  # that `area = "expected"` can use the fitted counts for the cell areas.
  fitted <- NULL
  if (is_expected_table(expected)) {
    # expected frequencies supplied directly (e.g. one step of IPF)
    fitted <- expected_from_table(finest, all_vars, expected,
                                  variable_labels = variable_labels,
                                  residuals_type = residuals_type)
  } else if (!is.null(expected)) {
    model_formula <- build_model_formula(expected, vars$marg, vars$cond,
                                         variable_labels = variable_labels)
    fitted <- fit_loglinear_model(finest, all_vars, model_formula,
                                  residuals_type = residuals_type)
  }

  # margin() aggregates whatever `.wt` it is given, so every nested split of
  # the fitted table has self-consistent margins, whatever the model.
  data_for_wt <- if (area == "expected") {
    dplyr::rename(dplyr::select(fitted, -".n", -".residual"), .wt = ".expected")
  } else {
    data
  }
  wt <- margin(data_for_wt, vars$marg, vars$cond)

  if (na.rm) {
    wt <- wt[stats::complete.cases(wt), ]
  }


  if (is.function(divider)) divider <- divider(ncol(wt) - 1)
  if (is.character(divider)) divider <- lapply(divider, match.fun)

  n_splits <- ncol(wt) - 1L
  if (length(offset) != 1L) {
    stop("`offset` must be a single number.", call. = FALSE)
  }
  # The supplied offset is the innermost gap; each preceding (outer) split
  # is 1.5 times wider.
  offset <- offset * 1.5 ^ rev(seq_len(n_splits) - 1L)

  max_wt <- if (scale_max) NULL else 1

  df <- divide(wt, divider = rev(divider), cascade = cascade, max_wt = max_wt, offset = offset)

  # Observed counts and proportions, whatever `area` is (point counts,
  # residuals, labels)
  result <- dplyr::left_join(
    df, observed_proportions(finest, all_vars, na.rm = na.rm), by = all_vars
  )
  # Only the tiles have proportions: a missing category in the data could also
  # match the missing inner variables of an outer level
  outer <- result$level < max(result$level)
  result[outer, c(".proportion", ".joint")] <- NA_real_

  if (!is.null(fitted)) {
    result <- dplyr::left_join(
      result,
      dplyr::select(fitted, dplyr::all_of(c(all_vars, ".expected", ".residual"))),
      by = all_vars
    )
  }

  result
}

# Observed proportions of the cells of the finest table (counts in `.n`):
# `.proportion` within the parent tile, i.e. of the innermost variable (the
# first of `all_vars`) given all the others, and `.joint` of the total. With
# `na.rm`, cells with a missing category are not drawn, so they are left out of
# the totals (and get NA). An empty parent, or an empty table, gives NA.
observed_proportions <- function(finest, all_vars, na.rm = FALSE) {
  n <- as.numeric(finest$.n)
  if (na.rm) {
    n[!stats::complete.cases(finest[all_vars])] <- NA_real_
  }
  share <- function(n) {
    total <- sum(n, na.rm = TRUE)
    if (total > 0) n / total else rep(NA_real_, length(n))
  }
  # (group_by() keeps a missing category as a group of its own)
  parent <- dplyr::group_indices(
    dplyr::group_by(finest, dplyr::across(dplyr::all_of(all_vars[-1])))
  )
  finest$.proportion <- stats::ave(n, parent, FUN = share)
  finest$.joint <- share(n)
  finest
}
