# Options for a diagram of the cycle Specify, Fit, Compare, Look, for
# vignettes/fitting-loglinear-models.Rmd. Only ggplot2 is needed.
# Run from the package root: writes option-*.png to dev/analysis-cycle/, and the one
# used in the vignette, option B, to vignettes/fig/analysis-cycle.png.
library(ggplot2)

# ---- shapes: outlines centered at (0, 0), w wide and h high -----------------
ellipse <- function(w, h, n = 120) {
  t <- seq(0, 2 * pi, length.out = n + 1)[-1]
  data.frame(x = w / 2 * cos(t), y = h / 2 * sin(t))
}
superellipse <- function(w, h, p = 5, n = 120) {  # a rounded rectangle
  t <- seq(0, 2 * pi, length.out = n + 1)[-1]
  data.frame(x = w / 2 * sign(cos(t)) * abs(cos(t))^(2 / p),
             y = h / 2 * sign(sin(t)) * abs(sin(t))^(2 / p))
}
diamond <- function(w, h) data.frame(x = c(w, 0, -w, 0) / 2, y = c(0, h, 0, -h) / 2)
hexagon <- function(w, h, cut = 0.22) {
  data.frame(x = w * c(0.5, 0.5 - cut, cut - 0.5, -0.5, cut - 0.5, 0.5 - cut),
             y = h / 2 * c(0, 1, 1, 0, -1, -1))
}
slanted <- function(w, h, s = 0.12) {
  data.frame(x = w * c(0.5, s - 0.5, -0.5, 0.5 - s), y = h / 2 * c(1, 1, -1, -1))
}
rectangle <- function(w, h) data.frame(x = w / 2 * c(1, -1, -1, 1), y = h / 2 * c(1, 1, -1, -1))
eye <- function(w, h, n = 60) {
  x <- seq(-1, 1, length.out = n)
  data.frame(x = w / 2 * c(x, rev(x)[-c(1, n)]),
             y = h / 2 * c(1 - x^2, -(1 - rev(x)^2)[-c(1, n)]))
}

# ---- geometry ---------------------------------------------------------------
inside <- function(px, py, poly) {
  n <- nrow(poly); j <- c(n, seq_len(n - 1)); res <- logical(length(px))
  for (i in seq_len(n)) {
    a <- poly[i, ]; b <- poly[j[i], ]
    hit <- ((a$y > py) != (b$y > py)) &
      (px < (b$x - a$x) * (py - a$y) / (b$y - a$y) + a$x)
    res <- xor(res, hit %in% TRUE)
  }
  res
}
place <- function(shape, x, y, grow = 0) {
  k <- 1 + grow / c(max(shape$x), max(shape$y))
  data.frame(x = x + shape$x * k[1], y = y + shape$y * k[2])
}
# An arrow between two nodes: a quadratic curve from center to center (shifted
# by `from_off`, `to_off`), cut where it leaves and enters the outlines. `bend`
# is to the left of the direction of travel.
edge_path <- function(nodes, from, to, bend = 0, gap = 0.1,
                      from_off = c(0, 0), to_off = c(0, 0)) {
  a <- nodes[[from]]; b <- nodes[[to]]
  p0 <- c(a$x, a$y) + from_off; p2 <- c(b$x, b$y) + to_off
  d <- p2 - p0
  p1 <- (p0 + p2) / 2 + 2 * bend * c(-d[2], d[1]) / sqrt(sum(d^2))
  t <- seq(0, 1, length.out = 800)
  x <- (1 - t)^2 * p0[1] + 2 * t * (1 - t) * p1[1] + t^2 * p2[1]
  y <- (1 - t)^2 * p0[2] + 2 * t * (1 - t) * p1[2] + t^2 * p2[2]
  out <- !inside(x, y, place(a$shape, a$x, a$y, gap)) &
    !inside(x, y, place(b$shape, b$x, b$y, gap))
  data.frame(x = x[out], y = y[out])
}
edge <- function(nodes, from, to, color = "grey30", linetype = 1, width = 0.9, ...) {
  path <- edge_path(nodes, from, to, ...)
  # the end is drawn by itself, so that the head of a dashed arrow is solid
  n <- nrow(path); end <- seq(n - 15, n)
  list(
    geom_path(data = path[seq_len(n - 15), ], aes(x, y), color = color,
              linewidth = width, linetype = linetype),
    geom_path(data = path[end, ], aes(x, y), color = color, linewidth = width,
              linejoin = "mitre",
              arrow = grid::arrow(length = grid::unit(3.2, "mm"), angle = 22,
                                  type = "closed"))
  )
}
node <- function(n, size = 5.4, sub_size = 3.5, drop = 0.4, up = 0.16) {
  list(
    geom_polygon(data = place(n$shape, n$x, n$y), aes(x, y), fill = n$fill,
                 color = n$line, linewidth = 1),
    if (!is.null(n$name)) annotate("text", n$x, n$y + (n$dy %||% up), label = n$name,
                                   fontface = "bold", size = size, color = n$ink %||% "grey10"),
    if (!is.null(n$sub)) annotate("text", n$x, n$y + (n$dy %||% up) - drop, label = n$sub,
                                  size = sub_size, color = n$ink %||% "grey25", lineheight = 0.95)
  )
}
`%||%` <- function(a, b) if (is.null(a)) b else a
note <- function(x, y, label, color = "grey30", hjust = 0.5, size = 3.6, ...) {
  annotate("text", x, y, label = label, color = color, hjust = hjust, size = size,
           fontface = "italic", lineheight = 0.95, ...)
}
canvas <- function(xlim, ylim) {
  list(coord_equal(xlim = xlim, ylim = ylim, expand = FALSE), theme_void(),
       theme(plot.background = element_rect(fill = "white", color = NA)))
}
blue <- "#00008B"; red <- "#8B0000"   # the colors of scale_fill_residual()

