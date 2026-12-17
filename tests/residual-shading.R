# Shading schemes of scale_fill_residual()
library(ggmosaic2)

graded <- ggmosaic2:::shade_graded
friendly <- ggmosaic2:::shade_friendly
err <- function(expr) tryCatch({expr; ""}, error = conditionMessage)
trained <- function(..., range = c(-3, 12)) {
  scale <- scale_fill_residual(...)
  scale$train(range)
  scale
}

# --- graded, the default: a color belongs to a residual, whatever the data ----
shades <- ggmosaic2:::residual_shades
stopifnot(
  identical(graded(c(-8, -4, -2, -1)), unname(rev(shades$negative))),
  identical(graded(c(1, 2, 4, 8)), unname(shades$positive)),
  identical(graded(0), "#FFFFFF"),
  identical(graded(c(-20, 20)), graded(c(-8, 8)))
)
r <- c(-3, -1, 0, 2, 4, 12)
stopifnot(
  identical(trained()$map(r), graded(r)),
  identical(trained(range = c(-50, 50))$map(r), graded(r)),
  identical(trained(shading = "graded")$map(r), graded(r)),
  identical(trained()$map(c(1, NA)), c(graded(1), "grey50")),
  identical(trained(na.value = "red")$map(NA_real_), "red")
)
# limits stop the darkening
stopifnot(
  identical(trained(limits = c(-4, 4))$map(c(-12, 3, 12)), graded(c(-4, 3, 4)))
)

# --- friendly: flat colors, cuts at 2 and 4 -----------------------------------
fills <- friendly(c(-9, -4, -3.9, -2, -1.9, 0, 1.9, 2, 3.9, 4, 9))
stopifnot(
  identical(fills, unname(c(
    shades$negative[c("4", "4", "2", "2")], rep("#FFFFFF", 3),
    shades$positive[c("2", "2", "4", "4")]
  ))),
  identical(trained(shading = "friendly")$map(r), friendly(r))
)

# --- gradient: as before, and chosen by low, mid, high or midpoint -----------
old <- scale_fill_gradient2(low = "darkred", mid = "white", high = "darkblue",
                            limits = c(-4, 4))
gradient <- scale_fill_residual(shading = "gradient", limits = c(-4, 4))
x <- seq(-4, 4, by = 0.5)
stopifnot(
  identical(gradient$map(x), old$map(x)),
  identical(trained(high = "blue", range = c(-5, 5))$map(5), "#0000FF"),
  identical(ggmosaic2:::residual_legend_breaks(trained(shading = "gradient")),
            c(-4, -3, 0, 4, 12)),
  grepl('only with `shading = "gradient"`',
        err(scale_fill_residual(shading = "graded", low = "red")), fixed = TRUE),
  identical(err(scale_fill_residual(shading = "gradient", low = "red")), "")
)

# --- a function ---------------------------------------------------------------
sign_only <- function(r) ifelse(r < 0, "red", "blue")
stopifnot(
  identical(trained(shading = sign_only)$map(c(-1, 2, NA)), c("red", "blue", "grey50")),
  grepl("must be one of", err(scale_fill_residual(shading = "nothing"))),
  grepl("must be one of", err(scale_fill_residual(shading = NULL))),
  grepl("one color for each", err(scale_fill_residual(shading = function(r) "red"))),
  grepl("one color for each", err(scale_fill_residual(shading = function(r) r))),
  grepl("The error was: oops", err(scale_fill_residual(shading = function(r) stop("oops"))))
)
if (requireNamespace("vcd", quietly = TRUE)) {
  stopifnot(
    identical(trained(shading = vcd::shading_Friendly, range = c(-5, 5))$map(c(-5, 0, 5)),
              c("#FF0000", "#FFFFFF", "#0000FF")),
    identical(trained(shading = vcd::shading_Friendly(), range = c(-5, 5))$map(5), "#0000FF"),
    grepl("nothing but the residuals", err(scale_fill_residual(shading = vcd::shading_hcl))),
    grepl("nothing but the residuals", err(scale_fill_residual(shading = vcd::shading_max)))
  )
}

# --- the option, also for the scale added automatically -------------------------
HEC <- as.data.frame(HairEyeColor)
p <- ggplot(HEC, aes(product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence")
d <- layer_data(p)
stopifnot(identical(d$fill, graded(d$.residual)))

op <- options(ggmosaic2.shading = "friendly")
d <- layer_data(p)
stopifnot(
  identical(d$fill, friendly(d$.residual)),
  # arguments come first
  identical(trained(shading = "graded")$map(3), graded(3)),
  identical(trained(high = "blue")$map(12), "#0000FF")
)
options(ggmosaic2.shading = "nothing")
stopifnot(grepl("The option `ggmosaic2.shading` must be one of", err(scale_fill_residual())))
options(op)

# --- legend -----------------------------------------------------------------
breaks_of <- function(...) ggmosaic2:::residual_legend_breaks(trained(...))
stopifnot(
  # it does not reach 8 without residuals beyond 8
  identical(breaks_of(range = c(-3, 5)), c(-4, -3, -2, 0, 2, 4, 5)),
  identical(breaks_of(range = c(-3, 12)), c(-4, -3, -2, 0, 2, 4, 8, 12)),
  # nor label 8 where limits stop the colors before it
  identical(breaks_of(range = c(-3, 12), limits = c(-4, 4)), c(-4, -3, -2, 0, 2, 4, 12))
)

# Optional labels give way to others, and more of them in a horizontal legend
key_of <- function(range) {
  b <- breaks_of(range = range)
  data.frame(.value = scales::rescale(b), .residual = b, .optional = abs(b) %in% c(2, 8))
}
kept <- function(range, direction) {
  ggmosaic2:::drop_crowded_breaks(key_of(range), direction)$.residual
}
stopifnot(
  identical(kept(c(-1, 1), "vertical"), c(-4, -2, -1, 0, 1, 2, 4)),
  identical(kept(c(-1, 1), "horizontal"), c(-4, -1, 0, 1, 4)),
  identical(kept(c(-4, 8.4), "vertical"), c(-4, -2, 0, 2, 4, 8.4)),
  identical(kept(c(-4, 30), "vertical"), c(-4, 0, 4, 8, 30))
)

# The legend shows the colors that are seen in the tiles
decor_of <- function(plot) {
  guides <- ggplot_build(plot)$plot$guides
  guides$get_params("fill")$decor
}
seen <- function(fill, alpha) ggmosaic2:::mosaic_tile_seen(fill, alpha, NA)
check_decor <- function(plot, alpha) {
  decor <- decor_of(plot)
  all(substr(decor$colour, 1, 7) == seen(graded(decor$value), alpha))
}
base <- ggplot(HEC, aes(product(Hair, Eye), weight = Freq))
stopifnot(
  check_decor(p, 0.8),
  check_decor(base + geom_mosaic(expected = "independence", alpha = 1), 1),
  check_decor(base + geom_mosaic(expected = "independence", alpha = 0.3), 0.3),
  # labels and boxes do not count; points in the fill color do
  check_decor(p + geom_mosaic_text(expected = "independence", alpha = 1), 0.8),
  check_decor(base + geom_mosaic(expected = "independence", alpha = 0.3,
                                 jitter = TRUE, jitter_color = "fill"), 1)
)
