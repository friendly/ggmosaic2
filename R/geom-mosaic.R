#' Mosaic plots.
#'
#' @author Gavin Klorfine
#' @export
#'
#' @description
#' A mosaic plot is a convenient graphical summary of the conditional distributions
#' in a contingency table and is composed of spines in alternating directions.
#'
#' @details
#' Variables mapped only to `fill`, `alpha` or `color` retain their historical
#' role as innermost mosaic partitions, but they are not shown on the automatic
#' product axes. Position axes label only variables explicitly mapped through
#' `x` or `conds`. If an aesthetic variable is also included in `product()`, it
#' remains eligible for an axis label.
#'
#' Product variables are ordered from innermost to outermost. With the default
#' mosaic divider, reversing two variables swaps their horizontal and vertical
#' roles; for example, `product(predictions, actual)` places `actual`
#' on the primary x axis.
#'
#' An aesthetic can also show a value computed for the tiles, such as
#' `aes(alpha = after_stat(.proportion))`. This does not split them further. The
#' values are the observed count `.n`, its proportion within the parent tile
#' `.proportion` and of the panel total `.joint`, and, with `expected`,
#' `.expected` and `.residual`. See [mosaic_tiles()] to get them as a data frame.
#'
#' @section Aesthetics:
#' Besides the mosaic variables (`x = product(...)`, `conds`) and `weight`,
#' `geom_mosaic()` understands these aesthetics for the tiles. Each can be
#' set to a fixed value in the layer (e.g. `alpha = 0.3`) or, for `fill`,
#' `alpha` and `color`, mapped to a variable (see Details).
#' \describe{
#'   \item{`fill`}{Tile color. Default `"grey55"`; with `expected` and no
#'     mapping, the residuals (Pearson by default, see `residuals_type` and
#'     [scale_fill_residual()]).}
#'   \item{`alpha`}{Tile transparency, default `0.8`. It applies to the tile
#'     fill and, when `color` is not set, to the outline, which is then drawn
#'     in the fill color. It does not apply to residual outlines or to the
#'     points of `jitter = TRUE` (use `jitter_alpha`).}
#'   \item{`color`}{Tile outline. Default `NA`, which draws the outline in
#'     the tile's fill color (with `alpha`), so it blends into the tile. With
#'     `expected`, the default is dark blue (solid) for positive and dark red
#'     (dashed) for negative residuals, and setting `color = NA` in the layer
#'     removes these outlines (also from the residual legend). A mapped
#'     `color` (e.g. `aes(color = Hair)`; `colour` works too) colors the
#'     outlines by that variable, in place of the residual colors; the
#'     residual linetypes remain. Thin outlines show it poorly: increase
#'     `linewidth`.}
#'   \item{`linetype`, `linewidth`}{Outline type and width; defaults
#'     `"solid"` and `0.1` (`0.4` for residual outlines).}
#' }
#'
#'
#' @inheritParams ggplot2::layer
#' @param divider Divider function. The default divider function is mosaic() which will use spines in alternating directions. The four options for partitioning:
#' \itemize{
#' \item \code{vspine} Vertical spine partition: width constant, height varies.
#' \item \code{hspine}  Horizontal spine partition: height constant, width varies.
#' \item \code{vbar} Vertical bar partition: height constant, width varies.
#' \item \code{hbar}  Horizontal bar partition: width constant, height varies.
#' }
#'   When omitted, `divider` can be inherited from [mosaic_settings()].
#' @param offset Set the fixed gap at the deepest split. Gaps increase by a
#'   factor of 1.5 toward the outermost split. When omitted, the value can be
#'   inherited from [mosaic_settings()].
#' @param na.rm If \code{FALSE} (the default), removes missing values with a warning. If \code{TRUE} silently removes missing values.
#' @param expected Optional specification for loglinear model residual shading.
#'   Can be a formula, a character shortcut, or NULL (default, no model).
#'   Formulas are read as by \code{MASS::loglm()} and \code{vcd::mosaic()}:
#'   terms are the mosaic's variables, by name (\code{~ Hair + Eye}) or by
#'   position (\code{~ 1 + 2}), so \code{~ 1} means the first variable, not
#'   an intercept. A \code{.} stands for all the variables, as in
#'   \code{glm()}: \code{~ .} is independence and \code{~ .^2} has all
#'   two-way terms. Positions count the \code{product()} variables in order,
#'   then the \code{conds} variables. Shortcuts: \code{"independence"} (all
#'   main effects), \code{"conditional"} (independence given \code{conds}),
#'   \code{"saturated"}, and \code{"equal"} (the same expected frequency in
#'   every cell, which no \code{loglm()} formula can express).
#'   \code{expected} can also be a table (or array) of expected frequencies,
#'   e.g. \code{fitted(MASS::loglm(...))} or a step of iterative proportional
#'   fitting, as in \code{vcd::mosaic(expected = )}. Its dimensions are matched
#'   to the mosaic variables by name (\code{names(dimnames(x))}); dimensions
#'   not in the mosaic are summed over. A data frame with a \code{Freq} column,
#'   as from \code{as.data.frame(table)}, is accepted too.
#'   Or \code{expected} can be a fitted model for frequencies: a
#'   \code{glm()} or \code{gnm::gnm()} with \code{family = poisson}, or a
#'   \code{MASS::loglm()}. Its fitted frequencies are used as such a table.
#'   Cells left out of a \code{glm()} (by \code{subset} or zero weights), such
#'   as structural zeros, are taken as fitted exactly.
#'   With facets, each panel is compared with its own slice of the table, so
#'   the table needs a dimension for each facet variable that splits the
#'   layer (an error names any
#'   it lacks). Models given as a formula or shortcut are fitted separately in
#'   each panel.
#'   When omitted, the value can be inherited from \code{\link{mosaic_settings}}.
#'   An explicitly supplied layer value takes priority; in particular,
#'   \code{expected = NULL} turns off a plot-level model for that layer.
#'   When specified, residuals (see \code{residuals_type}) are calculated and automatically mapped to fill
#'   (unless fill aesthetic is explicitly set). Use with \code{\link{scale_fill_residual}}
#'   for a diverging color scale. Positive residuals receive a solid dark blue
#'   outline and negative residuals a dashed dark red outline by default.
#'   Residuals within numerical tolerance of zero receive a solid black
#'   outline. Set \code{color = NA} to remove the outlines from both the cells
#'   and the residual legend. A fixed \code{fill} (e.g. \code{fill = "white"})
#'   keeps the outlines but replaces the residual shading, with no fill scale
#'   or legend.
#' @param area Which frequencies determine the cell areas. \code{"observed"}
#'   (the default) gives the usual mosaic. \code{"expected"} sizes each cell by
#'   the frequency fitted by the \code{expected} model (which must be given),
#'   as in \code{vcd::mosaic(type = "expected")}: the display of what the
#'   model predicts, against which observed counts (\code{jitter = TRUE}) or
#'   residual shading can be judged. When omitted, the value can be inherited
#'   from \code{\link{mosaic_settings}}.
#' @param residuals_type The residuals used for shading (and for
#'   `geom_mosaic_text(display_values = "residual")`), as in
#'   `vcdExtra::mosaic.glm()`: `"pearson"` (the default),
#'   \eqn{(n - m) / \sqrt{m}}{(n - m) / sqrt(m)} for observed count \eqn{n} and
#'   expected frequency \eqn{m}; `"deviance"`, whose squares sum to the
#'   likelihood-ratio \eqn{G^2}{G^2}; or `"rstandard"`, standardized Pearson
#'   residuals, adjusted for each cell's leverage so that all have variance
#'   close to 1. `"rstandard"` needs a model fitted to the data: a formula, a
#'   shortcut, or a `glm()` of the same table. It cannot be used when
#'   `expected` is a table of frequencies or a `loglm()`. The legend title of
#'   [scale_fill_residual()] follows the type. See [fit_loglinear_model()] for
#'   the formulas. When omitted, the value can be inherited from
#'   [mosaic_settings()].
#' @param jitter If \code{TRUE}, draw one point for each observation, scattered
#'   uniformly within its cell. With \code{area = "expected"} this shows the
#'   observed counts against the space the model allots them: crowded cells have
#'   more observations than expected (positive residuals), sparse cells fewer
#'   (Friendly, 1995). Points and tiles come from the same computation, so they
#'   always agree. For point aesthetics mapped to variables (with legends), use
#'   \code{\link{geom_mosaic_jitter}} as a separate layer instead. With
#'   non-integer weights, each cell's count is rounded to the nearest whole
#'   number of points, so the total number of points can differ slightly from
#'   the sum of the weights.
#' @param jitter_shape Point shapes. \code{"first"} (the default) gives a
#'   different shape to each category of the first variable in
#'   \code{product()}: first the filled square, circle, triangle and diamond
#'   (shapes 15 to 18), which stay visible when small, then open shapes (1, 2,
#'   5, 13, ...). Otherwise a single shape (number or name) for all points.
#'   For other shapes, or a legend, map \code{shape} in
#'   \code{\link{geom_mosaic_jitter}} and use \code{scale_shape_manual()}.
#' @param jitter_colour,jitter_color Point color: either spelling works.
#'   A single color, \code{"black"} by default, or \code{"fill"} for each
#'   cell's fill color, drawn opaque. Points of the fill color are hard to see
#'   in cells shaded near white (residuals near 0).
#' @param jitter_size Point size, default 1.5 (as in
#'   \code{ggplot2::geom_point()}). Reduce it for large tables or small cells.
#' @param jitter_alpha Point opacity, from 0 (invisible) to 1 (opaque, the
#'   default). It is separate from the tiles' \code{alpha}: \code{alpha = 0.15}
#'   fades the tiles but leaves the points opaque.
#' @param jitter_fill Fill color of the points, used only by the outlined
#'   shapes 21 to 25, whose border is `jitter_colour`. `NA` (the default)
#'   draws the usual solid shapes; a color, or `"fill"` for each cell's fill
#'   color, makes `jitter_shape = "first"` use the outlined square, circle,
#'   triangle and diamond (22, 21, 24, 23) instead of 15 to 18. A point with a
#'   white ring, visible on dark and light tiles alike, is
#'   `jitter_fill = "black", jitter_colour = "white"`.
#' @param jitter_stroke Width of the points' outline, default 0.5 (as in
#'   `ggplot2::geom_point()`).
#' @param seed Random seed for the point positions. The default, \code{NA},
#'   picks one when the layer is created, so the points do not move when the
#'   plot is redrawn or resized. It follows \code{set.seed()}, and creating
#'   the layer does not use up any random numbers.
#' @param ... other arguments passed on to \code{layer}. These are often aesthetics, used to set an aesthetic to a fixed value, like \code{color = 'red'} or \code{size = 3}. They may also be parameters to the paired geom/stat.
#' @return A `ggplot2` layer that can be added to a plot.
#' @examples
#'
#' data(titanic)
#'
#' ggplot(data = titanic, aes(x = product(Class), fill = Survived)) +
#'   geom_mosaic()
#' # good practice: use the 'dependent' variable (or most important variable)
#' # as fill variable
#'
#' # if there is only one variable inside `product()`,
#' # `product()` can be omitted
#' ggplot(data = titanic, aes(x = Class, fill = Survived)) +
#'   geom_mosaic()
#'
#' ggplot(data = titanic,
#'        aes(x = product(Class, Age), fill = Survived)) +
#'   geom_mosaic()
#'
#' ggplot(data = titanic,
#'        aes(x = product(Class), conds = product(Age), fill = Survived)) +
#'   geom_mosaic()
#'
#' # if there is only one variable inside `product()`,
#' # `product()` can be omitted
#' ggplot(data = titanic, aes(x = Class, conds = Age, fill = Survived)) +
#'   geom_mosaic()
#'
#' ggplot(data = titanic,
#'        aes(x = product(Survived, Class), fill = Age)) +
#'   geom_mosaic()
#'
#' # Variables can be transformed directly inside mosaic aesthetics
#' ggplot(data = mtcars,
#'        aes(x = product(factor(gear)), fill = factor(cyl))) +
#'   geom_mosaic()
#'
#' # A fill-only variable colors and partitions the tiles without appearing on
#' # a position axis. Reverse the product order to put `actual` on the x axis.
#' set.seed(19790801)
#' predictions <- sample(iris$Species)
#' confusion <- as.data.frame(table(actual = iris$Species, predictions))
#' confusion$is_correct <- ifelse(
#'   confusion$actual == confusion$predictions,
#'   "Correct prediction", "Incorrect prediction"
#' )
#' ggplot(confusion, aes(
#'     weight = Freq,
#'     x = product(predictions, actual),
#'     fill = is_correct
#'   )) +
#'   geom_mosaic()
#'
#' # Wrapped in donttest: still runs under R CMD check --run-donttest and is
#' # exercised by the package's tests to make sure it works.
#' \donttest{
#' data(happy)
#'
#' ggplot(data = happy, aes(x = product(happy))) +
#'   geom_mosaic(divider = "hbar")
#'
#' ggplot(data = happy, aes(x = product(happy))) +
#'   geom_mosaic() +
#'   coord_flip()
#'
#' # weighting is important
#' ggplot(data = happy, aes(weight = wtssall, x = product(happy))) +
#'   geom_mosaic()
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(health), fill = happy)) +
#'   geom_mosaic() +
#'   theme(axis.text.x=element_text(angle=35))
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(health), fill = happy)) +
#'   geom_mosaic(na.rm = TRUE)
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(health, sex, degree), fill = happy)) +
#'   geom_mosaic(na.rm = TRUE)
#'
#' # here is where a bit more control over the spacing of the bars is helpful:
#' # set labels manually:
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(age), fill = happy)) +
#'   geom_mosaic(na.rm = TRUE, offset = 0) +
#'   scale_x_productlist("Age", labels=c(17+1:72))
#'
#' # thin out labels manually:
#' labels <- c(17+1:72)
#' labels[labels %% 5 != 0] <- ""
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(age), fill = happy)) +
#'   geom_mosaic(na.rm = TRUE, offset = 0) +
#'   scale_x_productlist("Age", labels=labels)
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(age), fill = happy,
#'            conds = product(sex))) +
#'   geom_mosaic(divider = mosaic("v"), na.rm = TRUE, offset = 0.001) +
#'   scale_x_productlist("Age", labels=labels)
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(age), fill = happy)) +
#'   geom_mosaic(na.rm = TRUE, offset = 0) +
#'   facet_grid(sex~.) +
#'   scale_x_productlist("Age", labels=labels)
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(happy, finrela, health))) +
#'   geom_mosaic(divider = mosaic("h"))
#'
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(happy, finrela, health))) +
#'   geom_mosaic(offset = .005)
#'
#' # Spine example
#' ggplot(data = happy,
#'        aes(weight = wtssall, x = product(health), fill = health)) +
#'  geom_mosaic() +
#'  facet_grid(happy~.)
#'
#' # Residual shading with independence model
#' ggplot(data = titanic, aes(x = product(Class, Sex))) +
#'   geom_mosaic(expected = "independence") +
#'   scale_fill_residual()
#'
#' # Custom model formula: survival jointly independent of class and sex
#' ggplot(data = titanic, aes(x = product(Class, Sex, Survived))) +
#'   geom_mosaic(expected = ~ Class * Sex + Survived) +
#'   scale_fill_residual()
#'
#' # The same model with standardized residuals, adjusted for each cell's
#' # leverage
#' ggplot(data = titanic, aes(x = product(Class, Sex, Survived))) +
#'   geom_mosaic(expected = ~ Class * Sex + Survived,
#'               residuals_type = "rstandard") +
#'   scale_fill_residual(limits = c(-4, 4))
#' } # end of donttest
#'
#' # A fitted model: linear-by-linear association of hair and eye color, with
#' # the levels in order from dark to light, which no loglm() formula expresses
#' dark_light <- as.data.frame(margin.table(HairEyeColor, c("Hair", "Eye")))
#' dark_light$Eye <- factor(dark_light$Eye, c("Brown", "Hazel", "Green", "Blue"))
#' linear <- glm(Freq ~ Hair + Eye + as.numeric(Hair):as.numeric(Eye),
#'               family = poisson, data = dark_light)
#' ggplot(dark_light, aes(x = product(Hair, Eye), weight = Freq)) +
#'   geom_mosaic(expected = linear) +
#'   scale_fill_residual(limits = c(-4, 4))
#'
#' # Expected-area mosaic with one point per observation (Friendly, 1995,
#' # Fig. 6): cell areas show the frequencies expected under independence,
#' # so cells crowded with points have more observations than expected.
#' hec <- as.data.frame(HairEyeColor)
#' ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
#'   geom_mosaic(aes(fill = Hair), expected = "independence",
#'               area = "expected", alpha = 0.15, jitter = TRUE, seed = 1995) +
#'   theme_mosaic() +
#'   theme(legend.position = "none")
#'
#' # The same with residual shading
#' ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
#'   geom_mosaic(expected = "independence", area = "expected",
#'               jitter = TRUE, jitter_color = "black", seed = 1995) +
#'   scale_fill_residual() +
#'   theme_mosaic()
#' @references
#' Friendly, M. (1995). Conceptual and visual models for categorical data.
#' \emph{The American Statistician}, 49(2), 153--160.
#' \doi{10.1080/00031305.1995.10476134}

