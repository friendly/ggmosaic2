#' Settings for mosaic plot layers
#'
#' Set the divider, gap size, and model used to calculate expected frequencies
#' for mosaic layers in a plot. A value set directly in a layer takes priority.
#'
#' @param divider A divider function, a character vector naming divider
#'   functions, or a list of divider functions.
#' @param offset A single non-negative number giving the gap at the deepest
#'   split. Gaps increase by a factor of 1.5 toward the outermost split.
#' @param expected The log-linear model used to calculate expected frequencies
#'   and Pearson residuals. Supply a formula (read as by `MASS::loglm()`:
#'   variables by name or by position, see [geom_mosaic()]), one of
#'   `"independence"`, `"saturated"`, `"conditional"`, or `"equal"`, a fitted
#'   model (from `glm()`, `gnm::gnm()` or `MASS::loglm()`), or a table of
#'   expected frequencies. The
#'   conditional model requires one or more variables mapped to `conds`. Supply `NULL` to turn off model fitting,
#'   including a model set by an earlier call to `mosaic_settings()`.
#' @param area Which frequencies determine the cell areas: `"observed"` or
#'   `"expected"` (the frequencies fitted by the `expected` model, which must
#'   then be set as well).
#' @param residuals_type The residuals for shading and labels: `"pearson"`,
#'   `"deviance"` or `"rstandard"` (see [geom_mosaic()]).
#'
#' @details
#' A layer inherits a setting only when its corresponding argument is omitted.
#' Settings are resolved in this order: an explicitly supplied layer argument
#' (including `expected = NULL`), the plot's `mosaic_settings()` value, and the
#' layer default (`mosaic()`, `0.01`, `NULL`, `"observed"`, or `"pearson"`).
#'
#' All the settings except `residuals_type` are inherited by [geom_mosaic()], [stat_mosaic()],
#' [geom_mosaic_text()], [stat_mosaic_text()], [geom_mosaic_jitter()], and
#' [stat_mosaic_jitter()]. Setting `expected` and `area` here is the simplest
#' way to keep the tiles, labels, and jittered points of an expected-area
#' mosaic in the same cells. `residuals_type` is inherited by [geom_mosaic()],
#' [stat_mosaic()], [geom_mosaic_text()] and [stat_mosaic_text()] (points do
#' not use residuals).
#'
#' The position of `mosaic_settings()` among the layers in a plot has no
#' effect. If it is added more than once, the last supplied value for each
#' setting is used; omitted arguments do not change earlier settings.
#' Settings are local to the plot and do not change package or session defaults.
#' They share configuration, not computations or fitted model objects, between
#' layers.
#'
#' @return An object of class `"ggmosaic_settings"` that can be added to a
#'   ggplot with `+`.
#'
#' @seealso [geom_mosaic()], [stat_mosaic()], [geom_mosaic_text()],
#'   [stat_mosaic_text()], [geom_mosaic_jitter()], [stat_mosaic_jitter()],
#'   [mosaic()], and [ddecker()]
#' @author Gavin Klorfine
#' @export
#'
#' @examples
#' data(titanic)
#'
#' ggplot(titanic, aes(x = product(Class, Sex))) +
#'   mosaic_settings(
#'     expected = "independence",
#'     divider = c("vspine", "hspine"),
#'     offset = 0.005
#'   ) +
#'   geom_mosaic() +
#'   geom_mosaic_text(display_values = "residual") +
#'   scale_fill_residual() +
#'   theme_mosaic()
#'
#' # An explicit layer argument overrides the plot setting. Here NULL turns
#' # model fitting off for the mosaic layer.
#' ggplot(titanic, aes(x = product(Class, Sex), fill = Survived)) +
#'   mosaic_settings(expected = "independence") +
#'   geom_mosaic(expected = NULL)
#'
#' # Expected-area mosaic: tiles and points share the model and the layout
#' hec <- as.data.frame(HairEyeColor)
#' ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
#'   mosaic_settings(expected = "independence", area = "expected") +
#'   geom_mosaic(aes(fill = Hair), alpha = 0.2, color = NA) +
#'   geom_mosaic_jitter(aes(color = Hair, shape = Hair), seed = 1995) +
#'   theme_mosaic()
#'

mosaic_settings <- function(divider, offset, expected, area, residuals_type) {
  values <- list()

  if (!missing(divider)) {
    validate_mosaic_setting_divider(divider)
    values["divider"] <- list(divider)
  }
  if (!missing(offset)) {
    validate_mosaic_setting_offset(offset)
    values["offset"] <- list(offset)
  }
  if (!missing(expected)) {
    expected <- resolve_expected_model(expected)
    validate_mosaic_setting_expected(expected)
    values["expected"] <- list(expected)
  }
  if (!missing(area)) {
    values["area"] <- list(validate_mosaic_area(area))
  }
  if (!missing(residuals_type)) {
    values["residuals_type"] <- list(validate_residuals_type(residuals_type))
  }

  structure(
    list(values = values),
    class = "ggmosaic_settings"
  )
}

validate_mosaic_setting_divider <- function(divider) {
  valid <- is.function(divider) ||
    (is.character(divider) && length(divider) > 0L &&
       !anyNA(divider) && all(nzchar(divider))) ||
    (is.list(divider) && length(divider) > 0L)

  if (!valid) {
    stop(
      "`divider` must be a divider function, a non-empty character ",
      "vector, or a non-empty divider list.",
      call. = FALSE
    )
  }
  invisible(divider)
}

validate_mosaic_setting_offset <- function(offset) {
  if (!is.numeric(offset) || length(offset) != 1L ||
      is.na(offset) || !is.finite(offset) || offset < 0) {
    stop("`offset` must be one finite, non-negative number.", call. = FALSE)
  }
  invisible(offset)
}

validate_mosaic_setting_expected <- function(expected) {
  shortcuts <- mosaic_model_shortcuts
  valid_shortcut <- FALSE
  if (is.character(expected) && length(expected) == 1L && !is.na(expected)) {
    valid_shortcut <- !is.null(tryCatch(
      match.arg(tolower(expected), shortcuts),
      error = function(error) NULL
    ))
  }
  valid <- is.null(expected) ||
    inherits(expected, "formula") ||
    valid_shortcut ||
    is_expected_table(expected)

  if (!valid) {
    stop(
      "`expected` must be NULL, a formula, a table of expected frequencies, ",
      "a fitted model (glm, gnm or loglm), or one of ",
      paste(sprintf('"%s"', shortcuts), collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  invisible(expected)
}

validate_mosaic_area <- function(area) {
  if (!is.character(area) || length(area) != 1L || is.na(area) ||
      !area %in% c("observed", "expected")) {
    stop('`area` must be "observed" or "expected".', call. = FALSE)
  }
  area
}

# `area` argument of the layer constructors: inherit from mosaic_settings()
# when omitted, otherwise validate the value supplied.
mosaic_area_param <- function(area, area_missing) {
  if (area_missing) .mosaic_inherit_setting else validate_mosaic_area(area)
}

#' @export
ggplot_add.ggmosaic_settings <- function(object, plot, ...) {
  settings <- plot$ggmosaic2_settings %||% list()
  for (setting in names(object$values)) {
    settings[setting] <- object$values[setting]
  }
  plot$ggmosaic2_settings <- settings
  plot
}
