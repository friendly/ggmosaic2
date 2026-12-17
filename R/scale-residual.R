#' Diverging color scale for residuals
#'
#' Provides a red-white-blue color scale centered at 0 for visualizing
#' residuals from loglinear models (Pearson residuals by default; see
#' `residuals_type` in [geom_mosaic()]). Designed for use with
#' [geom_mosaic()] when a model is supplied through the layer's
#' `expected` argument or through [mosaic_settings()].
#'
#' @param ... Arguments passed to [ggplot2::continuous_scale()], or to
#'   [ggplot2::scale_fill_gradient2()] for `shading = "gradient"`, e.g. `breaks`,
#'   `labels`, `guide` or `na.value`.
#' @param shading How residuals are turned into colors: `"graded"` (the default),
#'   `"friendly"`, `"gradient"`, or a function. See *Shading schemes*. The
#'   default can be changed for a session with, e.g.,
#'   `options(ggmosaic2.shading = "friendly")`.
#' @param low,mid,high Colors for negative, zero and positive residuals in the
#'   `"gradient"` scheme (default: `"darkred"`, `"white"` and `"darkblue"`). Giving
#'   any of these, or `midpoint`, selects that scheme.
#' @param midpoint Center point of the `"gradient"` scheme (default: 0).
#' @param limits Range of residuals with colors of their own. Values beyond
#'   supplied limits receive the corresponding endpoint color.
#' @param name Legend title. By default it names the kind of residuals
#'   shown, from the mosaic layers' `residuals_type`: "Pearson Residual",
#'   "Deviance Residual" or "Standardized Residual" (or "Residual" if
#'   layers differ).
#'
#' @section Shading schemes:
#' \describe{
#'   \item{`"graded"`}{Colors are fixed at residuals of 0, \eqn{\pm}{+/-}1, 2, 4 and
#'     8, and change smoothly between them: almost white up to 1, clearly
#'     tinted at 2, a full color at 4, and darker up to 8.}
#'   \item{`"friendly"`}{Flat colors with cuts at 2 and 4, as in
#'     `vcd::shading_Friendly()`: white, light and full.}
#'   \item{`"gradient"`}{An even gradient from `low` through `mid` to `high`,
#'     which reaches the end colors at the largest absolute residual, or at
#'     `limits`. This was the only scheme up to version 0.6.0.}
#'   \item{a function}{It is given a vector of residuals and returns a color for
#'     each. Functions from vcd that need only the residuals, such as
#'     `vcd::shading_Friendly`, can be used; only their fill colors are taken.
#'     `vcd::shading_hcl()` and `vcd::shading_max()` need the whole table, and cannot
#'     be used.}
#' }
#' Except in the `"gradient"` scheme, a color always means the same residual,
#' whatever the data, so plots can be compared without setting `limits`. With
#' `limits = c(-4, 4)`, the `"graded"` colors do not go darker beyond 4.
#'
#' @details The default legend always labels -4, 0, and 4, and, where there is
#'   room, -2 and 2, and -8 and 8 when there are residuals beyond them (but only -4,
#'   0, and 4 for the `"gradient"` scheme). It also labels
#'   supplied limits and the observed minimum and maximum when those differ
#'   from the limits. The legend extends to every labeled value, with solid
#'   endpoint color beyond supplied limits. Its colors are those seen in the
#'   cells, which are paler than the scale's own colors when the tiles are
#'   partly transparent, as they are by default (`alpha = 0.8`). When the
#'   contributing mosaic cells
#'   have outlines, positive residuals have a solid dark blue outline, negative
#'   residuals have a dashed dark red outline, and an unoutlined midpoint band
#'   (white by default) separates them at zero. Setting `color = NA` on every
#'   contributing mosaic layer removes these outlines from both the cells and
#'   the legend. Black ticks are drawn outside the color bar, which stretches
#'   with the mosaic panel. Nearby vertical labels are separated, and a thin
#'   elbow connects each displaced label to its exact tick. The neighboring
#'   label uses a longer straight tick so nearby text shares a common alignment.
#'   Automatically generated numeric labels are rounded to one decimal place.
#'   Numeric `breaks` (passed through `...`) replace these labeled values, and
#'   the legend then spans exactly those breaks, whatever the data; this keeps
#'   the legend fixed across plots or animation frames, e.g.
#'   `scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4))`.
#'   The legend can be hidden normally with
#'   `theme(legend.position = "none")`.
#' @return A `ggplot2` fill scale that can be added to a plot.
#' @author Gavin Klorfine, Michael Friendly
#' @export
#' @examples
#' data(titanic)
#'
#' # Independence model with residual shading
#' p <- ggplot(data = titanic, aes(x = product(Class, Sex))) +
#'   geom_mosaic(expected = "independence")
#' p + scale_fill_residual()
#'
#' # Flat colors, with cuts at 2 and 4
#' p + scale_fill_residual(shading = "friendly")
#'
#' # An even gradient between colors of your own
#' p + scale_fill_residual(low = "red", high = "blue")
#'
#' # A function: only the sign, for residuals beyond 2
#' p + scale_fill_residual(
#'   shading = function(r) ifelse(abs(r) < 2, "white", ifelse(r < 0, "tomato", "skyblue"))
#' )
#'
#' # No darker shades beyond 4
#' ggplot(data = titanic, aes(x = product(Class, Sex, Survived))) +
#'   geom_mosaic(expected = ~ Class * Sex + Survived) +
#'   scale_fill_residual(limits = c(-4, 4))
scale_fill_residual <- function(...,
                                shading = getOption("ggmosaic2.shading", "graded"),
                                low = "darkred",
                                mid = "white",
                                high = "darkblue",
                                midpoint = 0,
                                limits = NULL,
                                name = ggplot2::waiver()) {
  gradient_args <- c(low = !missing(low), mid = !missing(mid),
                     high = !missing(high), midpoint = !missing(midpoint))
  if (missing(shading)) {
    shade <- if (any(gradient_args)) {
      NULL
    } else {
      resolve_residual_shading(shading, "The option `ggmosaic2.shading`")
    }
  } else {
    shade <- resolve_residual_shading(shading)
    if (!is.null(shade) && any(gradient_args)) {
      stop(paste0("`", names(gradient_args)[gradient_args], "`", collapse = ", "),
           ' can be used only with `shading = "gradient"`.', call. = FALSE)
    }
  }

  # the default title names the residuals shown; it is set by the guide,
  # which sees the layers (GuideResidual$process_layers())
  auto_title <- inherits(name, "waiver")
  if (auto_title) name <- residual_legend_title("pearson")
  dots <- rlang::list2(...)
  if (!"oob" %in% names(dots)) {
    dots$oob <- scales::squish
  }

  if (is.null(shade)) {
    scale <- rlang::exec(
      ggplot2::scale_fill_gradient2,
      !!!dots,
      low = low,
      mid = mid,
      high = high,
      midpoint = midpoint,
      limits = limits,
      name = name
    )
  } else {
    defaults <- list(aesthetics = "fill", na.value = "grey50", guide = "colourbar")
    dots <- c(dots, defaults[setdiff(names(defaults), names(dots))])
    scale <- rlang::exec(
      ggplot2::continuous_scale,
      !!!dots,
      palette = residual_shading_palette(shade),
      # leave the residuals as they are: the palette is a function of them
      rescaler = function(x, ...) x,
      limits = limits,
      name = name
    )
  }

  if (identical(scale$guide, "colourbar")) {
    scale$guide <- guide_residual()
  }
  scale$residual_auto_title <- auto_title
  scale$residual_shading <- !is.null(shade)

  scale
}

