# Shading schemes for scale_fill_residual(): functions from residuals to fills.

# The fills of the "graded" and "friendly" schemes at |residual| = 2, 4 and 8
# (and, for "graded", a faint tint at 1). The reds and blues at each value are
# about equally far from white.
residual_shades <- list(
  negative = c("1" = "#FCF0ED", "2" = "#F0B4A8", "4" = "#B2182B", "8" = "#67001F"),
  positive = c("1" = "#EEF3FA", "2" = "#ABC8E4", "4" = "#1F50AA", "8" = "#053061")
)

# Colors fixed at residuals of 0, 1, 2, 4 and 8, and interpolated between them
shade_graded <- function(residuals) {
  at <- as.numeric(names(residual_shades$negative))
  ramp <- scales::pal_gradient_n(
    c(rev(residual_shades$negative), "#FFFFFF", residual_shades$positive),
    values = scales::rescale(c(-rev(at), 0, at), to = c(0, 1))
  )
  ramp(scales::rescale(scales::squish(residuals, c(-8, 8)),
                       to = c(0, 1), from = c(-8, 8)))
}

# White for |residual| < 2, a light shade from 2, and a full one from 4. The
# tolerance keeps a residual of 2 or 4, give or take rounding error, in the
# upper class on both sides.
shade_friendly <- function(residuals) {
  class <- findInterval(abs(residuals) + sqrt(.Machine$double.eps), c(2, 4)) + 1
  negative <- c("#FFFFFF", residual_shades$negative[c("2", "4")])
  positive <- c("#FFFFFF", residual_shades$positive[c("2", "4")])
  unname(ifelse(residuals < 0, negative[class], positive[class]))
}

# The `shading` argument as a function of residuals, or NULL for "gradient"
resolve_residual_shading <- function(shading, arg = "`shading`") {
  schemes <- c("graded", "friendly", "gradient")
  if (is.character(shading) && length(shading) == 1 && shading %in% schemes) {
    return(switch(shading,
      graded = shade_graded,
      friendly = shade_friendly,
      gradient = NULL
    ))
  }
  if (!is.function(shading)) {
    stop(arg, " must be one of ", paste0('"', schemes, '"', collapse = ", "),
         ", or a function that takes residuals and returns colors.",
         call. = FALSE)
  }

  needs <- paste0(
    arg, " must be a function that takes a vector of residuals and returns ",
    "one color for each. (Shading functions from vcd can be used only if they ",
    "need nothing but the residuals, as `vcd::shading_Friendly` does.)"
  )
  # vcd's shading_*() are generators: calling one gives the shading function
  if (inherits(shading, "grapcon_generator")) {
    shading <- tryCatch(shading(), error = function(e) {
      stop(needs, "\nThe error was: ", conditionMessage(e), call. = FALSE)
    })
  }
  fills <- function(residuals) {
    result <- shading(residuals)
    # vcd's shading functions return a list of graphical parameters
    if (is.list(result)) result <- result$fill
    unname(result)
  }
  trial <- c(-5, -3, 0, 3, 5)
  result <- tryCatch(fills(trial), error = function(e) {
    stop(needs, "\nThe error was: ", conditionMessage(e), call. = FALSE)
  })
  valid <- is.character(result) && length(result) == length(trial) &&
    !inherits(try(grDevices::col2rgb(result), silent = TRUE), "try-error")
  if (!valid) stop(needs, call. = FALSE)
  fills
}

# A palette for a continuous scale whose rescaler leaves the residuals as they
# are, so a color belongs to a residual, whatever the range of the data
residual_shading_palette <- function(shade) {
  force(shade)
  function(x) {
    fill <- rep(NA_character_, length(x))
    ok <- !is.na(x)
    if (any(ok)) fill[ok] <- shade(x[ok])
    fill
  }
}

# The opacity with which the residual-shaded tiles are drawn, so the legend can
# show the colors that are seen: 1 if it varies, or if something else (the
# points of `jitter = TRUE`) shows the fill at full strength
residual_tile_alpha <- function(layers, data) {
  alpha <- vapply(seq_along(layers), function(index) {
    layer <- layers[[index]]
    if (!inherits(layer$geom, "GeomMosaic") || "fill" %in% names(layer$aes_params)) {
      return(NA_real_)
    }
    points <- unlist(layer$geom_params[c("jitter_colour", "jitter_fill")])
    if (isTRUE(layer$geom_params$jitter) && "fill" %in% points) return(1)
    value <- layer$aes_params$alpha
    if (is.null(value)) {
      value <- if ("alpha" %in% names(data[[index]])) 1 else mosaic_tile_alpha()
    }
    if (is.numeric(value) && length(value) == 1 && !is.na(value)) value else 1
  }, numeric(1))
  if (all(is.na(alpha))) 1 else max(alpha, na.rm = TRUE)
}
