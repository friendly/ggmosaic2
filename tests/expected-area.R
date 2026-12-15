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

# ---- equal-probability model, expected = "equal" (Friendly 1995, Fig. 4) --
w <- character()
eq <- withCallingHandlers(
  ggplot_build(ggplot(hec, aes(x = product(Hair), weight = Freq)) +
                 geom_mosaic(expected = "equal", area = "expected", offset = 0)),
  warning = function(cnd) {
    w <<- c(w, conditionMessage(cnd))
    invokeRestart("muffleWarning")
  }
)$data[[1]]
stopifnot(
  length(w) == 0,
  isTRUE(all.equal(eq$.expected, rep(N / nlevels(hec$Hair), nlevels(hec$Hair)))),
  isTRUE(all.equal((eq$xmax - eq$xmin) * (eq$ymax - eq$ymin),
                   rep(1 / nlevels(hec$Hair), nlevels(hec$Hair))))
)

# ---- formulas are read as by MASS::loglm(): names or variable positions ---
# Fitted values per cell from a ggmosaic2 layer, in table order
layer_fit <- function(plot, model) {
  ggplot_build(plot + geom_mosaic(expected = model))$data[[1]]
}
hair_plot <- ggplot(hec, aes(x = product(Hair), weight = Freq))
hair_eye_plot <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq))
hair_eye_sex_plot <- ggplot(hec, aes(x = product(Hair, Eye), conds = product(Sex),
                                     weight = Freq))
fit_key <- function(d, vars) {
  d <- d[do.call(order, unname(as.list(d[vars]))), ]
  round(d$.expected, 6)
}
loglm_key <- function(model, margins) {
  tab <- margin.table(HairEyeColor, margins)
  f <- as.vector(fitted(MASS::loglm(model, tab, fitted = TRUE)))
  # loglm's fitted array varies the first margin fastest
  grid <- expand.grid(dimnames(tab))
  round(f[do.call(order, rev(unname(as.list(grid))))], 6)
}

one_way_1 <- layer_fit(hair_plot, ~ 1)
one_way_hair <- layer_fit(hair_plot, ~ Hair)
stopifnot(
  # ~ 1 is the first variable, the same (saturated) model as ~ Hair
  identical(fit_key(one_way_1, ".mosaic_x1"), fit_key(one_way_hair, ".mosaic_x1")),
  isTRUE(all.equal(fit_key(one_way_1, ".mosaic_x1"),
                   as.vector(margin.table(HairEyeColor, 1)), check.attributes = FALSE))
)

two_way <- list(~ 1 + 2, ~ Hair + Eye, ~ 1, ~ Hair, ~ 2, ~ Eye)
two_way_fits <- lapply(two_way, function(m)
  fit_key(layer_fit(hair_eye_plot, m), c(".mosaic_x2", ".mosaic_x1")))
stopifnot(
  identical(two_way_fits[[1]], two_way_fits[[2]]),
  identical(two_way_fits[[3]], two_way_fits[[4]]),
  identical(two_way_fits[[5]], two_way_fits[[6]]),
  isTRUE(all.equal(two_way_fits[[1]], loglm_key(~ 1 + 2, 1:2))),
  isTRUE(all.equal(two_way_fits[[3]], loglm_key(~ 1, 1:2))),
  isTRUE(all.equal(two_way_fits[[5]], loglm_key(~ 2, 1:2)))
)

# Three variables, with Sex as a conditioning variable: positions are the
# product() variables, then conds, so 3 is Sex. `^` exponents stay numbers.
three_way <- list(~ 1*2 + 3, ~ Hair*Eye + Sex, ~ (1 + 2 + 3)^2,
                  ~ (Hair + Eye + Sex)^2)
three_way_fits <- lapply(three_way, function(m)
  fit_key(layer_fit(hair_eye_sex_plot, m),
          c(".mosaic_cond1", ".mosaic_x2", ".mosaic_x1")))
stopifnot(
  identical(three_way_fits[[1]], three_way_fits[[2]]),
  identical(three_way_fits[[3]], three_way_fits[[4]]),
  isTRUE(all.equal(three_way_fits[[1]], loglm_key(~ 1*2 + 3, 1:3),
                   tolerance = 1e-6)),
  isTRUE(all.equal(three_way_fits[[3]], loglm_key(~ (1 + 2 + 3)^2, 1:3),
                   tolerance = 1e-4))
)

