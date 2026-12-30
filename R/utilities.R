
"%||%" <- function(a, b) {
  if (!is.null(a)) a else b
}

in_data <- function(data, variable) {
  length(intersect(names(data), variable)) > 0
}

parse_product_formula <- getFromNamespace("parse_product_formula", "productplots")

#' Wrapper for a list
#'
#' @param ... Unquoted variables going into the product plot.
#' @return A list of expressions (see [rlang::exprs()]), one per argument,
#'   used inside `aes()` to mark the variables that define the mosaic's
#'   product formula.
#' @export
#' @examples
#' data(titanic)
#' ggplot(data = titanic,
#'        aes(x = product(Survived, Class), fill = Survived)) +
#'   geom_mosaic()
product <- function(...) {
  rlang::exprs(...)
}

# Turn a mosaic mapping into ordinary ggplot2 mappings backed by safe,
# syntactic variable names.  Mosaic calculations pass their variables through
# formulas and productplots::margin(), so using expression text (for example,
# "factor(cyl)") as a data-frame column name is not reliable.
prepare_mosaic_mapping <- function(mapping = NULL,
                                   aesthetics = c("fill", "alpha")) {
  if (is.null(mapping)) {
    mapping <- ggplot2::aes()
  }

  if (!is.null(mapping$y)) {
    stop("stat_mosaic() must not be used with a y aesthetic.", call. = FALSE)
  }
  mapping$y <- structure(1L, class = "productlist")

  product_quosures <- function(mapping_quo) {
    if (is.null(mapping_quo)) {
      return(list())
    }

    expr <- rlang::quo_get_expr(mapping_quo)
    if (rlang::is_call(expr) && identical(rlang::call_name(expr), "product")) {
      env <- rlang::quo_get_env(mapping_quo)
      return(lapply(rlang::call_args(expr), rlang::new_quosure, env = env))
    }

    list(mapping_quo)
  }

  same_expression <- function(lhs, rhs) {
    identical(rlang::quo_get_expr(lhs), rlang::quo_get_expr(rhs))
  }

  x_quos <- product_quosures(mapping$x)
  cond_quos <- product_quosures(mapping$conds)
  x_names <- if (length(x_quos)) paste0(".mosaic_x", seq_along(x_quos)) else character()
  cond_names <- if (length(cond_quos)) paste0(".mosaic_cond", seq_along(cond_quos)) else character()

  labels <- stats::setNames(
    c(vapply(x_quos, rlang::as_label, character(1)),
      vapply(cond_quos, rlang::as_label, character(1))),
    c(x_names, cond_names)
  )

  aesthetic_vars <- stats::setNames(vector("list", length(aesthetics)), aesthetics)
  extra_names <- character()
  extra_quos <- list()
  computed <- character()

  for (aesthetic in aesthetics) {
    aesthetic_quo <- mapping[[aesthetic]]
    if (is.null(aesthetic_quo)) {
      next
    }
    # e.g. alpha = after_stat(.proportion): a value computed from the tiles,
    # which ggplot2 fills in later, not a variable to split them by
    if (is_computed_mapping(aesthetic_quo)) {
      computed <- c(computed, aesthetic)
      next
    }

    matching_x <- which(vapply(
      x_quos,
      same_expression,
      logical(1),
      rhs = aesthetic_quo
    ))

    if (length(matching_x)) {
      aesthetic_vars[[aesthetic]] <- x_names[[matching_x[[1]]]]
      next
    }

    internal_name <- paste0(".mosaic_", aesthetic)
    # A repeated aesthetic name is not expected, but keep IDs unique if this
    # helper is extended to accept aliases in the future.
    if (internal_name %in% c(x_names, cond_names, extra_names)) {
      internal_name <- paste0(internal_name, length(extra_names) + 1L)
    }
    aesthetic_vars[[aesthetic]] <- internal_name
    extra_names <- c(extra_names, internal_name)
    extra_quos[[internal_name]] <- aesthetic_quo
    labels[[internal_name]] <- rlang::as_label(aesthetic_quo)
  }

  # Preserve the historical partition order: mapped aesthetics that are not
  # already in product() are innermost, followed by the product variables.
  margin_names <- c(extra_names, x_names)

  if (length(x_quos)) {
    mapping$x <- structure(1L, class = "productlist")
  }
  if (length(cond_quos)) {
    mapping$conds <- structure(1L, class = "productlist")
  }

  for (internal_name in names(extra_quos)) {
    mapping[[internal_name]] <- extra_quos[[internal_name]]
  }
  for (i in seq_along(x_names)) {
    mapping[[x_names[[i]]]] <- x_quos[[i]]
  }
  for (i in seq_along(cond_names)) {
    mapping[[cond_names[[i]]]] <- cond_quos[[i]]
  }

  list(
    mapping = mapping,
    spec = list(
      marg = margin_names,
      cond = cond_names,
      axis = c(x_names, cond_names),
      labels = labels,
      aesthetics = aesthetic_vars,
      computed = computed
    )
  )
}