# Construct the internal guide separately so explicit guide arguments supplied
# through scale_fill_residual() continue to take precedence.
guide_residual <- function() {
  guide <- ggplot2::guide_colourbar(
    theme = ggplot2::theme(
      legend.ticks = ggplot2::element_line(colour = "black", linewidth = 0.4),
      legend.text = ggplot2::element_text(
        margin = ggplot2::margin(5, 5, 5, 5)
      ),
      legend.title.position = "top"
    )
  )

  ggplot2::ggproto(
    NULL,
    GuideResidual,
    available_aes = guide$available_aes,
    params = c(guide$params, list(residual_auto_title = FALSE))
  )
}

# Values shown by the residual legend. An observed extreme is dropped when it
# would print the same one-decimal label as a fixed reference value or a
# supplied limit (which come first, so they are the ones kept). This covers
# exact coincidences and near ones, e.g. a floating-point minimum of -1e-14
# when O = E, which would otherwise add a "-0.0" label beside "0.0".
#
# The values -2, 2, -8 and 8 are marked as optional: they are labeled only where
# there is room (see drop_crowded_breaks()). -8 and 8 are there only when there
# are residuals beyond them, so a legend is never extended to reach them.
residual_legend_optional <- c(-8, 8, -2, 2)

residual_legend_breaks <- function(scale) {
  # Breaks supplied to scale_fill_residual(breaks = ) are used as given, so
  # the legend stays fixed when the data change (e.g. animation frames).
  if (is.numeric(scale$breaks)) {
    breaks <- scale$breaks[is.finite(scale$breaks)]
    return(sort(unique(breaks)))
  }

  observed <- scale$range$range
  observed <- observed[is.finite(observed)]
  if (length(observed) > 0) {
    observed <- range(observed)
  }

  supplied <- numeric()
  if (!is.null(scale$limits)) {
    supplied <- scale$get_limits()
    supplied <- supplied[is.finite(supplied)]
  }

  breaks <- c(-4, 0, 4, supplied, observed)
  if (isTRUE(scale$residual_shading)) {
    inside <- residual_legend_optional > min(breaks) &
      residual_legend_optional < max(breaks)
    # the colors do not change beyond supplied limits
    if (length(supplied) > 0) {
      inside <- inside & residual_legend_optional >= min(supplied) &
        residual_legend_optional <= max(supplied)
    }
    breaks <- c(breaks, residual_legend_optional[inside])
  }
  sort(breaks[!duplicated(round(breaks, 1))])
}