geom_mosaic <- function(mapping = NULL, data = NULL, stat = "mosaic",
                        position = "identity", na.rm = FALSE,  divider = mosaic(), offset = 0.01,
                        show.legend = NA, inherit.aes = TRUE, expected = NULL,
                        area = c("observed", "expected"),
                        residuals_type = c("pearson", "deviance", "rstandard"),
                        jitter = FALSE, jitter_shape = "first",
                        jitter_colour = "black", jitter_size = 1.5,
                        jitter_alpha = 1, jitter_fill = NA, jitter_stroke = 0.5,
                        seed = NA, jitter_color = NULL, ...)
{
  if (!is.null(jitter_color)) jitter_colour <- jitter_color
  divider_missing <- missing(divider)
  offset_missing <- missing(offset)
  expected_missing <- missing(expected)
  area <- mosaic_area_param(area, missing(area))
  residuals_type <- mosaic_residuals_type_param(residuals_type, missing(residuals_type))

  if (!is.logical(jitter) || length(jitter) != 1 || is.na(jitter)) {
    stop("`jitter` must be TRUE or FALSE.", call. = FALSE)
  }
  if (jitter && (is.null(seed) || is.na(seed))) {
    # chosen once, here, so redraws of the plot reuse the same points, without
    # drawing any random number (it follows set.seed(); see
    # mosaic_default_seed())
    seed <- mosaic_default_seed()
  }

  mosaic_layer(
    data = data,
    mapping = mapping,
    stat = stat,
    geom = GeomMosaic,
    position = position,
    show.legend = show.legend,
    inherit.aes = inherit.aes,
    aesthetics = c("fill", "alpha", "colour"),
    params = list(
      na.rm = na.rm,
      divider = if (divider_missing) .mosaic_inherit_setting else divider,
      offset = if (offset_missing) .mosaic_inherit_setting else offset,
      expected = mosaic_expected_param(expected, expected_missing),
      area = area,
      residuals_type = residuals_type,
      jitter = jitter,
      jitter_shape = jitter_shape,
      jitter_colour = jitter_colour,
      jitter_size = jitter_size,
      jitter_alpha = jitter_alpha,
      jitter_fill = jitter_fill,
      jitter_stroke = jitter_stroke,
      seed = seed,
      ...
    ),
    setting_defaults = list(
      divider = mosaic(),
      offset = 0.01,
      expected = NULL,
      area = "observed",
      residuals_type = "pearson"
    )
  )
}