# Is this mapping made with after_stat() or after_scale()? A stage() mapping
# also has a variable to start with, so it is not counted here.
is_computed_mapping <- function(quo) {
  calls <- all.names(rlang::quo_get_expr(quo))
  any(c("after_stat", "after_scale") %in% calls) && !"stage" %in% calls
}

mosaic_formula <- function(spec, response = "weight") {
  marg <- spec$marg %||% character()
  cond <- spec$cond %||% character()
  rhs <- if (length(marg)) paste(marg, collapse = "+") else "1"

  formula <- paste(response, "~", rhs)
  if (length(cond)) {
    formula <- paste(formula, paste(cond, collapse = "+"), sep = "|")
  }
  stats::as.formula(formula)
}

# `layer_class` is an internal ggplot2 extension point. Keep the lookup and all
# parent dispatch in one place so compatibility changes are localized.
.ggplot2_layer_parent <- getFromNamespace("Layer", "ggplot2")

.mosaic_inherit_setting <- structure(
  "<inherited>",
  class = "ggmosaic_inherit_setting"
)

is_mosaic_inherit_setting <- function(x) {
  inherits(x, "ggmosaic_inherit_setting")
}

resolve_mosaic_layer_settings <- function(stat_params, defaults,
                                          plot_settings = list()) {
  applicable <- intersect(names(defaults), names(stat_params))
  resolved <- list()

  for (setting in applicable) {
    value <- stat_params[[setting]]
    if (is_mosaic_inherit_setting(value)) {
      if (setting %in% names(plot_settings)) {
        resolved[setting] <- plot_settings[setting]
      } else {
        resolved[setting] <- defaults[setting]
      }
    } else {
      resolved[setting] <- stat_params[setting]
    }
  }

  resolved
}

