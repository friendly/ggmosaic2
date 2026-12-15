library(ggmosaic2)

# A mapped colour reaches the tiles (either spelling, in the layer or in
# ggplot()), and replaces the residual outline colours
hec <- as.data.frame(HairEyeColor)
base <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq))
mapped <- layer_data(base + geom_mosaic(aes(color = Hair)))
stopifnot(
  nrow(mapped) == 16,
  length(unique(mapped$colour)) == nlevels(hec$Hair),
  !anyNA(mapped$colour),
  identical(mapped$colour, layer_data(base + geom_mosaic(aes(colour = Hair)))$colour),
  identical(mapped$colour, layer_data(
    ggplot(hec, aes(x = product(Hair, Eye), weight = Freq, colour = Hair)) +
      geom_mosaic())$colour),
  identical(mapped$colour, layer_data(base + stat_mosaic(aes(color = Hair)))$colour)
)
mapped_resid <- layer_data(base + geom_mosaic(aes(color = Hair), expected = "independence"))
stopifnot(
  identical(sort(unique(mapped_resid$colour)), sort(unique(mapped$colour))),
  setequal(unique(mapped_resid$linetype), c("solid", "dashed"))
)

outline_data <- as.data.frame(HairEyeColor)

default_plot <- ggplot(outline_data) +
  geom_mosaic(
    aes(weight = Freq, x = product(Hair, Eye, Sex)),
    expected = "independence"
  )
default_data <- ggplot_build(default_plot)$data[[1]]

positive <- default_data$.residual > 0
negative <- default_data$.residual < 0

stopifnot(
  any(positive),
  any(negative),
  all(default_data$colour[positive] == "darkblue"),
  all(default_data$linetype[positive] == "solid"),
  all(default_data$colour[negative] == "darkred"),
  all(default_data$linetype[negative] == "dashed"),
  all(default_data$linewidth == 0.4)
)

outline_tolerance <- sqrt(.Machine$double.eps)
sign_check <- ggmosaic2:::residual_outline_aesthetics(c(
  -2 * outline_tolerance,
  -outline_tolerance,
  -1e-12,
  0,
  1e-12,
  outline_tolerance,
  2 * outline_tolerance,
  NA_real_
))

stopifnot(
  identical(
    sign_check$colour,
    c("darkred", "black", "black", "black", "black", "black", "darkblue", "black")
  ),
  identical(
    sign_check$linetype,
    c("dashed", "solid", "solid", "solid", "solid", "solid", "solid", "solid")
  )
)

# Saturated models can leave residuals a few orders of magnitude above machine
# epsilon. These are computational noise and should receive neutral outlines,
# including when a later plot-level setting replaces an earlier model.
saturated_plot <- ggplot(outline_data) +
  aes(weight = Freq, x = product(Hair, Eye, Sex)) +
  mosaic_settings(expected = "independence") +
  geom_mosaic() +
  geom_mosaic_text(colour = "black", display_values = "residual") +
  scale_fill_residual(limits = c(-4, 4)) +
  mosaic_settings(expected = "saturated")
saturated_data <- ggplot_build(saturated_plot)$data[[1]]

stopifnot(
  all(abs(saturated_data$.residual) <= outline_tolerance),
  all(saturated_data$colour == "black"),
  all(saturated_data$linetype == "solid")
)

override_plot <- ggplot(outline_data) +
  geom_mosaic(
    aes(weight = Freq, x = product(Hair, Eye, Sex)),
    expected = "independence",
    colour = "purple",
    linetype = "dotdash",
    linewidth = 0.8
  )
override_data <- ggplot_build(override_plot)$data[[1]]

stopifnot(
  all(override_data$colour == "purple"),
  all(override_data$linetype == "dotdash"),
  all(override_data$linewidth == 0.8)
)

disabled_plot <- ggplot(outline_data) +
  geom_mosaic(
    aes(weight = Freq, x = product(Hair, Eye, Sex)),
    expected = "independence",
    color = NA
  ) +
  scale_fill_residual()
disabled_data <- ggplot_build(disabled_plot)$data[[1]]

collect_outline_grobs <- function(grob) {
  result <- list(grob)
  if (!is.null(grob$grobs)) {
    result <- c(
      result,
      unlist(lapply(grob$grobs, collect_outline_grobs), recursive = FALSE)
    )
  }
  if (!is.null(grob$children)) {
    result <- c(
      result,
      unlist(lapply(grob$children, collect_outline_grobs), recursive = FALSE)
    )
  }
  result
}

disabled_rects <- Filter(
  function(grob) inherits(grob, "rect"),
  collect_outline_grobs(ggplotGrob(disabled_plot))
)
disabled_cells <- disabled_rects[vapply(
  disabled_rects,
  function(grob) length(grob$gp$fill) == nrow(disabled_data),
  logical(1)
)]

stopifnot(
  all(is.na(disabled_data$colour)),
  length(disabled_cells) == 1,
  all(is.na(disabled_cells[[1]]$gp$col))
)

# Residual outline colours are for the cells only: text labels on a residual
# mosaic never take them, but get their default (auto-contrast) colour, black
# or white against the residual shading; a colour set on the text layer still
# wins and the cell outlines keep their residual colours.
text_base <- ggplot(outline_data, aes(weight = Freq, x = product(Eye, Hair))) +
  mosaic_settings(expected = "independence") +
  geom_mosaic()

text_default_build <- ggplot_build(
  text_base + geom_mosaic_text(display_values = "observed")
)
text_default_cells <- text_default_build$data[[1]]
text_default_labels <- text_default_build$data[[2]]

text_white_labels <- ggplot_build(
  text_base + geom_mosaic_text(display_values = "observed", colour = "white")
)$data[[2]]

text_layer_expected_labels <- ggplot_build(
  ggplot(outline_data, aes(weight = Freq, x = product(Eye, Hair))) +
    geom_mosaic(expected = "independence") +
    geom_mosaic_text(display_values = "residual", expected = "independence")
)$data[[2]]

# An after_stat() colour mapping on the text layer is kept (it is applied
# before setup_data(), so only the stat's outline colours may be dropped)
text_mapped_labels <- ggplot_build(
  text_base +
    geom_mosaic_text(aes(colour = after_stat(.residual > 0)),
                     display_values = "observed")
)$data[[2]]

stopifnot(
  length(unique(text_mapped_labels$colour)) == 2,
  !any(text_mapped_labels$colour %in% c("black", "darkblue", "darkred"))
)

stopifnot(
  ".residual" %in% names(text_default_labels),
  any(text_default_labels$.residual > 0),
  any(text_default_labels$.residual < 0),
  all(text_default_labels$colour %in% c("black", "white")),
  all(text_white_labels$colour == "white"),
  all(text_layer_expected_labels$colour %in% c("black", "white")),
  all(text_default_cells$colour[text_default_cells$.residual > 0] == "darkblue"),
  all(text_default_cells$colour[text_default_cells$.residual < 0] == "darkred")
)