#' Geom proto
#'
#' @format NULL
#' @usage NULL
#' @return A `ggproto` object inheriting from `ggplot2::Geom`, used
#'   internally by [geom_mosaic()] to draw the mosaic tile rectangles. Not
#'   intended to be called directly.
#' @export
#' @importFrom grid grobTree
GeomMosaic <- ggplot2::ggproto(
  "GeomMosaic", ggplot2::Geom,
  setup_data = function(data, params) {
    #cat("setup_data in GeomMosaic\n")
    #browser()
    data
  },
  required_aes = c("xmin", "xmax", "ymin", "ymax"),
  default_aes = ggplot2::aes(width = 0.75, linetype = "solid", fontsize=5,
                             shape = 19, colour = NA,
                             size = .1, fill = "grey55", alpha = .8, stroke = 0.1,
                             linewidth=.1, weight = 1, x = NULL, y = NULL, conds = NULL),

  # Residual outlines arrive from StatMosaic in non-aesthetic columns (so no
  # colour scale is trained on them); put them in place once the scales and
  # the layer's fixed aesthetics have been applied. A fixed setting such as
  # `colour = NA` still wins.
  use_defaults = function(self, data, params = list(), modifiers = ggplot2::aes(), ...) {
    data <- ggplot2::ggproto_parent(ggplot2::Geom, self)$use_defaults(
      data, params, modifiers, ...
    )
    for (aesthetic in c("colour", "linetype", "linewidth")) {
      outline <- paste0(".outline_", aesthetic)
      if (outline %in% names(data) && !aesthetic %in% names(params)) {
        data[[aesthetic]] <- data[[outline]]
      }
    }
    data
  },

  draw_panel = function(data, panel_scales, coord, jitter = FALSE,
                        jitter_shape = "first", jitter_colour = "black",
                        jitter_size = 1.5, jitter_alpha = 1, jitter_fill = NA,
                        jitter_stroke = 0.5, seed = NULL) {
    data <- subset(data, level == max(data$level))
    cell_fill <- data$fill  # the scaled fill, before colour is derived from it

    if (all(is.na(data$colour)) && !".residual" %in% names(data))
      data$colour <- scales::alpha(data$fill, data$alpha) # regard alpha in colour determination

    tiles <- GeomRect$draw_panel(data, panel_scales, coord)
    if (!isTRUE(jitter)) {
      return(tiles)
    }

    points <- mosaic_jitter_points(
      data, cell_fill, seed = seed, shape = jitter_shape,
      colour = jitter_colour, size = jitter_size, alpha = jitter_alpha,
      fill = jitter_fill, stroke = jitter_stroke
    )
    if (is.null(points)) {
      return(tiles)
    }

    ggplot2:::ggname("geom_mosaic", grid::grobTree(
      tiles,
      GeomPoint$draw_panel(points, panel_scales, coord)
    ))
  },

  check_aesthetics = function(x, n) {
    #browser()
    ns <- vapply(x, length, numeric(1))
    good <- ns == 1L | ns == n


    if (all(good)) {
      return()
    }

    stop(
      "Aesthetics must be either length 1 or the same as the data (", n, "): ",
      paste(names(!good), collapse = ", "),
      call. = FALSE
    )
  },

  draw_key = ggplot2::draw_key_polygon
)