# Leave out the optional labels that would be too close to another one. `key` has
# the positions (0 to 1) in `.value`.
drop_crowded_breaks <- function(key, direction) {
  if (is.null(key$.optional) || !any(key$.optional)) {
    return(key)
  }
  min_gap <- residual_legend_min_gap(direction)
  keep <- !key$.optional
  # -8 and 8 before -2 and 2
  for (index in order(-abs(key$.residual))) {
    if (!keep[index]) {
      keep[index] <- all(abs(key$.value[keep] - key$.value[index]) >= min_gap)
    }
  }
  key[keep, , drop = FALSE]
}

residual_legend_labels <- function(scale, breaks) {
  labels <- scale$get_labels(breaks)

  # Keep custom labels untouched. For the default numeric labels, make the
  # positive sign explicit to match the two signed halves of the guide and
  # show a consistent tenths digit.
  if (inherits(scale$labels, "waiver")) {
    labels <- formatC(breaks, format = "f", digits = 1)
    positive <- breaks > 0
    labels[positive] <- paste0("+", labels[positive])
  }

  labels
}

residual_legend_colours <- function(scale, values, alpha = NA) {
  if (isTRUE(scale$residual_shading)) {
    # the colors do not depend on the range of the data, only on limits given
    if (!is.null(scale$limits)) {
      values <- scales::squish(values, range = scale$get_limits())
    }
    return(scales::alpha(scale$palette(values), alpha))
  }
  limits <- scale$get_limits()
  values <- scales::squish(values, range = limits)
  scales::alpha(scale$map(values), alpha)
}

spread_residual_legend_labels <- function(position, min_gap) {
  if (length(position) < 2) {
    return(position)
  }

  ordering <- order(position)
  spread <- position[ordering]
  for (index in 2:length(spread)) {
    spread[index] <- max(spread[index], spread[index - 1] + min_gap)
  }

  if (spread[length(spread)] > 1) {
    spread[length(spread)] <- 1
    for (index in (length(spread) - 1):1) {
      spread[index] <- min(spread[index], spread[index + 1] - min_gap)
    }
  }

  if (spread[1] < 0) {
    spread[1] <- 0
    for (index in 2:length(spread)) {
      spread[index] <- max(spread[index], spread[index - 1] + min_gap)
    }
  }

  result <- position
  result[ordering] <- spread
  result
}