LayerMosaic <- ggplot2::ggproto(
  "LayerMosaic", .ggplot2_layer_parent,

  setup_layer = function(self, data, plot) {
    data <- ggplot2::ggproto_parent(
      .ggplot2_layer_parent, self
    )$setup_layer(data, plot)

    prepared <- prepare_mosaic_mapping(
      self$computed_mapping,
      self$mosaic_aesthetics
    )
    self$computed_mapping <- prepared$mapping
    self$mosaic_computed_spec <- prepared$spec
    self$mosaic_resolved_settings <- resolve_mosaic_layer_settings(
      self$stat_params,
      self$mosaic_setting_defaults,
      plot$ggmosaic2_settings %||% list()
    )
    # A new build starts when the plot's scales (cloned for each build) have not
    # yet been marked by it: reset the count of map_statistic() calls and the
    # queues below.
    if (!identical(plot$scales$mosaic_owner, plot$scales)) {
      plot$scales$mosaic_owner <- plot$scales
      plot$scales$mosaic_map_calls <- 0L
      for (layer in plot$layers) {
        if (inherits(layer, "LayerMosaic")) {
          layer$mosaic_facet_queue <- list()
          layer$mosaic_panels_queue <- list()
        }
      }
      plot$scales$mosaic_panels <- list()
    }
    # With a table of expected frequencies in a faceted plot, the layer's own
    # data decide which facet variables it has (see compute_statistic()): keep
    # what that needs, before aesthetics are computed. setup_layer() and
    # compute_statistic() run for every layer in order, so a queue gives each
    # occurrence of a layer object that is in the plot twice its own entry.
    self$mosaic_facet_queue <- c(self$mosaic_facet_queue, list(
      if (is_expected_table(self$mosaic_resolved_settings$expected) &&
          length(facet_specs(plot$facet))) {
        facet_data_needed(data, plot$facet)
      }
    ))
    self$mosaic_data_panels <- NULL

    data
  },

  compute_statistic = function(self, data, layout) {
    original_params <- self$stat_params
    on.exit(self$stat_params <- original_params, add = TRUE)
    # this occurrence's entry (see setup_layer())
    queue <- self$mosaic_facet_queue
    facet_data <- if (length(queue)) queue[[1]]
    self$mosaic_facet_queue <- queue[-1]

    resolved_params <- original_params
    for (setting in names(self$mosaic_resolved_settings)) {
      resolved_params[setting] <- self$mosaic_resolved_settings[setting]
    }

    # An expected table is compared panel by panel: with facets, slice it at
    # each panel's facet values (the stat picks its panel's table). Only the
    # panels that have data in this layer are prepared, and only the facet
    # variables that the layer's own data has are used, as ggplot2 decides
    # (it repeats the data of a layer that lacks one in every panel).
    if (is_expected_table(resolved_params$expected)) {
      # checked here, where an error stops the plot (in the stat, ggplot2
      # would turn it into a warning and drop the layer)
      if (identical(resolved_params$residuals_type, "rstandard")) {
        check_rstandard_table(resolved_params$expected)
      }
      present <- facet_vars_in_data(
        layout$facet, facet_data$data, layout$facet_params$.possible_columns,
        facet_data$have
      )
      resolved_params["expected"] <- list(
        expected_by_panel(resolved_params$expected, layout, data, present)
      )
    }
    self$mosaic_data_panels <- unique(as.character(data$PANEL))
    self$mosaic_panels_queue <- c(self$mosaic_panels_queue,
                                  list(self$mosaic_data_panels))

    if ("mosaic_spec" %in% self$stat$parameters(TRUE)) {
      resolved_params["mosaic_spec"] <- list(self$mosaic_computed_spec)
    }
    self$stat_params <- resolved_params

    ggplot2::ggproto_parent(
      .ggplot2_layer_parent, self
    )$compute_statistic(data, layout)
  },

  # With `expected` and no fill mapping, StatMosaic puts the Pearson residuals
  # in `fill`. That aesthetic was never mapped, so ggplot2 has created no fill
  # scale for it, and the raw numbers would reach the grid colour code. Supply
  # the residual scale in that case; any fill scale the user added wins.
  # (ggplot_build() works on a clone of the plot, so this does not modify
  # the user's plot object.)
  #
  # A fixed fill (`fill = "white"`) is applied to the tiles by the geom
  # instead, so the stat's residual fill is dropped: no residual scale or
  # legend is added, and no fill scale (one the user added) is trained on it.
  #
  # A mosaic-text layer with the automatic residual fill sits on tiles, which
  # in each panel may have a fixed fill (see mosaic_tile_background()). Then
  # its rows get that fill and alpha in the columns `.tile_fill` and
  # `.tile_alpha`, which are not aesthetics, so no scale sees them; its
  # automatic text colour contrasts with them (mosaic_text_auto_colour()). Only
  # rows on residual-shaded tiles keep a `fill`, so only they train the
  # residual scale (and need it). The boxes of labels take the tile colour in
  # `.box_fill`, applied after the scales (compute_geom_2()).
  map_statistic = function(self, data, plot) {
    # Which layer of the plot is this? A layer object can be in the plot twice
    # (at different stacking positions), so count: map_statistic() is called
    # once per layer, in order, in each build (the plot's scales are cloned
    # for each build, and keep the count).
    calls <- (plot$scales$mosaic_map_calls %||% 0L) + 1L
    plot$scales$mosaic_map_calls <- calls
    own <- which(vapply(plot$layers, inherits, logical(1), "LayerMosaic"))
    position <- if (calls <= length(own)) own[[calls]] else NULL
    # the panels this occurrence has data in, kept for the text layers above
    queue <- self$mosaic_panels_queue
    if (!is.null(position)) {
      store <- plot$scales$mosaic_panels %||% list()
      store[position] <- list(if (length(queue)) queue[[1]])
      plot$scales$mosaic_panels <- store
    }
    self$mosaic_panels_queue <- queue[-1]

    data <- ggplot2::ggproto_parent(
      .ggplot2_layer_parent, self
    )$map_statistic(data, plot)

    if (all(c("fill", ".residual") %in% names(data)) &&
        is.numeric(data$fill) &&
        isTRUE(all.equal(data$fill, data$.residual, check.attributes = FALSE))) {
      fill_scale <- plot$scales$get_scales("fill")
      has_scale <- !is.null(fill_scale)
      # numbers cannot go to a discrete fill scale (some layer maps fill to a
      # variable): the residuals then do not shade this layer
      discrete <- has_scale && inherits(fill_scale, "ScaleDiscrete")
      background <- if (inherits(self$geom, "GeomMosaicText") &&
                        !"fill" %in% names(self$aes_params)) {
        mosaic_tile_background(plot, data$PANEL, position)
      }
      if ("fill" %in% names(self$aes_params)) {
        data$fill <- NULL
      } else if (!is.null(background)) {
        data$.tile_fill <- background$fill
        data$.tile_alpha <- background$alpha
        data$.tile_under <- background$under
        if (isTRUE(self$geom_params$as.label)) {
          # known tile colours now; tiles of mapped alpha, and residual ones,
          # once the scales are applied (compute_geom_2())
          data$.box_fill <- ifelse(
            background$residual | (is.na(background$alpha) & !is.na(background$fill)),
            NA_character_,
            ifelse(is.na(background$fill), "white", background$fill)
          )
        }
        if (any(background$residual) && !discrete) {
          data$fill[!background$residual] <- NA
          if (!has_scale) plot$scales$add(scale_fill_residual())
        } else {
          data$fill <- NULL
        }
      } else if (discrete && inherits(self$geom, "GeomMosaicText")) {
        data$fill <- NULL
      } else if (discrete) {
        stop("Residual shading needs a continuous fill scale, but the plot's ",
             "fill scale is discrete. Map `fill` in this layer, set a fixed ",
             "`fill`, or use scale_fill_residual().", call. = FALSE)
      } else if (!has_scale) {
        plot$scales$add(scale_fill_residual())
      }
    }

    data
  },

  # Apply the label boxes' tile colour (`.box_fill`, see map_statistic()) once
  # the scales have been applied. Rows with none given (NA) and a tile fill of
  # mapped alpha get the colour that is seen: the tile over what is under it
  # (white where that is not known).
  compute_geom_2 = function(self, data, params = self$aes_params,
                            theme = NULL, ...) {
    if (".box_fill" %in% names(data) && !"fill" %in% names(params)) {
      n <- nrow(data)
      fill <- data[["fill"]]
      fill <- if (is.null(fill)) rep(NA_character_, n) else as.character(fill)
      box <- data$.box_fill
      mapped <- is.na(box) & !is.na(data$.tile_fill) & is.na(data$.tile_alpha)
      if (any(mapped)) {
        alpha <- if (isTRUE(data$.alpha_mapped[1])) {
          data$alpha
        } else {
          rep(mosaic_tile_alpha(), n)
        }
        seen <- mosaic_tile_seen(data$.tile_fill, alpha, data$.tile_under)
        box[mapped] <- ifelse(is.na(seen), "white", seen)[mapped]
      }
      set <- !is.na(box)
      fill[set] <- box[set]
      data$fill <- fill
    }
    ggplot2::ggproto_parent(
      .ggplot2_layer_parent, self
    )$compute_geom_2(data, params, theme, ...)
  }
)