# Shapes for the categories of the first product() variable in
# geom_mosaic(jitter = TRUE): filled shapes first (square, circle, triangle,
# diamond), which remain legible at small sizes and in dense cells, then open
# circle, triangle, diamond, circle-plus, and further distinct shapes.
mosaic_jitter_shape_palette <- c(15:18, 1, 2, 5, 13, 0, 6, 3, 4, 8)
# The same, with outlined shapes (a fill and a border) in place of 15:18, for
# geom_mosaic(jitter_fill = ...).
mosaic_jitter_shape_palette_filled <- c(22, 21, 24, 23, 1, 2, 5, 13, 0, 6, 3, 4, 8)

# Points for geom_mosaic(jitter = TRUE): one per observation (`.n`) in each
# cell, uniform within the cell and inset by the point size so points stay
# inside the outlines. Same scheme as StatMosaicJitter + GeomMosaicJitter.
mosaic_jitter_points <- function(data, cell_fill, seed = NULL, shape = "first",
                                 colour = "fill", size = 1.5, alpha = 1,
                                 fill = NA, stroke = 0.5) {
  n <- round(data$.n)
  n[is.na(n)] <- 0
  if (sum(n) == 0) {
    return(NULL)
  }
  cell <- rep(seq_len(nrow(data)), n)

  # one random stream per cell, so points stay put when counts change
  u <- cell_uniforms(n, paste(data$PANEL, data$label), seed)

  dx <- grid::convertX(grid::unit(ggplot2::.pt, "points"), "npc", valueOnly = TRUE)
  dy <- grid::convertY(grid::unit(ggplot2::.pt, "points"), "npc", valueOnly = TRUE)
  jitter_within <- function(u, lo, hi, d) {
    lo_in <- lo + size * d
    hi_in <- hi - size * d
    # a cell too small for the inset gets its points at the centre
    ifelse(hi_in > lo_in, lo_in + u * (hi_in - lo_in), (lo + hi) / 2)
  }

  data.frame(
    x = jitter_within(u$x, data$xmin[cell], data$xmax[cell], dx),
    y = jitter_within(u$y, data$ymin[cell], data$ymax[cell], dy),
    colour = if (identical(colour, "fill")) cell_fill[cell] else colour,
    fill = if (identical(fill, "fill")) cell_fill[cell] else fill,
    shape = mosaic_jitter_shapes(data, shape, filled = !all(is.na(fill)))[cell],
    size = size,
    alpha = alpha,
    stroke = stroke,
    PANEL = data$PANEL[cell],
    group = -1L
  )
}

# One shape per cell: by category of the first product() variable
# (`.mosaic_x1`) for shape = "first", otherwise the fixed shape given.
# `filled`: use the outlined shapes 21 to 25, which take a fill.
mosaic_jitter_shapes <- function(data, shape, filled = FALSE) {
  if (!identical(shape, "first")) {
    return(rep(shape, nrow(data)))
  }
  first <- data[[".mosaic_x1"]]
  if (is.null(first)) {
    return(rep(if (filled) 21 else 19, nrow(data)))
  }
  first <- as.factor(first)
  palette <- if (filled) mosaic_jitter_shape_palette_filled else mosaic_jitter_shape_palette
  if (nlevels(first) > length(palette)) {
    warning("`jitter_shape = \"first\"` has ", length(palette), " shapes for ",
            nlevels(first), " categories; shapes are reused.", call. = FALSE)
  }
  palette[(as.integer(first) - 1L) %% length(palette) + 1L]
}