# The least distance between labels, as a fraction of the bar
residual_legend_min_gap <- function(direction) {
  if (identical(direction, "horizontal")) 0.14 else 0.075
}

residual_legend_label_positions <- function(position, direction) {
  min_gap <- residual_legend_min_gap(direction)
  spread_residual_legend_labels(position, min_gap)
}

residual_legend_long_ticks <- function(position, direction) {
  label_position <- residual_legend_label_positions(position, direction)
  moved <- abs(label_position - position) > sqrt(.Machine$double.eps)
  min_gap <- residual_legend_min_gap(direction)
  vapply(seq_along(position), function(index) {
    !moved[index] && any(moved & abs(position[index] - position) < min_gap)
  }, logical(1))
}

GuideResidual <- ggplot2::ggproto(
  "GuideResidual",
  ggplot2::GuideColourbar,

  setup_elements = function(params, elements, theme) {
    if (identical(params$direction, "horizontal") && is.null(theme$legend.key.width)) {
      theme$legend.key.width <- grid::unit(1, "null")
    }
    if (identical(params$direction, "vertical") && is.null(theme$legend.key.height)) {
      theme$legend.key.height <- grid::unit(1, "null")
    }

    ggplot2::GuideColourbar$setup_elements(
      params = params,
      elements = elements,
      theme = theme
    )
  },

  process_layers = function(self, params, layers, data = NULL, theme = NULL) {
    # Residual fill is added by StatMosaic rather than appearing in the user's
    # aesthetic mapping, so ggplot2's ordinary mapped-aesthetic check cannot
    # see it. Retain the guide when such a layer contributes residual data,
    # while still respecting show.legend = FALSE.
    include <- vapply(seq_along(layers), function(index) {
      show <- layers[[index]]$show.legend
      hidden <- isFALSE(show) ||
        (!is.null(names(show)) && "fill" %in% names(show) && isFALSE(show[["fill"]]))
      has_residuals <- !is.null(data[[index]]) && ".residual" %in% names(data[[index]])
      !hidden && has_residuals
    }, logical(1))

    if (isTRUE(params$residual_auto_title) && any(include)) {
      types <- vapply(layers[include], function(layer) {
        type <- layer$mosaic_resolved_settings$residuals_type
        if (is.character(type) && length(type) == 1L) type else "pearson"
      }, character(1))
      params$title <- residual_legend_title(types)
    }

    # Both color and colour are normalised to colour in aes_params. With
    # multiple residual layers, retain the sign key unless every contributing
    # layer explicitly disables its cell outlines.
    outline_disabled <- vapply(which(include), function(index) {
      colour <- layers[[index]]$aes_params$colour
      length(colour) == 1 && is.na(colour)
    }, logical(1))
    params$draw_outline <- !length(outline_disabled) || !all(outline_disabled)

    # show the colors as they are seen in partly transparent tiles
    alpha <- residual_tile_alpha(layers[include], data[include])
    if (alpha < 1 && !is.null(params$decor)) {
      seen <- function(colour) {
        scales::alpha(mosaic_tile_seen(colour, alpha, NA), 1)
      }
      params$decor$colour <- seen(params$decor$colour)
      params$zero_colour <- seen(params$zero_colour)
    }

    processed <- ggplot2::GuideColourbar$process_layers(
      params = params,
      layers = layers,
      data = data,
      theme = theme
    )
    if (!is.null(processed)) {
      return(processed)
    }

    if (any(include)) params else NULL
  },

  extract_key = function(scale, aesthetic, ...) {
    if (scale$is_discrete()) {
      return(NULL)
    }

    breaks <- residual_legend_breaks(scale)
    if (length(breaks) == 0) {
      return(NULL)
    }

    key <- data.frame(residual_legend_colours(scale, breaks))
    names(key) <- aesthetic
    key$.value <- breaks
    key$.label <- residual_legend_labels(scale, breaks)
    key$.residual <- breaks
    key$.optional <- !is.numeric(scale$breaks) &
      isTRUE(scale$residual_shading) & breaks %in% residual_legend_optional
    key
  },

  extract_decor = function(scale, aesthetic, nbin = 300,
                           reverse = FALSE, alpha = NA, ...) {
    limits <- range(residual_legend_breaks(scale))
    values <- seq(limits[1], limits[2], length.out = nbin)
    decor <- data.frame(
      colour = residual_legend_colours(scale, values, alpha),
      value = values
    )

    if (reverse) {
      decor <- decor[nrow(decor):1, , drop = FALSE]
    }

    decor
  },

  extract_params = function(scale, params, title = ggplot2::waiver(), ...) {
    # Is the title the scale's default? Then process_layers() replaces it
    # with one naming the layers' kind of residuals.
    auto <- isTRUE(scale$residual_auto_title) && inherits(params$title, "waiver")
    params <- ggplot2::GuideColourbar$extract_params(
      scale = scale,
      params = params,
      title = title,
      ...
    )

    endpoints <- params$decor$value[c(1, nrow(params$decor))]
    params$zero <- scales::rescale(0, from = endpoints)
    params$zero_colour <- residual_legend_colours(scale, 0)
    params$positive_at_high_end <- endpoints[2] > endpoints[1]
    params$residual_auto_title <- auto
    params
  },

  build_ticks = function(key, elements, params, position = params$position) {
    key <- drop_crowded_breaks(key, params$direction)
    tick_index <- seq_along(key$.value)
    if (!params$draw_lim[1]) {
      tick_index <- tick_index[-1]
    }
    if (!params$draw_lim[2]) {
      tick_index <- tick_index[-length(tick_index)]
    }
    tick_position <- key$.value[tick_index]
    if (length(tick_position) == 0 || inherits(elements$ticks, "element_blank")) {
      return(grid::zeroGrob())
    }

    label_position <- residual_legend_label_positions(
      key$.value,
      params$direction
    )[tick_index]
    moved <- abs(label_position - tick_position) > sqrt(.Machine$double.eps)
    long_tick <- residual_legend_long_ticks(
      key$.value,
      params$direction
    )[tick_index]
    side <- elements$text_position
    count <- length(tick_position)

    if (identical(params$direction, "horizontal")) {
      edge <- if (identical(side, "top")) 1 else 0
      x <- grid::unit(rep(tick_position, each = 2), "npc")
      direction <- if (identical(side, "top")) 1 else -1
      tick_length <- grid::unit(ifelse(long_tick, 0.45, 0.15), "cm")
      y <- do.call(grid::unit.c, lapply(seq_len(count), function(index) {
        grid::unit.c(
          grid::unit(edge, "npc"),
          grid::unit(edge, "npc") + direction * tick_length[index]
        )
      }))
    } else {
      edge <- if (identical(side, "left")) 0 else 1
      direction <- if (identical(side, "left")) -1 else 1
      tick_length <- grid::unit(ifelse(long_tick, 0.45, 0.15), "cm")
      x <- do.call(grid::unit.c, lapply(seq_len(count), function(index) {
        grid::unit.c(
          grid::unit(edge, "npc"),
          grid::unit(edge, "npc") + direction * tick_length[index]
        )
      }))
      y <- grid::unit(rep(tick_position, each = 2), "npc")
    }

    ticks <- ggplot2::element_grob(
      elements$ticks,
      x = x,
      y = y,
      id.lengths = rep(2, count)
    )

    if (!any(moved)) {
      return(ticks)
    }

    tick_position <- tick_position[moved]
    label_position <- label_position[moved]
    leader_count <- length(tick_position)
    if (identical(params$direction, "horizontal")) {
      x <- grid::unit(
        as.vector(rbind(tick_position, tick_position, label_position, label_position)),
        "npc"
      )
      y <- rep(
        grid::unit(edge, "npc") + direction * grid::unit(c(0.15, 0.30, 0.30, 0.45), "cm"),
        leader_count
      )
    } else {
      x <- rep(
        grid::unit(edge, "npc") + direction * grid::unit(c(0.15, 0.30, 0.30, 0.45), "cm"),
        leader_count
      )
      y <- grid::unit(
        as.vector(rbind(tick_position, tick_position, label_position, label_position)),
        "npc"
      )
    }

    leaders <- ggplot2::element_grob(
      elements$ticks,
      x = x,
      y = y,
      id.lengths = rep(4, leader_count)
    )
    grid::grobTree(ticks, leaders)
  },

  build_labels = function(key, elements, params) {
    key <- drop_crowded_breaks(key, params$direction)
    label_position <- residual_legend_label_positions(
      key$.value,
      params$direction
    )
    moved <- abs(label_position - key$.value) > sqrt(.Machine$double.eps)
    long_tick <- residual_legend_long_ticks(key$.value, params$direction)
    offset <- grid::unit(ifelse(moved | long_tick, 0.60, 0.20), "cm")

    if (identical(params$direction, "horizontal")) {
      side <- elements$text_position
      x <- grid::unit(label_position, "npc")
      offset <- grid::unit(ifelse(long_tick | moved, 0.60, 0.20), "cm")
      y <- if (identical(side, "top")) {
        grid::unit(0, "npc") + offset
      } else {
        grid::unit(1, "npc") - offset
      }
      hjust <- 0.5
      vjust <- if (identical(side, "top")) 0 else 1
    } else {
      side <- elements$text_position
      direction <- if (identical(side, "left")) -1 else 1
      x <- direction * offset
      y <- grid::unit(label_position, "npc")
      hjust <- if (identical(side, "left")) 1 else 0
      vjust <- 0.5
    }

    list(labels = ggplot2::element_grob(
      elements$text,
      label = key$.label,
      x = x,
      y = y,
      hjust = hjust,
      vjust = vjust
    ))
  },

  build_decor = function(decor, grobs, elements, params) {
    result <- ggplot2::GuideColourbar$build_decor(
      decor = decor,
      grobs = grobs,
      elements = elements,
      params = params
    )

    zero <- params$zero
    positive_at_high_end <- params$positive_at_high_end
    zero_gap <- 0.012
    below_zero <- max(0, zero - zero_gap / 2)
    above_zero <- min(1, zero + zero_gap / 2)

    if (identical(params$direction, "horizontal")) {
      positive_x <- if (positive_at_high_end) c(above_zero, 1, 1, above_zero) else c(below_zero, 0, 0, below_zero)
      negative_x <- if (positive_at_high_end) c(below_zero, 0, 0, below_zero) else c(above_zero, 1, 1, above_zero)
      positive_y <- negative_y <- c(0, 0, 1, 1)
      zero_band <- grid::rectGrob(
        x = grid::unit(zero, "npc"),
        y = grid::unit(0.5, "npc"),
        width = grid::unit(zero_gap, "npc"),
        height = grid::unit(1, "npc"),
        gp = grid::gpar(col = NA, fill = params$zero_colour)
      )
    } else {
      positive_y <- if (positive_at_high_end) c(above_zero, 1, 1, above_zero) else c(below_zero, 0, 0, below_zero)
      negative_y <- if (positive_at_high_end) c(below_zero, 0, 0, below_zero) else c(above_zero, 1, 1, above_zero)
      positive_x <- negative_x <- c(0, 0, 1, 1)
      zero_band <- grid::rectGrob(
        x = grid::unit(0.5, "npc"),
        y = grid::unit(zero, "npc"),
        width = grid::unit(1, "npc"),
        height = grid::unit(zero_gap, "npc"),
        gp = grid::gpar(col = NA, fill = params$zero_colour)
      )
    }

    if (isTRUE(params$draw_outline)) {
      outline <- grid::grobTree(
        grid::polylineGrob(
          x = grid::unit(positive_x, "npc"),
          y = grid::unit(positive_y, "npc"),
          gp = grid::gpar(col = "darkblue", lwd = 1, lty = "solid")
        ),
        grid::polylineGrob(
          x = grid::unit(negative_x, "npc"),
          y = grid::unit(negative_y, "npc"),
          gp = grid::gpar(col = "darkred", lwd = 1, lty = "dashed")
        )
      )
      result$frame <- grid::grobTree(result$frame, zero_band, outline)
    } else {
      result$frame <- grid::grobTree(result$frame, zero_band)
    }
    result
  }
)

#' @rdname scale_fill_residual
#' @export
scale_fill_residuals <- scale_fill_residual  # Alias for plural form
