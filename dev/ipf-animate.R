# Prototype: animate iterative proportional fitting as an expected-area mosaic
# (the pressure model of Friendly 1995, sec. 3.2).
#
# Each frame is geom_mosaic(expected = <fitted table>, area = "expected",
# jitter = TRUE) for one step of IPF (dev/ipf.R). The jitter seed is fixed, so
# every observation keeps its relative position within its cell and the
# points travel with the partitions. Between steps the fitted tables are
# interpolated linearly, so the partitions glide instead of jumping.
#
# Only the cycles in which G2 visibly falls are animated step by step (see
# ipf_visible_cycles() in dev/ipf.R); the animation then glides once from the
# end of the last visible cycle to the converged fit.
#
# Frames are drawn directly (ragg) and assembled with gifski. See
# dev/ipf-animation.md for notes on doing this with gganimate instead.
#
#   source("dev/ipf.R"); source("dev/ipf-animate.R")
#   steps <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
#   ipf_plot(steps, aes(x = product(Sex, Hair, Eye)), from = 2, to = 3, t = 0.5)
#   ipf_gif(steps, aes(x = product(Sex, Hair, Eye)), "ipf.gif")

library(ggmosaic2)

`%||%` <- function(a, b) if (is.null(a)) b else a

# Steps (0 = start) shown one by one, then the final converged step
ipf_key_steps <- function(steps, tol = 0.01) {
  last <- nrow(steps$steps) - 1L
  shown <- ipf_visible_cycles(steps, tol)
  keys <- steps$steps$step[steps$steps$cycle <= shown]
  # no glide to the final fit if it is already reached (e.g. a model with a
  # closed-form fit, which IPF gets exactly in one cycle)
  if (max(abs(steps$fits[[last + 1L]] - steps$fits[[max(keys) + 1L]])) < 1e-8) {
    return(keys)
  }
  unique(c(keys, last))
}

# Fitted table a fraction t of the way from step `from` to step `to`
ipf_fit_between <- function(steps, from, to = from, t = 0) {
  a <- steps$fits[[from + 1L]]
  if (t == 0 || from == to) return(a)
  (1 - t) * a + t * steps$fits[[to + 1L]]
}

# Caption describing the move from step `from` to step `to`, with the G2 of
# the table actually drawn
ipf_caption <- function(steps, from, to, t, fit) {
  d <- steps$steps
  k <- if (t > 0) to else from
  s <- d[k + 1L, ]
  what <- if (k == 0) {
    "start: all cells equal"
  } else if (t > 0 && to - from > 1) {
    sprintf("cycles %d–%d: converging", d$cycle[from + 2L], s$cycle)
  } else if (k == nrow(d) - 1L && from != to - 1L && t == 0) {
    sprintf("converged after %d cycles", s$cycle)
  } else {
    sprintf("cycle %d: balance %s", s$cycle, s$margin)
  }
  G2 <- ipf_fit_stats(steps$table, fit)[["G2"]]
  sprintf("Step %d, %s.   G² = %.1f", k, what, G2)
}

# One frame. `mapping` gives the mosaic variables, e.g.
# aes(x = product(Sex, Hair, Eye)); the counts come from steps$table.
# Fixed residual limits and breaks keep the legend still across frames.
ipf_plot <- function(steps, mapping, from = 0, to = from, t = 0,
                     seed = 1995, limits = c(-4, 4),
                     breaks = c(-4, -2, 0, 2, 4), jitter_size = 1.2,
                     title = NULL, caption = NULL, base_size = 12) {
  data <- as.data.frame(steps$table)
  mapping$weight <- quote(Freq)
  fit <- ipf_fit_between(steps, from, to, t)
  model <- paste(vapply(steps$margins, paste, character(1), collapse = ":"),
                 collapse = ", ")
  ggplot(data, mapping) +
    geom_mosaic(expected = fit, area = "expected",
                jitter = TRUE, jitter_colour = "black",
                jitter_size = jitter_size, seed = seed) +
    scale_fill_residual(limits = limits, breaks = breaks) +
    labs(title = title %||% paste0("IPF for margins {", model, "}"),
         subtitle = caption %||% ipf_caption(steps, from, to, t, fit)) +
    theme_mosaic(base_size = base_size)
}

# Frame schedule, timed in seconds at `fps` frames per second: a pause of
# `pause` on each key step (3 times as long on the start and the final fit)
# and a glide of `move` between key steps (twice as long for the final glide
# over the remaining cycles).
ipf_schedule <- function(steps, fps = 12, pause = 1.5, move = 1, tol = 0.01) {
  keys <- ipf_key_steps(steps, tol)
  n <- length(keys)
  rows <- list()
  for (i in seq_len(n)) {
    h <- max(1L, round(fps * pause * if (i == 1 || i == n) 3 else 1))
    rows[[length(rows) + 1L]] <- data.frame(from = keys[i], to = keys[i], t = rep(0, h))
    if (i < n) {
      nt <- max(1L, round(fps * move * if (keys[i + 1] - keys[i] > 1) 2 else 1))
      rows[[length(rows) + 1L]] <- data.frame(
        from = keys[i], to = keys[i + 1], t = seq_len(nt) / (nt + 1))
    }
  }
  do.call(rbind, rows)
}

# Render an animated GIF. Timing is in seconds (see ipf_schedule()); each
# distinct frame is drawn once and copied for the pauses.
ipf_gif <- function(steps, mapping, file, fps = 12, pause = 1.5, move = 1,
                    tol = 0.01, width = 7, height = 6, res = 96, ...) {
  sched <- ipf_schedule(steps, fps, pause, move, tol)
  dir <- tempfile("ipf-frames-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  files <- file.path(dir, sprintf("frame%04d.png", seq_len(nrow(sched))))
  for (i in seq_len(nrow(sched))) {
    if (i > 1 && all(sched[i, ] == sched[i - 1, ])) {
      file.copy(files[i - 1], files[i])
      next
    }
    ragg::agg_png(files[i], width = width, height = height, units = "in", res = res)
    print(ipf_plot(steps, mapping, sched$from[i], sched$to[i], sched$t[i], ...))
    grDevices::dev.off()
  }
  gifski::gifski(files, file, width = width * res, height = height * res,
                 delay = 1 / fps, progress = FALSE)
  invisible(file)
}

# Static small multiples of selected steps, for print: by default the start,
# each margin of the first cycle, and the final fit
ipf_panels <- function(steps, mapping, at = NULL, ncol = 3, ...) {
  if (is.null(at)) {
    at <- unique(c(0, seq_along(steps$margins), nrow(steps$steps) - 1L))
  }
  plots <- lapply(at, function(k)
    ipf_plot(steps, mapping, from = k, title = "", base_size = 9, ...) +
      theme(legend.position = "none"))
  patchwork::wrap_plots(plots, ncol = ncol)
}

# G2 (energy) by step; the steps after the last visible cycle are greyed
ipf_trace <- function(steps, tol = 0.01) {
  d <- steps$steps
  d$shown <- d$cycle <= ipf_visible_cycles(steps, tol)
  ggplot(d, aes(step, G2)) +
    geom_line(colour = "grey50") +
    geom_point(aes(colour = margin, alpha = shown), size = 2.5) +
    scale_alpha_manual(values = c(`TRUE` = 1, `FALSE` = 0.3), guide = "none") +
    scale_y_log10() +
    labs(x = "IPF step", y = "G² (log scale)", colour = "Margin balanced") +
    theme_minimal(base_size = 12)
}