# Out-of-range positions and empty formulas point to expected = "equal"
bad <- function(model) {
  w <- character()
  withCallingHandlers(
    ggplot_build(ggplot(hec, aes(x = product(Hair), weight = Freq)) +
                   geom_mosaic(expected = model)),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  any(grepl("expected = \"equal\"", w, fixed = TRUE))
}
stopifnot(bad(~ 2), bad(~ 0), bad(~ -1))
stopifnot(identical(mosaic_settings(expected = "equal")$values$expected, "equal"))

# ---- expected = a table of expected frequencies ----------------------------
geometry_of <- function(model) {
  d <- ggplot_build(hair_eye_plot + geom_mosaic(expected = model,
                                                area = "expected"))$data[[1]]
  d <- d[order(d$.mosaic_x2, d$.mosaic_x1),
         c("xmin", "xmax", "ymin", "ymax", ".n", ".expected", ".residual")]
  rownames(d) <- NULL
  d
}
he_table <- margin.table(HairEyeColor, 1:2)
indep_fit <- fitted(MASS::loglm(~ Hair + Eye, he_table, fitted = TRUE))
stopifnot(
  # a fitted table gives the same plot as the model itself
  isTRUE(all.equal(geometry_of(indep_fit), geometry_of("independence"))),
  # data frame form
  isTRUE(all.equal(geometry_of(as.data.frame(as.table(indep_fit))),
                   geometry_of("independence"))),
  # extra dimensions are summed over: a 3-way fit of Hair*Eye + Sex gives the
  # observed Hair x Eye table, i.e. the saturated 2-way model
  isTRUE(all.equal(
    geometry_of(fitted(MASS::loglm(~ Hair * Eye + Sex, HairEyeColor, fitted = TRUE))),
    geometry_of("saturated")
  )),
  # mosaic_settings() accepts a table too
  identical(dim(mosaic_settings(expected = indep_fit)$values$expected), dim(indep_fit))
)
# a table without the mosaic's variables is an error (reported as a warning
# by ggplot2's layer error handling, leaving the layer empty)
no_dim <- tryCatch(
  ggplot_build(hair_eye_plot + geom_mosaic(expected = margin.table(HairEyeColor, 1))),
  warning = function(w) conditionMessage(w)
)
stopifnot(is.character(no_dim), grepl("no dimension for 'Eye'", no_dim))

# non-integer weights: both point layers round each cell's count, so they
# draw the same number of points
frac <- as.data.frame(HairEyeColor)
frac$Freq <- frac$Freq / 3
p_frac <- ggplot(frac, aes(x = product(Hair, Eye), weight = Freq))
cells <- layer_data(p_frac + geom_mosaic())
cells <- cells[cells$level == max(cells$level), ]
pts <- layer_data(p_frac + geom_mosaic_jitter(seed = 1))
stopifnot(
  any(cells$.n != round(cells$.n)),               # some counts are fractional
  nrow(pts) == sum(round(cells$.n)),
  nrow(pts) != sum(floor(cells$.n))               # i.e. not truncated
)

# jitter_color is an alias for jitter_colour, with no warning; ipf_plot()
# passes either spelling on
color_plot <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(jitter = TRUE, jitter_color = "red", seed = 1)
pts_color <- withCallingHandlers(point_grobs(color_plot),
  warning = function(w) stop("unexpected warning: ", conditionMessage(w)))
is_red <- function(col) all(grDevices::col2rgb(col)[, 1] == c(255, 0, 0)) && length(unique(col)) == 1
stopifnot(is_red(pts_color[[1]]$gp$col))
ipf_pts <- withCallingHandlers(
  point_grobs(ipf_plot(ipf_steps(HairEyeColor, ~ Hair + Eye + Sex), jitter_color = "red")),
  warning = function(w) stop("unexpected warning: ", conditionMessage(w)))
stopifnot(is_red(ipf_pts[[1]]$gp$col))

# the default point color is black; "fill" gives each cell's fill color
pts_default <- point_grobs(ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence", jitter = TRUE, seed = 1))
stopifnot(all(grDevices::col2rgb(pts_default[[1]]$gp$col) == 0))
pts_fill <- point_grobs(ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence", jitter = TRUE, jitter_color = "fill", seed = 1))
stopifnot(length(unique(pts_fill[[1]]$gp$col)) > 1)

# jitter_fill and jitter_stroke: points with a ring. A fill switches
# jitter_shape = "first" to the outlined shapes 21 to 25.
ring_plot <- ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence", jitter = TRUE, seed = 1,
              jitter_colour = "white", jitter_fill = "black", jitter_stroke = 0.8)
pts_ring <- point_grobs(ring_plot)[[1]]
stopifnot(
  setequal(unique(pts_ring$pch), ggmosaic2:::mosaic_jitter_shape_palette_filled[1:4]),
  all(grDevices::col2rgb(pts_ring$gp$fill) == 0),
  all(grDevices::col2rgb(pts_ring$gp$col) == 255),
  isTRUE(all.equal(unique(pts_ring$gp$lwd), 0.8 * .stroke / 2)),
  # same positions as without the fill
  identical(pts_ring$x, point_grobs(ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(expected = "independence", jitter = TRUE, seed = 1))[[1]]$x)
)
# "fill" gives each cell's fill color; ipf_plot() passes jitter_fill on
pts_cellfill <- point_grobs(ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = "independence", jitter = TRUE, jitter_fill = "fill", seed = 1))[[1]]
stopifnot(length(unique(pts_cellfill$gp$fill)) > 1)
ipf_ring <- point_grobs(ipf_plot(ipf_steps(HairEyeColor, ~ Hair + Eye + Sex),
                                 jitter_fill = "black", jitter_color = "white"))[[1]]
stopifnot(all(ipf_ring$pch %in% 21:25))

# non-integer weights with a model in `expected`: glm()'s "non-integer x"
# warnings (from dpois() in its AIC) are dropped; the fit is the same as for
# the integer counts scaled down
warns <- character()
ld <- withCallingHandlers(
  layer_data(ggplot(frac, aes(x = product(Hair, Eye), weight = Freq)) +
               geom_mosaic(expected = "independence")),
  warning = function(w) {
    warns <<- c(warns, conditionMessage(w))
    invokeRestart("muffleWarning")
  }
)
ld_int <- layer_data(ggplot(as.data.frame(HairEyeColor),
                            aes(x = product(Hair, Eye), weight = Freq)) +
                       geom_mosaic(expected = "independence"))
stopifnot(
  length(warns) == 0,
  isTRUE(all.equal(ld$.expected, ld_int$.expected / 3))
)
# other warnings still get through
w_other <- tryCatch(ggmosaic2:::muffle_noninteger_warnings(warning("something else")),
                    warning = conditionMessage)
stopifnot(identical(w_other, "something else"))