# The colour that is seen where a tile of fill `fill` and alpha `alpha` (as
# scales::alpha() applies it: an NA alpha keeps the alpha of the colour) is
# drawn over `under`: a colour, NA for the white page, or "unknown" (tiles of
# unknown colour below), where only an opaque tile is known. Vectorised;
# returns opaque colours, and NA where the colour is not known.
mosaic_tile_seen <- function(fill, alpha, under) {
  n <- length(fill)
  alpha <- rep_len(as.numeric(alpha), n)
  alpha[!is.na(alpha)] <- pmin(pmax(alpha[!is.na(alpha)], 0), 1)
  under <- rep_len(as.character(under), n)
  unknown <- !is.na(under) & under == "unknown"
  below <- matrix(255, 3, n)
  known <- !is.na(under) & !unknown
  if (any(known)) {
    below[, known] <- tryCatch(grDevices::col2rgb(under[known]),
                               error = function(e) matrix(255, 3, sum(known)))
  }
  # the colour as drawn: the same conversion as for fixed tiles (drawn())
  top <- tryCatch(grDevices::col2rgb(scales::alpha(fill, alpha), alpha = TRUE),
                  error = function(e) rbind(matrix(255, 3, n), 255))
  a <- top[4, ] / 255
  seen <- sweep(top[1:3, , drop = FALSE], 2, a, `*`) +
    sweep(below, 2, 1 - a, `*`)
  seen <- round(seen)
  out <- grDevices::rgb(seen[1, ], seen[2, ], seen[3, ], maxColorValue = 255)
  out[unknown & a < 1] <- NA_character_
  out
}

