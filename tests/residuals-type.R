library(ggmosaic2)
library(ggplot2)

hec <- as.data.frame(HairEyeColor)
tab2 <- margin.table(HairEyeColor, 1:2)
g <- glm(Freq ~ Hair + Eye, family = poisson, data = as.data.frame(tab2))

err <- function(expr, pattern) {
  msg <- tryCatch({ force(expr); "" }, error = function(e) conditionMessage(e))
  if (!grepl(pattern, msg, fixed = TRUE)) {
    stop("expected an error matching '", pattern, "', got: '", msg, "'")
  }
}

# Residuals of the finest cells of a mosaic layer, in the order of tab2's cells
cell_res <- function(p, layer = 1) {
  d <- layer_data(p, layer)
  d <- d[d$level == max(d$level), ]
  hair <- d$.mosaic_x2  # product(Eye, Hair)
  eye <- d$.mosaic_x1
  ref <- as.data.frame(tab2)
  d$.residual[match(paste(ref$Hair, ref$Eye), paste(hair, eye))]
}
base <- ggplot(hec, aes(x = product(Eye, Hair), weight = Freq))

# ---- each type matches glm() ----------------------------------------------
for (type in c("pearson", "deviance")) {
  p <- base + geom_mosaic(expected = ~ Hair + Eye, residuals_type = type)
  stopifnot(isTRUE(all.equal(cell_res(p), unname(residuals(g, type = type)))))
}
p <- base + geom_mosaic(expected = ~ Hair + Eye, residuals_type = "rstandard")
# standardized Pearson, whatever the default of rstandard() is in this R
stopifnot(isTRUE(all.equal(cell_res(p),
                           unname(residuals(g, type = "pearson") / sqrt(1 - hatvalues(g))))))
stopifnot(isTRUE(all.equal(cell_res(p), unname(rstandard(g, type = "pearson")))))

# default is Pearson; the type is not case sensitive
p <- base + geom_mosaic(expected = ~ Hair + Eye)
stopifnot(isTRUE(all.equal(cell_res(p), unname(residuals(g, type = "pearson")))))
p <- base + geom_mosaic(expected = ~ Hair + Eye, residuals_type = "Deviance")
stopifnot(isTRUE(all.equal(cell_res(p), unname(residuals(g, type = "deviance")))))

# squared deviance residuals sum to G^2
p <- base + geom_mosaic(expected = ~ Hair + Eye, residuals_type = "deviance")
stopifnot(isTRUE(all.equal(sum(cell_res(p)^2),
                           MASS::loglm(~ Hair + Eye, tab2)$lrt)))

# ---- tables of expected frequencies ---------------------------------------
fit <- fitted(MASS::loglm(~ Hair + Eye, tab2))
p <- base + geom_mosaic(expected = fit, residuals_type = "deviance")
stopifnot(isTRUE(all.equal(cell_res(p), unname(residuals(g, type = "deviance")),
                           tolerance = 1e-6)))
err(ggplot_build(base + geom_mosaic(expected = fit, residuals_type = "rstandard")),
    "cannot be used when `expected` is a table")

# ---- exact fits and zero cells --------------------------------------------
p <- base + geom_mosaic(expected = "saturated", residuals_type = "rstandard")
stopifnot(all(cell_res(p) == 0))
z <- hec
z$Freq[1:3] <- 0
d <- layer_data(ggplot(z, aes(x = product(Eye, Hair, Sex), weight = Freq)) +
                  geom_mosaic(expected = ~ (Hair + Eye + Sex)^2,
                              residuals_type = "deviance"))
stopifnot(all(is.finite(d$.residual[!is.na(d$.residual)])))

# ---- mosaic_settings() and text labels ------------------------------------
p <- base + mosaic_settings(expected = ~ Hair + Eye, residuals_type = "deviance") +
  geom_mosaic() + geom_mosaic_text(display_values = "residual", format_digits = 3)
stopifnot(isTRUE(all.equal(cell_res(p), unname(residuals(g, type = "deviance")))))
labels <- character()
walk <- function(x) {
  if (inherits(x, "text")) labels <<- c(labels, x$label)
  for (k in c(x$children, x$grobs)) walk(k)
}
gt <- ggplotGrob(p)
walk(gt$grobs[[which(gt$layout$name == "panel")]])
stopifnot(isTRUE(all.equal(sort(as.numeric(labels)),
                           sort(round(unname(residuals(g, type = "deviance")), 3)))))

# a layer argument overrides the setting
p <- base + mosaic_settings(expected = ~ Hair + Eye, residuals_type = "deviance") +
  geom_mosaic(residuals_type = "pearson")
stopifnot(isTRUE(all.equal(cell_res(p), unname(residuals(g, type = "pearson")))))

# ---- legend title follows the type ----------------------------------------
legend_title <- function(p) {
  gt <- ggplotGrob(p)
  labels <- character()
  walk <- function(x) {
    if (inherits(x, "text")) labels <<- c(labels, x$label)
    for (k in c(x$children, x$grobs)) walk(k)
  }
  for (i in grep("guide-box", gt$layout$name)) walk(gt$grobs[[i]])
  unique(labels[grepl("Resid", labels)])
}
stopifnot(
  identical(legend_title(base + geom_mosaic(expected = ~ Hair + Eye)),
            "Pearson\nResidual"),
  identical(legend_title(base + geom_mosaic(expected = ~ Hair + Eye,
                                            residuals_type = "deviance")),
            "Deviance\nResidual"),
  identical(legend_title(base + geom_mosaic(expected = ~ Hair + Eye,
                                            residuals_type = "rstandard") +
                           scale_fill_residual(limits = c(-4, 4))),
            "Standardized\nResidual"),
  identical(legend_title(base + geom_mosaic(expected = ~ Hair + Eye,
                                            residuals_type = "deviance") +
                           scale_fill_residual(name = "My Residual")),
            "My Residual"),
  # layers with different types
  identical(legend_title(base + geom_mosaic(expected = ~ Hair + Eye,
                                            residuals_type = "deviance") +
                           geom_mosaic_text(expected = ~ Hair + Eye,
                                            display_values = "residual")),
            "Residual")
)

# ---- invalid values -------------------------------------------------------
err(geom_mosaic(expected = ~ Hair, residuals_type = "anscombe"),
    "`residuals_type` must be one of")
err(mosaic_settings(residuals_type = c("pearson", "deviance")),
    "`residuals_type` must be one of")