# ---- A: flowchart, triangle pointing left -----------------------------------
option_a <- function() {
  n <- list(
    specify = list(x = 1.3, y = 3, shape = superellipse(2.1, 1.25), fill = "#F2F2F2",
                   line = "grey35", name = "Specify", sub = "formulas"),
    fit     = list(x = 5.1, y = 3, shape = hexagon(2.1, 1.3), fill = "#E6E6F5",
                   line = blue, name = "Fit", sub = "glm(), loglm()"),
    compare = list(x = 8.9, y = 5, shape = diamond(3.1, 1.9), fill = "#FFF4D6",
                   line = "#A67C00", name = "Compare", sub = "LRstats()"),
    look    = list(x = 8.9, y = 1, shape = ellipse(2.6, 1.4), fill = "#F7E3E1",
                   line = red, name = "Look", sub = "geom_mosaic()")
  )
  ggplot() + lapply(n, node) +
    edge(n, "specify", "fit") + edge(n, "fit", "compare", bend = 0.25) +
    edge(n, "fit", "look", bend = -0.25) +
    edge(n, "compare", "look", bend = 0.25) + edge(n, "look", "compare", bend = 0.25) +
    edge(n, "look", "specify", bend = 0.95, color = red, width = 1.2) +
    note(3.2, 3.25, "a set of models") +
    note(6.35, 4.45, "does it fit?") + note(7.0, 2.2, "residuals", hjust = 0) +
    note(9.4, 3, "where does\nit fail?", hjust = 0) + note(8.4, 3, "worth the\nextra df?", hjust = 1) +
    note(3.6, 0.75, "revise: what does the pattern suggest?", color = red) +
    canvas(c(0, 10.7), c(-0.1, 6.2))
}