# What the mosaic tiles behind the rows of a text layer look like, by `panel`.
# Only the GeomMosaic layers drawn before (below) the text layer, which is
# layer number `position` of the plot, count. In each panel, those with data in
# it are walked from the top down, as drawn: a tile is its fill with its
# alpha, as scales::alpha(fill, alpha) renders it (an NA alpha keeps the alpha
# of the colour; the default alpha of the geom applies when none is set).
# * transparent tiles (alpha 0 once drawn) are skipped;
# * a fully opaque fixed tile is the background, and nothing below it matters;
#   translucent fixed tiles above it (or above the white page) are blended over
#   it, in drawing order;
# * a layer that is not a fixed fill (residual-shaded or mapped) reached before
#   an opaque one: the tiles are not known, and the text needs the residual
#   fill;
# * a fixed fill with a mapped alpha, on top: its fill is given, and each text
#   row's alpha is its alpha, if the text layer maps alpha with the same
#   expression (otherwise the tiles are not known); `under` is what it is drawn
#   over: a colour, NA for the page, or "unknown" when a tile that is residual-
#   shaded or of mapped alpha is below, in which case only rows of alpha 1 are
#   known;
# * no visible tiles: no fill is known, but none is needed.
# Returns a list of `fill`, `alpha`, `under` and `residual` for each row, or
# NULL when no GeomMosaic layer is below the text (a text-only plot).
mosaic_tile_background <- function(plot, panel, position = NULL) {
  tiles <- plot$layers
  below <- seq_along(tiles)
  if (!is.null(position)) {
    below <- seq_len(position - 1L)
  }
  below <- Filter(function(j) inherits(tiles[[j]]$geom, "GeomMosaic"), below)
  if (!length(below)) {
    return(NULL)
  }
  # the panels with data of each tile layer, by its place in the plot (a layer
  # object may be in it twice); see map_statistic()
  panels_of <- function(j) {
    store <- plot$scales$mosaic_panels
    if (j <= length(store)) store[[j]] else tiles[[j]]$mosaic_data_panels
  }
  alpha_mapping <- function(layer) {
    mapped <- layer$computed_mapping$alpha
    if (rlang::is_quosure(mapped)) mapped
  }
  # the same mapping: the same expression, in the same environment (a local
  # variable of the same name may stand for something else)
  # (and, as the mapping reads the layers' data, from the same data: both
  # layers use the plot's data, or both have the same data frame)
  same_data <- function(a, b) {
    a <- a$data
    b <- b$data
    if (inherits(a, "waiver") || inherits(b, "waiver")) {
      inherits(a, "waiver") && inherits(b, "waiver")
    } else {
      is.data.frame(a) && is.data.frame(b) && identical(a, b)
    }
  }
  same_alpha <- function(a, b, layer_a, layer_b) {
    !is.null(a) && !is.null(b) &&
      identical(rlang::quo_get_expr(a), rlang::quo_get_expr(b)) &&
      identical(rlang::quo_get_env(a), rlang::quo_get_env(b)) &&
      same_data(layer_a, layer_b)
  }
  text_alpha <- if (!is.null(position)) alpha_mapping(plot$layers[[position]])
  unresolved <- list(fill = NA_character_, alpha = NA_real_,
                     under = NA_character_, residual = TRUE)
  none <- list(fill = NA_character_, alpha = NA_real_,
               under = NA_character_, residual = FALSE)
  # the colour and opacity of a fixed fill as drawn (NULL if not a colour)
  drawn <- function(fill, alpha) {
    tryCatch({
      rgba <- grDevices::col2rgb(scales::alpha(fill, alpha), alpha = TRUE)[, 1]
      list(rgb = rgba[1:3], alpha = rgba[[4]] / 255)
    }, error = function(e) NULL)
  }
  hex <- function(rgb) {
    rgb <- round(rgb)
    grDevices::rgb(rgb[[1]], rgb[[2]], rgb[[3]], maxColorValue = 255)
  }
  # blend translucent tiles (topmost first) over `under` (a colour)
  blend <- function(stack, under) {
    colour <- grDevices::col2rgb(under)[, 1]
    for (tile in rev(stack)) {
      colour <- tile$alpha * tile$rgb + (1 - tile$alpha) * colour
    }
    colour
  }
  lookup <- function(p) {
    here <- lapply(Filter(function(j) p %in% panels_of(j), below),
                   function(j) tiles[[j]])
    if (!length(here)) {
      return(unresolved)
    }
    stack <- list()  # visible fixed tiles from the top down
    top_mapped <- NULL
    unknown_below <- FALSE
    for (i in rev(seq_along(here))) {
      layer <- here[[i]]
      fill <- layer$aes_params$fill
      alpha_set <- "alpha" %in% names(layer$aes_params)
      alpha <- if (alpha_set) layer$aes_params$alpha else mosaic_tile_alpha()
      alpha <- if (length(alpha) == 1 && is.numeric(alpha)) alpha else NA_real_
      maps_alpha <- !alpha_set && !is.null(layer$computed_mapping$alpha)
      if (!is.null(fill) && length(fill) == 1 && is.na(fill)) {
        next  # fill NA: transparent
      }
      if (!"fill" %in% names(layer$aes_params)) {
        if (isTRUE(alpha == 0)) next
        if (is.null(top_mapped)) {
          return(unresolved)
        }
        unknown_below <- TRUE  # residual or mapped tiles under the top tile
        break
      }
      if (!is.character(fill) || length(fill) != 1) {
        return(none)
      }
      if (maps_alpha) {
        if (!is.null(top_mapped)) {
          unknown_below <- TRUE  # of unknown opacity, under the top tile
          break
        }
        if (length(stack)) {
          return(none)  # of unknown opacity, under known tiles
        }
        # the text's alpha is the tile's only if it is mapped the same way
        if (!same_alpha(text_alpha, alpha_mapping(layer), plot$layers[[position]], layer) ||
            is.null(drawn(fill, 1))) {
          return(none)
        }
        top_mapped <- fill
        next
      }
      tile <- drawn(fill, alpha)
      if (is.null(tile)) {
        return(unresolved)  # not a colour
      }
      if (tile$alpha == 0) next
      stack <- c(stack, list(c(tile, list(fill = fill))))
      if (tile$alpha == 1) {
        break
      }
    }
    if (!length(stack) && is.null(top_mapped)) {
      return(none)
    }
    if (!is.null(top_mapped)) {
      under <- if (unknown_below) {
        "unknown"
      } else if (length(stack)) {
        hex(blend(stack, "white"))
      } else {
        NA_character_
      }
      return(list(fill = top_mapped, alpha = NA_real_, under = under,
                  residual = FALSE))
    }
    list(fill = hex(blend(stack, "white")), alpha = 1,
         under = NA_character_, residual = FALSE)
  }
  panel <- as.character(panel)
  panels <- unique(panel)
  found <- lapply(panels, lookup)
  at <- match(panel, panels)
  list(
    fill = vapply(found, function(f) f$fill, character(1))[at],
    alpha = vapply(found, function(f) f$alpha, numeric(1))[at],
    under = vapply(found, function(f) f$under, character(1))[at],
    residual = vapply(found, function(f) f$residual, logical(1))[at]
  )
}

