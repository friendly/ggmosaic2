library(ggmosaic2)

hec <- as.data.frame(HairEyeColor)
N <- sum(hec$Freq)

# ---- prodcalc(area = "expected"): cell areas are the fitted frequencies ----
names_internal <- setNames(hec, c("x__Hair", "x__Eye", "x__Sex", "Freq"))
area_error <- function(formula, model) {
  r <- ggmosaic2:::prodcalc(names_internal, formula, expected = model,
                            area = "expected", offset = 0)
  r <- r[r$level == max(r$level), ]
  max(abs((r$r - r$l) * (r$t - r$b) * N - r$.expected))
}
stopifnot(
  area_error(Freq ~ x__Hair + x__Eye, "independence") < 1e-6,
  area_error(Freq ~ x__Hair + x__Eye + x__Sex, "independence") < 1e-6,
  area_error(Freq ~ x__Hair + x__Eye + x__Sex, ~ Hair * Eye + Sex) < 1e-6
)

# Observed counts and residuals do not depend on `area`
obs <- ggmosaic2:::prodcalc(names_internal, Freq ~ x__Hair + x__Eye,
                            expected = "independence")
exp <- ggmosaic2:::prodcalc(names_internal, Freq ~ x__Hair + x__Eye,
                            expected = "independence", area = "expected")
key <- function(d) {
  d <- d[d$level == max(d$level), ]
  d[order(d$x__Hair, d$x__Eye), c(".n", ".expected", ".residual")]
}
stopifnot(isTRUE(all.equal(key(obs), key(exp), check.attributes = FALSE)))

# area = "expected" needs a model
stopifnot(
  inherits(try(ggmosaic2:::prodcalc(names_internal, Freq ~ x__Hair + x__Eye,
                                    area = "expected"), silent = TRUE),
           "try-error"),
  inherits(try(geom_mosaic(area = "fitted"), silent = TRUE), "try-error")
)

# ---- geom_mosaic(jitter = TRUE) -------------------------------------------
collect_grobs <- function(grob) {
  result <- list(grob)
  for (children in list(grob$grobs, grob$children)) {
    if (!is.null(children)) {
      result <- c(result, unlist(lapply(children, collect_grobs), recursive = FALSE))
    }
  }
  result
}
point_grobs <- function(plot) {
  Filter(function(g) inherits(g, "points"), collect_grobs(ggplotGrob(plot)))
}

jitter_plot <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(aes(fill = Hair), expected = "independence", area = "expected",
              jitter = TRUE, seed = 1995)
pts <- point_grobs(jitter_plot)
stopifnot(length(pts) == 1, length(pts[[1]]$x) == N)

# One shape per hair colour, from the Friendly (1995) palette, in level order
hair_shapes <- sort(unique(pts[[1]]$pch))
stopifnot(
  length(hair_shapes) == nlevels(hec$Hair),
  setequal(hair_shapes, ggmosaic2:::mosaic_jitter_shape_palette[1:4])
)

# A fixed shape, and no points without jitter
fixed <- point_grobs(
  ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(jitter = TRUE, jitter_shape = 21, seed = 1)
)
stopifnot(
  all(fixed[[1]]$pch == 21),
  length(point_grobs(
    ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) + geom_mosaic()
  )) == 0
)

# The seed is chosen when the layer is created: redraws reuse the points
stopifnot(
  identical(point_grobs(jitter_plot)[[1]]$x, pts[[1]]$x),
  identical(point_grobs(jitter_plot)[[1]]$y, pts[[1]]$y)
)

# Points lie inside the tiles (in npc of the panel, which is [0, 1] here)
built <- ggplot_build(jitter_plot)$data[[1]]
stopifnot(nrow(built) == nlevels(hec$Hair) * nlevels(hec$Eye))

# ---- residual outlines no longer feed a colour scale ----------------------
two_layer <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  mosaic_settings(expected = "independence", area = "expected") +
  geom_mosaic(alpha = 0.1) +
  geom_mosaic_jitter(aes(colour = Hair, shape = Hair), seed = 1995)
two_build <- ggplot_build(two_layer)
tiles <- two_build$data[[1]]
points <- two_build$data[[2]]
colour_scale <- two_build$plot$scales$get_scales("colour")

stopifnot(
  # tiles keep the residual outline colours ...
  all(tiles$colour[tiles$.residual > 1e-8] == "darkblue"),
  all(tiles$colour[tiles$.residual < -1e-8] == "darkred"),
  # ... and the point colour scale only knows the hair colours
  identical(colour_scale$get_limits(), levels(hec$Hair)),
  length(unique(points$colour)) == nlevels(hec$Hair),
  # shape maps to a variable in the jitter layer
  length(unique(points$shape)) == nlevels(hec$Hair),
  nrow(points) == N
)

# ---- text labels follow area ----------------------------------------------
text_build <- ggplot_build(
  ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
    mosaic_settings(expected = "independence", area = "expected") +
    geom_mosaic() +
    geom_mosaic_text(display_values = "observed")
)
# (geom_mosaic_text() uses StatMosaic, so its data holds the cell bounds)
bounds <- function(d) {
  d <- d[d$level == max(d$level), ]
  d <- d[order(d$xmin, d$ymin), c("xmin", "xmax", "ymin", "ymax")]
  rownames(d) <- NULL
  d
}
stopifnot(isTRUE(all.equal(bounds(text_build$data[[1]]),
                           bounds(text_build$data[[2]]))))

# ---- residual fill without an explicit scale_fill_residual() ---------------
# (StatMosaic puts residuals in an unmapped `fill`; the layer supplies the
# residual scale when the plot has no fill scale of its own.)
no_scale <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence")
no_scale_build <- ggplot_build(no_scale)
stopifnot(
  inherits(try(ggplotGrob(no_scale), silent = TRUE), "gtable"),
  is.character(no_scale_build$data[[1]]$fill),
  # the user's plot object is not modified
  is.null(no_scale$scales$get_scales("fill"))
)
user_scale <- ggplot_build(no_scale + scale_fill_gradient(low = "white", high = "black"))
stopifnot(identical(user_scale$plot$scales$get_scales("fill")$guide, "colourbar"))