# ---- B: pictorial, each shape shows what the step works with ----------------
# The one used in the vignette (vignettes/fig/analysis-cycle.png)
option_b <- function() {
  n <- list(
    specify = list(x = 1.6, y = 3.4, shape = slanted(3.0, 1.6), fill = "#F2F2F2", line = "grey35",
                   name = "Specify", sub = "~ A*B + C"),
    fit     = list(x = 6.1, y = 5.75, shape = hexagon(3.2, 1.6), fill = "#E6E6F5", line = blue,
                   name = "Fit", sub = "glm(), loglm()"),
    compare = list(x = 10.2, y = 3.4, shape = diamond(3.7, 2.6), fill = "#FFF4D6", line = "#A67C00",
                   name = "Compare", sub = "G\u00b2, df, AIC"),
    look    = list(x = 6.1, y = 1.1, shape = rectangle(2.8, 2.0), fill = "white", line = "white")
  )
  # a small mosaic as the node
  tiles <- data.frame(xmin = c(4.70, 4.70, 5.97, 5.97, 6.87, 6.87),
                      xmax = c(5.90, 5.90, 6.80, 6.80, 7.50, 7.50),
                      ymin = c(0.10, 1.58, 0.10, 0.89, 0.10, 0.60),
                      ymax = c(1.51, 2.10, 0.82, 2.10, 0.53, 2.10),
                      fill = c("#8080C5", "#D9A6A0", "#FBF3F2", "#F0F0FA", "#B55A50", "#5A5AB0"),
                      line = c(blue, red, red, blue, red, blue),
                      type = c("solid", "dashed", "dashed", "solid", "dashed", "solid"))
  big <- function(...) note(..., size = 5.2)
  ggplot() + lapply(n, node, size = 7.2, sub_size = 4.9, drop = 0.52, up = 0.24) +
    geom_rect(data = tiles, aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax),
              fill = tiles$fill, color = tiles$line, linetype = tiles$type, linewidth = 0.5) +
    annotate("label", 6.1, 1.12, label = "Look", fontface = "bold", size = 7.2,
             fill = "white", border.color = NA, color = "grey10") +
    edge(n, "specify", "fit", bend = 0.35) + edge(n, "fit", "compare", bend = 0.35) +
    edge(n, "fit", "look") +
    edge(n, "compare", "look", bend = 0.35, color = red, width = 1.2) +
    edge(n, "look", "specify", bend = 0.35, color = red, width = 1.2) +
    edge(n, "compare", "specify", linetype = "22", color = "grey50") +
    big(2.6, 5.45, "one model,\nor several") + big(9.5, 5.5, "which is\nadequate?") +
    big(6.25, 4.3, "residuals", hjust = 0) +
    big(9.3, 1.15, "where does\nit fail?", color = red) +
    big(2.6, 1.2, "what is\nmissing?", color = red) +
    big(4.6, 3.68, "add or drop a term", color = "grey40") +
    canvas(c(0, 12.15), c(0, 6.65))
}

# ---- C: one path through the cycle, the Titanic example ---------------------
option_c <- function() {
  n <- list(
    specify = list(x = 1.4, y = 3, shape = superellipse(2.2, 1.2), fill = "#F2F2F2",
                   line = "grey35", name = "Specify", dy = 0),
    fit     = list(x = 5.6, y = 5, shape = hexagon(2.1, 1.2), fill = "#E6E6F5", line = blue,
                   name = "Fit", dy = 0),
    look    = list(x = 5.6, y = 1, shape = eye(3.1, 1.7), fill = "#F7E3E1", line = red,
                   name = "Look", dy = 0),
    compare = list(x = 9.4, y = 3, shape = diamond(2.9, 1.8), fill = "#FFF4D6", line = "#A67C00",
                   name = "Compare", dy = 0)
  )
  first <- "grey45"; second <- red
  step <- function(x, y, k, color) list(
    annotate("point", x, y, size = 7, color = color),
    annotate("text", x, y, label = k, color = "white", fontface = "bold", size = 3.8))
  ggplot() + lapply(n, node) +
    edge(n, "specify", "fit", bend = 0.55, color = first) +
    edge(n, "fit", "compare", bend = 0.55, color = first) +
    edge(n, "compare", "look", bend = 0.4, color = first) +
    edge(n, "look", "specify", bend = 0.4, color = second) +
    edge(n, "specify", "fit", bend = -0.2, color = second) +
    edge(n, "fit", "compare", bend = -0.2, color = second) +
    step(3.02, 4.78, 1, first) + step(7.95, 4.78, 2, first) + step(7.95, 1.4, 3, first) +
    step(3.05, 1.4, 4, second) + step(3.75, 3.72, 5, second) + step(7.25, 3.72, 6, second) +
    note(2.65, 4.95, "four models", hjust = 1) +
    note(8.3, 5.15, "all two-way terms best,\nbut G\u00b2 = 65.2 on 3 df", hjust = 0) +
    note(8.35, 1.05, "third class\nstands apart", hjust = 0) +
    note(2.7, 1.0, "add third-class\nwomen", hjust = 1, color = second) +
    note(6.95, 3.25, "G\u00b2 = 1.6 on 2 df:\nstop", color = second, hjust = 1) +
    canvas(c(0, 11.3), c(0, 6))
}

# the files are written from the package root
for (k in c("a", "b", "c")) {
  p <- get(paste0("option_", k))()
  ggsave(sprintf("dev/analysis-cycle/option-%s.png", k), p, width = 8.4, height = 4.8, dpi = 130)
}
ggsave("vignettes/fig/analysis-cycle.png", option_b(), width = 8.4, height = 4.6, dpi = 180)