# Construct an ordinary ggplot2 layer immediately. Mosaic mappings and shared
# settings are resolved later, in LayerMosaic$setup_layer(), when the final
# plot mapping and metadata are available.
mosaic_layer <- function(data, mapping, stat, geom, position, show.legend,
                         inherit.aes, aesthetics, params,
                         setting_defaults = list()) {
  layer <- ggplot2::layer(
    data = data,
    mapping = mapping,
    stat = stat,
    geom = geom,
    position = position,
    show.legend = show.legend,
    inherit.aes = inherit.aes,
    check.aes = FALSE,
    layer_class = LayerMosaic,
    params = params
  )
  layer$mosaic_aesthetics <- aesthetics
  layer$mosaic_setting_defaults <- setting_defaults
  layer
}

#' @export
ggplot_add.LayerMosaic <- function(object, plot, ...) {
  plot <- NextMethod()

  # ggplot2 discovers extension scale constructors in the plot environment.
  # Install them privately so namespace-only calls work without attaching the
  # package. This is harmless when the package is attached as well.
  if (!exists("scale_x_productlist", envir = plot$plot_env,
              mode = "function", inherits = TRUE)) {
    plot$plot_env <- rlang::env(
      plot$plot_env,
      scale_x_productlist = scale_x_productlist,
      scale_y_productlist = scale_y_productlist
    )
  }

  plot
}

