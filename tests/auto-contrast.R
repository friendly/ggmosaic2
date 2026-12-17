library(ggmosaic2)

# geom_mosaic_text(auto_contrast = TRUE) draws labels that have no colour set
# or mapped in black or white, whichever contrasts more with the fill.

contrast <- ggmosaic2:::contrast_text_colour

stopifnot(
  identical(contrast(c("darkblue", "white", "yellow", NA, "darkred")),
            c("white", "black", "black", "black", "white")),
  # a fully transparent dark fill shows the white background, so black
  identical(contrast(c("darkblue", "darkblue"), alpha = c(1, 0)),
            c("white", "black")),
  identical(contrast(character()), character())
)

ac_data <- as.data.frame(HairEyeColor)
ac_base <- ggplot(ac_data, aes(x = product(Eye, Hair), weight = Freq)) +
  mosaic_settings(expected = "independence") +
  geom_mosaic() +
  scale_fill_residual(limits = c(-4, 4))

# Colours of the text actually drawn in the first panel (repelled text keeps
# its colours in the grob's data until drawing time)
drawn_text_colours <- function(plot) {
  gt <- ggplotGrob(plot)
  out <- character()
  walk <- function(x) {
    if (inherits(x, "text") && !is.null(x$gp$col)) {
      out <<- c(out, x$gp$col)
    }
    if (inherits(x, c("textrepeltree", "labelrepeltree"))) {
      out <<- c(out, x$data$colour)
    }
    for (child in c(x$children, x$grobs)) walk(child)
  }
  walk(gt$grobs[[grep("panel", gt$layout$name)[1]]])
  toupper(grDevices::rgb(t(grDevices::col2rgb(out)), maxColorValue = 255))
}

white <- "#FFFFFF"
black <- "#000000"

default_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(display_values = "observed")
)
off_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(display_values = "observed", auto_contrast = FALSE)
)
black_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(display_values = "observed", colour = "black")
)
red_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(display_values = "observed", color = "red")
)
mapped_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(aes(colour = after_stat(.residual > 0)),
                             display_values = "observed")
)
repel_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(display_values = "observed", repel = TRUE)
)
label_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(display_values = "observed", as.label = TRUE)
)
plain_cols <- drawn_text_colours(
  ggplot(ac_data, aes(x = product(Eye, Hair), weight = Freq)) +
    geom_mosaic() +
    geom_mosaic_text()
)

stopifnot(
  length(default_cols) == 16,
  any(default_cols == white),                 # darkest cells get white
  any(default_cols == black),                 # light cells keep black
  all(default_cols %in% c(white, black)),
  all(off_cols == black),                     # auto_contrast = FALSE
  all(black_cols == black),                   # a set colour always wins
  all(red_cols == "#FF0000"),
  length(unique(mapped_cols)) == 2,           # mapped colours are kept
  !any(mapped_cols %in% c(white, black)),
  all(repel_cols == black),                   # repelled labels stay black
  any(label_cols == white),                   # label boxes get contrast too
  all(plain_cols == black)                    # light default fill: black
)

# The darkest tile (largest residual, squished to full darkblue) gets white
# text, and the lightest (residual nearest 0) gets black
ac_build <- ggplot_build(ac_base + geom_mosaic_text(display_values = "residual",
                                                    format_digits = 3))
ac_labels <- ac_build$data[[2]]
darkest <- format(round(ac_labels$.residual[which.max(abs(ac_labels$.residual))], 3), nsmall = 3)
lightest <- format(round(ac_labels$.residual[which.min(abs(ac_labels$.residual))], 3), nsmall = 3)

label_colour <- function(plot, value) {
  gt <- ggplotGrob(plot)
  found <- NULL
  walk <- function(x) {
    if (inherits(x, "text") && !is.null(x$label)) {
      hit <- which(trimws(as.character(x$label)) == trimws(value))
      if (length(hit)) found <<- rep_len(x$gp$col, length(x$label))[hit[1]]
    }
    for (child in c(x$children, x$grobs)) walk(child)
  }
  walk(gt$grobs[[grep("panel", gt$layout$name)[1]]])
  toupper(grDevices::rgb(t(grDevices::col2rgb(found)), maxColorValue = 255))
}

resid_plot <- ac_base + geom_mosaic_text(display_values = "residual", format_digits = 3)
stopifnot(
  label_colour(resid_plot, darkest) == white,
  label_colour(resid_plot, lightest) == black
)

