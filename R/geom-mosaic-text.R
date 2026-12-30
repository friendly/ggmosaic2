#' Labeling for Mosaic plots.
#'
#' @author Gavin Klorfine
#' @export
#'
#' @description
#' A mosaic plot with text or labels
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
#' @param as.label Show as a ggplot label (box with round corners)
#' @param repel Use ggrepel so labels don't overlap
#' @param repel_params List of ggrepel parameters (e.g. list(point.padding = 0))
#' @param check_overlap If `TRUE`, text that overlaps previous text in the
#'   same layer will not be plotted. `check_overlap` happens at draw time and in
#'   the order of the data. Therefore data should be arranged by the label
#'   column before calling `geom_label()` or `geom_text()`.
#' @param display_values Character string specifying what values to display in cells.
#'   Options: "label" (default, factor labels), "observed" (observed counts),
#'   "proportion" (observed proportion within the parent tile: of the innermost
#'   variable, given all the others), "joint" (observed proportion of the
#'   panel total),
#'   "expected" (expected values from model), "residual" (residuals of the
#'   type set by `residuals_type`, Pearson by default).
#'   "expected" and "residual" require a model supplied directly through
#'   \code{expected} or inherited from \code{\link{mosaic_settings}}.
#' @param format_digits Number of decimal places for formatting numeric values (default: 1).
#'   Only used when display_values is not "label". For proportions, these are
#'   the decimals of the percentage.
#' @param percent If `TRUE` (the default), `display_values = "proportion"` and
#'   `"joint"` are shown as percentages, such as 65.6%. If `FALSE`, they are
#'   shown as proportions to the same precision, with two more decimals than
#'   `format_digits`: 0.656.
#' @param expected Optional loglinear model specification (same as in
#'   \code{\link{geom_mosaic}}, which describes the formulas, including
#'   variables by position and \code{.}, and the tables of expected
#'   frequencies and fitted models that are accepted).
#'   An effective model is required when using display_values = "expected" or
#'   "residual". Supply a formula, a character shortcut, a table of expected
#'   frequencies or a fitted model directly, or omit the
#'   argument to inherit a model from \code{\link{mosaic_settings}}.
#'   An explicitly supplied value takes priority, and \code{NULL} turns off a
#'   plot-level model for this layer.
#' @param area \code{"observed"} or \code{"expected"} cell areas (same as in
#'   \code{\link{geom_mosaic}}). Give labels the same \code{area} as the
#'   mosaic layer, or set it once in \code{\link{mosaic_settings}}.
#' @param residuals_type `"pearson"` (default), `"deviance"` or
#'   `"rstandard"`: the residuals shown by `display_values = "residual"` and
#'   used for the label colors (same as in [geom_mosaic()]). Give labels the
#'   same `residuals_type` as the mosaic layer, or set it once in
#'   [mosaic_settings()].
#' @param auto_contrast If \code{TRUE} (the default), labels are drawn in
#'   black or white, whichever is easier to read against their cell. If
#'   \code{FALSE}, labels are black. Setting \code{color} overrides this. The
#'   cell color is taken from this layer's \code{fill}, so map \code{fill} in
#'   \code{ggplot()} rather than only in \code{geom_mosaic()}. Over
#'   \code{geom_mosaic()} tiles with a fixed \code{fill}, the labels of a text
#'   layer with an \code{expected} model are chosen against that fill.
#' @param ... other arguments passed on to \code{layer}. These are often aesthetics, used to set an aesthetic to a fixed value, like \code{color = 'red'} or \code{size = 3}.
#'   Text aesthetics that can be controlled include: \code{size} (default: 2.7), \code{color} (or \code{colour}), \code{fontface} ('plain', 'bold', 'italic', 'bold.italic'),
#'   \code{family} (font family), \code{angle} (rotation in degrees), \code{hjust}/\code{vjust} (justification), and \code{lineheight}.
#'   They may also be parameters to the paired geom/stat.
#' @return A `ggplot2` layer that can be added to a plot.
#' @examples
#' data(titanic)
#'
#' ggplot(data = titanic, aes(x = product(Class), fill = Survived)) +
#'   geom_mosaic() +
#'   geom_mosaic_text()
#'
#' ggplot(data = titanic, aes(x = product(Class, Sex), fill = Survived)) +
#'   mosaic_settings(divider = c("vspine", "hspine", "hspine")) +
#'   geom_mosaic() +
#'   geom_mosaic_text(size = 2)
#'
#' ggplot(data = happy, aes(x = product(happy, health), fill = happy)) +
#'   geom_mosaic(aes(x = product(health)), na.rm = TRUE, show.legend = FALSE) +
#'   geom_mosaic_text(na.rm = TRUE, show.legend = FALSE)
#'
#' # avoid overlapping text
#' ggplot(data = happy, aes(x = product(happy, health), fill = happy)) +
#'   geom_mosaic(aes(x = product(health)), na.rm = TRUE, show.legend = FALSE) +
#'   geom_mosaic_text(na.rm = TRUE, check_overlap = TRUE, show.legend = FALSE)
#'
#' # or use ggrepel
#' ggplot(data = happy, aes(x = product(happy, health), fill = happy)) +
#'   geom_mosaic(aes(x = product(health)), na.rm = TRUE, show.legend = FALSE) +
#'   geom_mosaic_text(na.rm = TRUE, repel = TRUE, show.legend = FALSE)
#'
#' # and as a label
#' ggplot(data = happy, aes(x = product(happy, health), fill = happy)) +
#'   geom_mosaic(aes(x = product(health)), na.rm = TRUE, show.legend = FALSE) +
#'   geom_mosaic_text(
#'     na.rm = TRUE, repel = TRUE, as.label = TRUE,
#'     fill = "white", show.legend = FALSE
#'   )
#'
#' # Display observed counts in cells
#' ggplot(data = titanic, aes(x = product(Class, Sex))) +
#'   geom_mosaic(aes(fill = Survived)) +
#'   geom_mosaic_text(display_values = "observed")
#'
#' # Display the percentage surviving in each class, or as proportions
#' p <- ggplot(data = titanic, aes(x = product(Survived, Class), fill = Survived)) +
#'   geom_mosaic()
#' p + geom_mosaic_text(display_values = "proportion")
#' p + geom_mosaic_text(display_values = "proportion", percent = FALSE)
#'
#' # The proportions are also available to after_stat()
#' p + geom_mosaic_text(
#'   aes(label = after_stat(paste0(.n, "\n", scales::percent(.proportion, 1)))))
#'
#' # Display residuals with one shared model specification
#' ggplot(data = titanic, aes(x = product(Class, Sex))) +
#'   mosaic_settings(expected = "independence") +
#'   geom_mosaic() +
#'   scale_fill_residual() +
#'   geom_mosaic_text(display_values = "residual",
#'                    format_digits = 2)
#'
#' # Display expected values
#' ggplot(data = titanic, aes(x = product(Class, Sex))) +
#'   mosaic_settings(expected = "independence") +
#'   geom_mosaic() +
#'   scale_fill_residual() +
#'   geom_mosaic_text(display_values = "expected",
#'                    format_digits = 1)
#'
geom_mosaic_text <- function(mapping = NULL, data = NULL, stat = "mosaic",
                             position = "identity", na.rm = FALSE,  divider = mosaic(), offset = 0.01,
                             show.legend = NA, inherit.aes = TRUE, as.label = FALSE, repel = FALSE,
                             repel_params = NULL, check_overlap = FALSE,
                             display_values = "label", format_digits = 1,
                             expected = NULL, auto_contrast = TRUE,
                             area = c("observed", "expected"),
                             residuals_type = c("pearson", "deviance", "rstandard"),
                             percent = TRUE,
                             ...)
{
  divider_missing <- missing(divider)
  offset_missing <- missing(offset)
  expected_missing <- missing(expected)
  area <- mosaic_area_param(area, missing(area))
  residuals_type <- mosaic_residuals_type_param(residuals_type, missing(residuals_type))

  if (!is.logical(auto_contrast) || length(auto_contrast) != 1 || is.na(auto_contrast)) {
    stop("`auto_contrast` must be TRUE or FALSE.", call. = FALSE)
  }
  if (!is.logical(percent) || length(percent) != 1 || is.na(percent)) {
    stop("`percent` must be TRUE or FALSE.", call. = FALSE)
  }

  mosaic_layer(
    data = data,
    mapping = mapping,
    stat = stat,
    geom = GeomMosaicText,
    position = position,
    show.legend = show.legend,
    inherit.aes = inherit.aes,
    aesthetics = c("fill", "alpha"),
    params = list(
      na.rm = na.rm,
      divider = if (divider_missing) .mosaic_inherit_setting else divider,
      offset = if (offset_missing) .mosaic_inherit_setting else offset,
      as.label = as.label,
      repel = repel,
      repel_params = repel_params,
      check_overlap = check_overlap,
      display_values = display_values,
      format_digits = format_digits,
      percent = percent,
      expected = mosaic_expected_param(expected, expected_missing),
      auto_contrast = auto_contrast,
      area = area,
      residuals_type = residuals_type,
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

# Text for a proportion: "65.6%", or "0.656" to the same precision
format_proportion <- function(x, digits = 1, percent = TRUE) {
  out <- if (percent) {
    paste0(formatC(100 * x, format = "f", digits = digits), "%")
  } else {
    formatC(x, format = "f", digits = digits + 2)
  }
  out[is.na(x)] <- ""
  out
}

# Black or white, whichever has the higher WCAG contrast ratio against each
# fill colour (the same idea as vcdExtra::color_table()). A semi-transparent
# fill is blended over white first; missing or non-colour fills give black.
contrast_text_colour <- function(fill, alpha = NA) {
  out <- rep("black", length(fill))
  if (is.factor(fill)) {
    fill <- as.character(fill)
  }
  if (!is.character(fill)) {
    return(out)  # e.g. a numeric residual fill with no fill scale yet
  }
  ok <- !is.na(fill)
  if (!any(ok)) {
    return(out)
  }
  alpha <- rep_len(as.numeric(alpha), length(fill))[ok]
  alpha <- pmin(pmax(ifelse(is.na(alpha), 1, alpha), 0), 1)
  rgba <- grDevices::col2rgb(fill[ok], alpha = TRUE) / 255
  a <- rgba[4, ] * alpha
  a <- rep(a, each = 3)
  rgb <- rgba[1:3, , drop = FALSE] * a + (1 - a)
  lin <- ifelse(rgb <= 0.03928, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
  lum <- 0.2126 * lin[1, ] + 0.7152 * lin[2, ] + 0.0722 * lin[3, ]
  out[ok] <- ifelse(1.05 / (lum + 0.05) > (lum + 0.05) / 0.05, "white", "black")
  out
}

# geom_mosaic()'s default tile opacity, read safely: update_geom_defaults()
# can leave an unevaluated expression here (e.g. I(0.3) or from_theme()).
mosaic_tile_alpha <- function() {
  alpha <- GeomMosaic$default_aes$alpha
  if (!is.numeric(alpha)) {
    alpha <- tryCatch(rlang::eval_tidy(alpha), error = function(e) NULL)
  }
  alpha <- suppressWarnings(as.numeric(alpha))
  if (length(alpha) == 1 && !is.na(alpha) && alpha >= 0 && alpha <= 1) alpha else 0.8
}

# GeomMosaicText's default colour. It is a delayed default
# (`after_scale()`), so ggplot2 only uses it when the text has no colour of
# its own: a mapped colour, an `after_scale()` modifier, a fixed setting (incl.
# `fg`/`color`) or an `update_geom_defaults()` change all take priority. It is
# evaluated after scales are applied, so `fill` and `alpha` are final colours
# and opacities. The flags come from setup_data(); legend keys lack them and
# get black.
mosaic_text_auto_colour <- function(data) {
  get <- function(name) tryCatch(data[[name]], error = function(e) NULL)
  fill <- get("fill")
  n <- length(fill)
  on <- get(".contrast")
  if (n == 0 || is.null(on)) {
    return(rep("black", n))
  }
  on <- rep_len(on %in% TRUE, n)
  # What the text sits on: an opaque label box, or the mosaic tile drawn with
  # the mapped alpha or geom_mosaic()'s default alpha
  is_label <- isTRUE(get(".contrast_label")[1])
  box_fill <- get(".contrast_box_fill")
  if (is_label && !is.null(box_fill)) {
    fill <- rep_len(as.character(box_fill), n)  # a fixed label box fill
  }
  bg_alpha <- if (is_label) {
    1
  } else if (isTRUE(get(".alpha_mapped")[1])) {
    get("alpha")
  } else {
    mosaic_tile_alpha()
  }
  # Tiles with a fixed fill (and alpha): the layer carries them in columns that
  # are not aesthetics, so no fill scale is trained on them (NA: use the above)
  tile_fill <- get(".tile_fill")
  if (!is_label && !is.null(tile_fill)) {
    tile_fill <- rep_len(as.character(tile_fill), n)
    own_fill <- if (is.character(fill) || is.factor(fill)) {
      as.character(fill)
    } else {
      rep(NA_character_, n)  # e.g. numeric residuals with no scale: black
    }
    fill <- ifelse(is.na(tile_fill), own_fill, tile_fill)
    tile_alpha <- rep_len(as.numeric(get(".tile_alpha")), n)
    bg_alpha <- ifelse(is.na(tile_alpha), rep_len(bg_alpha, n), tile_alpha)
    # A tile of mapped alpha (`.tile_alpha` NA) is seen with each row's alpha,
    # over what is under it (`.tile_under`; mosaic_tile_seen()).
    mapped <- is.na(tile_alpha) & !is.na(tile_fill)
    if (any(mapped)) {
      under <- get(".tile_under")
      under <- if (is.null(under)) rep(NA_character_, n) else rep_len(as.character(under), n)
      fill[mapped] <- mosaic_tile_seen(tile_fill, bg_alpha, under)[mapped]  # NA: black
      bg_alpha[mapped] <- 1
    }
  }
  out <- contrast_text_colour(fill, bg_alpha)
  out[!on] <- "black"
  out
}

#' Geom proto
#'
#' @format NULL
#' @usage NULL
#' @return A `ggproto` object inheriting from `ggplot2::Geom`, used
#'   internally by [geom_mosaic_text()] to draw text/label annotations on
#'   mosaic plot cells. Not intended to be called directly.
#' @export
#' @importFrom grid grobTree
#' @importFrom tidyr nest unnest
#' @importFrom dplyr mutate select
#' @importFrom ggrepel GeomTextRepel
#' @importFrom ggrepel GeomLabelRepel
GeomMosaicText <- ggplot2::ggproto(
  "GeomMosaicText", ggplot2::Geom,
  setup_data = function(data, params) {
    # (With `expected`, the mosaic stat's residual outline colours are in
    # `.outline_colour`, not `colour`, so labels keep their own default
    # colour; see mosaic_text_auto_colour().)
    # Flags for the default text colour (mosaic_text_auto_colour()). Repelled
    # labels may sit outside their cell, so they keep plain black. An alpha
    # column here means alpha is mapped, and so shared with the mosaic tiles.
    auto_contrast <- if (is.null(params$auto_contrast)) TRUE else isTRUE(params$auto_contrast)
    data$.contrast <- auto_contrast && !isTRUE(params$repel)
    data$.contrast_label <- isTRUE(params$as.label)
    data$.alpha_mapped <- "alpha" %in% names(data)
    # A fixed fill on a label layer is the box colour, but it is applied after
    # the default colour is worked out, so pass it along here (params holds
    # fixed settings too).
    if (isTRUE(params$as.label) && length(params$fill) == 1) {
      data$.contrast_box_fill <- params$fill
    }
    data
  },
  required_aes = c("xmin", "xmax", "ymin", "ymax"),
  default_aes = ggplot2::aes(width = 0.1, linetype = "solid", size=2.7,
                             shape = 19,
                             colour = ggplot2::after_scale(mosaic_text_auto_colour(.data)),
                             fill = "white", alpha = 1, stroke = 0.1,
                             linewidth=.1, weight = 1, x = NULL, y = NULL, conds = NULL,
                             point.size = NA,
                             segment.linetype = 1, segment.colour = NULL, segment.size = 0.5, segment.alpha = NULL,
                             segment.curvature = 0, segment.angle = 90, segment.ncp = 1,
                             segment.shape = 0.5, segment.square = TRUE, segment.squareShape = 1,
                             segment.inflect = FALSE, segment.debug = FALSE, bg.colour = NA, bg.r = 0.1,
                             angle = 0, hjust = 0.5, vjust = 0.5, family = "", fontface = 1, lineheight = 1.2

  ),
  # `auto_contrast` is applied through the default colour (see setup_data()
  # and mosaic_text_auto_colour()); listing it here lets the layer accept it.
  extra_params = c("na.rm", "auto_contrast"),
  draw_panel = function(data, panel_scales, coord, as.label, repel, repel_params,
                        check_overlap = FALSE, display_values = "label", format_digits = 1,
                        percent = TRUE) {
    #cat("draw_panel in GeomMosaic\n")
    if (is.null(data$colour)) {
      # No colour at all (e.g. a staged colour with no after_scale value, or a
      # modifier that failed): plain black, not the fill colour
      data$colour <- "black"
    } else if (all(is.na(data$colour))) {
      data$colour <- scales::alpha(data$fill, data$alpha) # regard alpha in colour determination
    }

    sub <- subset(data, level==max(data$level))
    text <- subset(sub, .n > 0) # do not label the obs with weight 0

    # Create display text based on display_values parameter
    display_values <- match.arg(display_values, c("label", "observed", "proportion", "joint",
                                                  "expected", "residual"))

    if (display_values == "label") {
      # Default behavior: use factor labels
      text$display_text <- text$label
    } else if (display_values == "observed") {
      # Display observed counts
      text$display_text <- format(round(text$.n, format_digits), nsmall = format_digits)
    } else if (display_values %in% c("proportion", "joint")) {
      # Display observed proportions, within the parent tile or of the total
      text$display_text <- format_proportion(text[[paste0(".", display_values)]],
                                             format_digits, percent)
    } else if (display_values == "expected") {
      # Display expected values (from model)
      if (!".expected" %in% names(text)) {
        warning("Expected values not available. Supply `expected` to this layer or use `mosaic_settings()`.",
                call. = FALSE)
        text$display_text <- ""
      } else {
        text$display_text <- format(round(text$.expected, format_digits), nsmall = format_digits)
      }
    } else if (display_values == "residual") {
      # Display Pearson residuals
      if (!".residual" %in% names(text)) {
        warning("Residuals not available. Supply `expected` to this layer or use `mosaic_settings()`.",
                call. = FALSE)
        text$display_text <- ""
      } else {
        text$display_text <- format(round(text$.residual, format_digits), nsmall = format_digits)
      }
    }

    text <- tidyr::nest(text, data = -display_text)

    text <-
      dplyr::mutate(
        text,
        coords = purrr::map(data, .f = function(d) {
          data.frame(
            x = (d$xmin + d$xmax)/2,
            y = (d$ymin + d$ymax)/2,
            angle = d$angle[1],
            hjust = d$hjust[1],
            vjust = d$vjust[1],
            alpha = NA,
            family = d$family[1],
            fontface = d$fontface[1],
            lineheight = d$lineheight[1],
            dplyr::select(d, -any_of(c("x", "y", "alpha", "angle", "hjust", "vjust", "family", "fontface", "lineheight")))
          )
        })
      )

    text <- tidyr::unnest(text, coords)

    # Rename display_text to label for GeomText/GeomLabel
    text$label <- text$display_text

    sub$fill <- NA
    sub$colour <- NA
    sub$size <- sub$size/10

    if(!repel) {
      if(!as.label) {
        GeomChosen <- GeomText
        ggplot2:::ggname("geom_mosaic_text", grobTree(
          GeomRect$draw_panel(sub, panel_scales, coord),
          GeomChosen$draw_panel(text, panel_scales, coord, check_overlap = check_overlap)
        ))
      } else if(as.label) {
        GeomChosen <- GeomLabel
        ggplot2:::ggname("geom_mosaic_text", grobTree(
          GeomRect$draw_panel(sub, panel_scales, coord),
          rlang::exec(GeomChosen$draw_panel, text, panel_scales, coord)
        ))
      }
    } else {
      if(!as.label) {
        GeomChosen <- GeomTextRepel
      } else if(as.label) {
        GeomChosen <- GeomLabelRepel
      }
      ggplot2:::ggname("geom_mosaic_text", grobTree(
        GeomRect$draw_panel(sub, panel_scales, coord),
        # GeomChosen$draw_panel(text, panel_scales, coord, !!!repel_params)
        rlang::exec(GeomChosen$draw_panel, text, panel_scales, coord, !!!repel_params)
      ))
    }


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

  draw_key = ggplot2::draw_key_rect
)