is.formula <- function (x) inherits(x, "formula")

is.discrete <- function(x) {
  is.factor(x) || is.character(x) || is.logical(x)
}

product_names <- function() {
  function(x) {
    #cat(" in product_breaks\n")
    #browser()
    unique(x)
  }
}

product_breaks <- function() {
  function(x) {
    #cat(" in product_breaks\n")
    #browser()
    unique(x)
  }
}

product_labels <- function() {
  function(x) {
    #cat(" in product_labels\n")
    #browser()

    unique(x)
  }
}

is.waive <- function(x) inherits(x, "waiver")




## copied from ggplot2
# Uniform positions for jittered points: `n[i]` points in cell i, each cell
# identified by `key[i]` (its panel and label). With a seed, every cell has
# its own random streams (one for x, one for y), derived from the seed and
# the cell's key. So a cell's points do not depend on the other cells, and a
# cell keeping k points keeps the same k positions when its count changes
# (as in mosaic_animate()): points only appear or disappear. Without a seed
# (NULL), plain draws. Returns list(x, y), cell by cell.
cell_uniforms <- function(n, key, seed = NULL) {
  n <- as.integer(n)
  if (is.null(seed)) {
    total <- sum(n)
    return(list(x = stats::runif(total), y = stats::runif(total)))
  }
  modulus <- 2147483647  # .Machine$integer.max, the largest valid seed
  base <- as.numeric(seed) %% modulus
  hash <- vapply(as.character(key), function(k) {
    h <- 0
    for (code in utf8ToInt(k)) h <- (h * 31 + code) %% modulus
    h
  }, numeric(1), USE.NAMES = FALSE)
  draw <- function(offset) {
    unlist(lapply(seq_along(n), function(i) {
      if (n[i] <= 0) return(numeric(0))
      withr::with_seed((base + 2 * hash[i] + offset) %% modulus, stats::runif(n[i]))
    }))
  }
  list(x = draw(0), y = draw(1))
}

with_seed_null <- function(seed, code) {
  if (is.null(seed)) {
    code
  } else {
    withr::with_seed(seed, code)
  }
}


# A seed for the layer's random points, chosen without drawing a random
# number (any draw would change the user's stream: withr::with_preserve_seed()
# restores .Random.seed but not every generator's other state, such as the
# cached normal of normal.kind = "Box-Muller"). It is a hash of the current
# state of the generator, so it follows set.seed() and is the same for layers
# created with no random draws in between. Before the generator has been
# initialised there is no state to use, so the time, process id and a counter
# are used (and .Random.seed is not created).
mosaic_seed_state <- new.env()
mosaic_seed_state$calls <- 0

mosaic_default_seed <- function() {
  state <- get0(".Random.seed", envir = globalenv(), inherits = FALSE)
  modulus <- .Machine$integer.max
  if (is.null(state)) {
    # a counter keeps calls within the same millisecond apart
    mosaic_seed_state$calls <- mosaic_seed_state$calls + 1
    return(as.integer(
      (as.numeric(Sys.getpid()) * 1e6 + as.numeric(Sys.time()) * 1e3 +
         mosaic_seed_state$calls * 7919) %% modulus
    ) + 1L)
  }
  state <- as.numeric(state)
  state[is.na(state)] <- 7  # NA_integer_ is a valid element of the state
  hash <- 17
  for (value in state) {
    hash <- (hash * 31 + (value %% modulus)) %% modulus
  }
  as.integer(floor(hash)) + 1L
}