# Every way of giving the text a colour takes priority over the default
fg_cols <- drawn_text_colours(ac_base + geom_mosaic_text(fg = "red"))
na_cols <- drawn_text_colours(ac_base + geom_mosaic_text(colour = NA))
scale_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(aes(colour = after_scale("red")))
)
stat_route_red <- drawn_text_colours(
  ac_base + stat_mosaic(geom = GeomMosaicText, as.label = FALSE, repel = FALSE,
                        colour = "red")
)
stat_route_default <- drawn_text_colours(
  ac_base + stat_mosaic(geom = GeomMosaicText, as.label = FALSE, repel = FALSE)
)
update_geom_defaults(GeomMosaicText, aes(colour = "red"))
updated_cols <- drawn_text_colours(ac_base + geom_mosaic_text())
ggplot2::reset_geom_defaults()

stopifnot(
  all(fg_cols == "#FF0000"),                  # fg is an alias for colour
  !all(na_cols %in% c(white, black)),         # colour = NA: text in fill colour
  all(scale_cols == "#FF0000"),               # after_scale() mapping
  all(stat_route_red == "#FF0000"),           # layer built without the constructor
  any(stat_route_default == white),           # ...still gets contrast by default
  all(updated_cols == "#FF0000")              # update_geom_defaults() colour
)

# Label boxes are drawn opaque, so a layer alpha doesn't stop white text on
# dark boxes
label_alpha_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(as.label = TRUE, alpha = 0.3)
)
stopifnot(any(label_alpha_cols == white))

# Every facet panel gets contrast, not just the first. The residuals
# within a panel are smaller, so use a scale with dark tiles in both.
facet_base <- ac_base
facet_base$scales <- facet_base$scales$clone()
facet_base <- suppressMessages(
  facet_base + scale_fill_residual(shading = "gradient", limits = c(-4, 4))
)
facet_build <- ggplotGrob(facet_base + geom_mosaic_text() +
                            facet_mosaic_grid(cols = vars(Sex)))
facet_cols <- character()
facet_walk <- function(x) {
  if (inherits(x, "text") && !is.null(x$gp$col)) facet_cols <<- c(facet_cols, x$gp$col)
  for (child in c(x$children, x$grobs)) facet_walk(child)
}
for (i in grep("panel", facet_build$layout$name)) facet_walk(facet_build$grobs[[i]])
facet_cols <- toupper(grDevices::rgb(t(grDevices::col2rgb(facet_cols)), maxColorValue = 255))
stopifnot(length(facet_cols) == 32)
for (i in grep("panel", facet_build$layout$name)) {
  facet_cols <- character()
  facet_walk(facet_build$grobs[[i]])
  if (length(facet_cols)) {
    panel_cols <- toupper(grDevices::rgb(t(grDevices::col2rgb(facet_cols)), maxColorValue = 255))
    stopifnot(any(panel_cols == white), any(panel_cols == black))
  }
}

# A fixed fill on a label layer is the box colour, so contrast is judged
# against it (not the cell)
box_white <- drawn_text_colours(
  ac_base + geom_mosaic_text(as.label = TRUE, fill = "white")
)
box_black <- drawn_text_colours(
  ac_base + geom_mosaic_text(as.label = TRUE, fill = "black")
)
stopifnot(all(box_white == black), all(box_black == white))

# A staged colour with no after_scale value leaves no colour: plain black,
# not the fill colour
staged_cols <- drawn_text_colours(
  ac_base + geom_mosaic_text(aes(colour = stage(Hair)))
)
stopifnot(all(staged_cols == black))

# An expression left by update_geom_defaults() for the tile alpha doesn't
# break the text layer
update_geom_defaults("mosaic", aes(alpha = I(0.3)))
expr_alpha_cols <- drawn_text_colours(ac_base + geom_mosaic_text())
ggplot2::reset_geom_defaults()
stopifnot(length(expr_alpha_cols) == 16)

# The helper copes with out-of-range alpha and non-colour fills
stopifnot(
  identical(contrast("darkblue", alpha = 2), "white"),
  identical(contrast(c(-1.5, 2.3)), c("black", "black"))
)

# Invalid values are rejected
stopifnot(inherits(try(geom_mosaic_text(auto_contrast = "yes"), silent = TRUE),
                   "try-error"))
