#' Draw and animate the steps of iterative proportional fitting
#'
#' These functions draw the result of [ipf_steps()] as expected-area mosaics:
#' each tile has the area its fitted frequency gives it, is shaded by its
#' Pearson residual, and holds one jittered point per observation. This is
#' the "pressure" model of Friendly (1995): where the points are crowded, the
#' fit gives the cell too little room, and each IPF step moves one set of
#' partitions so that its margin comes to balance.
#'
#' * `ipf_plot()` draws one step.
#' * `ipf_gif()` writes an animated GIF: the steps of the cycles in which G²
#'   visibly falls, one after another with the fitted tables interpolated
#'   between them, then one glide to the converged fit.
#' * `ipf_panels()` draws several steps side by side, a static version of the
#'   animation for print.
#' * `ipf_trace()` plots G² against the step, the "energy" of the fit.
#' * `plot()` on the result of [ipf_steps()] draws any of the static views,
#'   chosen by `type`: by default the converged fit, as `ipf_plot()` does.
#'
#' @param steps The result of [ipf_steps()].
#' @param step The step to draw: 0 is the start (all cells equal), and the
#'   last step, the default, is the converged fit. Steps are numbered as in
#'   the `step` column of `steps$steps`.
#' @param mapping The mosaic variables, as an [aes()] mapping such as
#'   `aes(x = product(Sex, Hair, Eye))`; `conds` can be used too. Only the
#'   table's variables can appear, and a `weight` is added. The default
#'   is `product()` of all the table's variables in reverse order, so the
#'   first variable gives the columns, the second the rows, and so on. A
#'   mapping that leaves out some variables shows the fit summed over them.
#' @param ... Other arguments to [geom_mosaic()], for example
#'   `jitter_color`, `jitter_size`, `jitter_alpha`, `jitter_shape`,
#'   `jitter_fill`, `jitter_stroke`, `offset`
#'   or `jitter = FALSE`. Unlike in `geom_mosaic()`, `jitter = TRUE` and
#'   `jitter_size = 1.2` by default. `expected` and `area` are set by these
#'   functions.
#' @param limits,breaks Limits and breaks of the residual fill scale (see
#'   [scale_fill_residual()]). They are fixed, so that a color means the
#'   same residual in every step; residuals beyond the limits get the end
#'   color.
#' @param seed Seed for the jittered points. It is the same for every step,
#'   so each observation keeps its relative place in its cell and the points
#'   move with the partitions.
#' @param title,subtitle Plot title and subtitle. By default the title names
#'   the margins fitted, and the subtitle the step with its G².
#' @param base_size Base font size, for [theme_mosaic()].
#'
#' @details
#' ## Using your own data
#'
#' Two calls do it: [ipf_steps()] for the fit, then one of these to draw it.
#'
#' ```
#' steps <- ipf_steps(mydata, ~ A*B + C)
#' ipf_plot(steps)                 # the converged fit
#' ipf_panels(steps)               # selected steps
#' ipf_gif(steps, "ipf.gif")       # the animation
#' ```
#'
#' `mydata` can be a table, a data frame of counts, or a data frame with one
#' row per observation; see [ipf_steps()]. A data frame should have only the
#' variables of the table (and the counts), so select those first. Factor
#' levels give the order of the categories; unused levels become empty
#' categories.
#'
#' What makes a good picture:
#'
#' * **Size of the table.** Each step draws every cell of the table. Up to
#'   about 32 cells (e.g. 4 x 4 x 2) read well. With four variables, such as
#'   [Titanic], the labels crowd; map only some of the variables (`mapping`,
#'   which shows the fit summed over the others) or split the plot with
#'   `conds`.
#' * **Number of observations.** There is one point per observation. A few
#'   hundred to a few thousand work: for [UCBAdmissions] (4526) use smaller,
#'   paler points (`jitter_size = 0.3, jitter_alpha = 0.3`). With tens of
#'   thousands the points fill the tiles; leave them out (`jitter = FALSE`),
#'   which still shows the areas moving.
#' * **Zero cells.** Cells with no observations are fine. A zero in a fitted
#'   margin (no children in the Titanic crew) gives fitted zeros: empty
#'   tiles, with no residual.
#' * **Long labels.** Category names must fit in the narrowest column or
#'   row; abbreviate them in the data first (e.g. `"M"`, `"F"`).
#' * **Choice of model.** Models with a closed-form fit, such as mutual
#'   independence (`~ A + B + C`) or joint independence (`~ A*B + C`), reach
#'   the fit in the first cycle, one step per margin: the clearest view of
#'   what each margin does. Other models, such as `~ (A + B + C)^2`, need
#'   several cycles, though G² usually falls little after the first two.
#' * **Time and file size.** `ipf_gif()` draws each distinct frame once, and
#'   the time and size grow with the number of frames. Each cycle shown step
#'   by step adds about `fps * (pause + move)` frames per margin. As a guide,
#'   at `res = 80` and 6.5 x 5.5 inches, a two-way independence model takes
#'   100 frames (4 seconds, 0.5 MB); `~ (Hair + Eye + Sex)^2` for
#'   [HairEyeColor] 208 frames (16 seconds, 1.7 MB); and all two-way
#'   margins of [Titanic], six margins over four cycles, 568 frames
#'   (65 seconds, 8.5 MB). For a model with many margins, raise `tol` to
#'   show fewer cycles one step at a time (`tol = 0.1` gives two cycles for
#'   Titanic, 328 frames) or shorten `pause` and `move`; lower `fps`, `res`
#'   or the size for a smaller file. Try [ipf_panels()] and [ipf_trace()]
#'   first: they are quick, and show which steps the animation will include.
#'
#' @return `ipf_plot()` and `ipf_trace()` return a ggplot; `ipf_panels()` a
#'   patchwork; `ipf_gif()` the file name, invisibly. `plot()` draws its
#'   view and returns it invisibly.
#'
#' @references Friendly, M. (1995). Conceptual and visual models for
#'   categorical data. *The American Statistician*, 49(2), 153–160.
#'   \doi{10.1080/00031305.1995.10476134}
#'
#' @seealso [ipf_steps()], [geom_mosaic()], [scale_fill_residual()]
#' @export
#' @examples
#' steps <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
#'
#' # The start, after the first step, and the converged fit
#' ipf_plot(steps, step = 0)
#' ipf_plot(steps, step = 1)
#' ipf_plot(steps)
#'
#' # Only Hair and Eye, summed over Sex; different point settings
#' ipf_plot(steps, step = 1, mapping = aes(x = product(Hair, Eye)),
#'          jitter_size = 0.8, jitter_alpha = 0.6)
#'
#' # G2 by step
#' ipf_trace(steps)
#'
#' # The same views with plot()
#' plot(steps)                       # the converged fit
#' plot(steps, step = 1)             # a step
#' plot(steps, type = "trace")
#'
#' \donttest{
#' if (requireNamespace("patchwork", quietly = TRUE)) {
#'   ipf_panels(steps)
#' }
#'
#' # Mutual independence: one cycle reaches the fit
#' if (requireNamespace("gifski", quietly = TRUE)) {
#'   gif <- ipf_gif(ipf_steps(HairEyeColor, ~ Hair + Eye + Sex),
#'                  tempfile(fileext = ".gif"), res = 60)
#' }
#' }
ipf_plot <- function(steps, step = NULL, mapping = NULL, ...,
                     limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4),
                     seed = 1995, title = NULL, subtitle = NULL,
                     base_size = 12) {
  ipf_check_steps(steps)
  if (inherits(step, "ggplot2::mapping") || inherits(step, "uneval")) {
    stop("`step` is a mapping: did you mean `mapping = aes(...)`?",
         call. = FALSE)
  }
  last <- nrow(steps$steps) - 1L
  if (is.null(step)) step <- last
  if (!is.numeric(step) || length(step) != 1L || is.na(step) ||
      step != round(step) || step < 0 || step > last) {
    stop("`step` must be a whole number from 0 to ", last,
         " (the steps in `steps$steps`).", call. = FALSE)
  }
  ipf_frame(steps, ipf_mapping(steps, mapping), from = step, to = step,
            t = 0, ..., limits = limits, breaks = breaks, seed = seed,
            title = title, subtitle = subtitle, base_size = base_size)
}

#' @rdname ipf_plot
#' @param file Path of the GIF file to write.
#' @param fps Frames per second.
#' @param pause,move Timing in seconds: each step shown is held for `pause`
#'   (three times as long for the start and the final fit), and the move
#'   from one step to the next takes `move` (twice as long for the final
#'   glide over the remaining cycles).
#' @param tol The animation shows step by step the leading cycles in which
#'   G² falls by at least this fraction, then glides to the converged fit.
#'   In `ipf_trace()`, the later steps are drawn faded.
#' @param width,height,res Frame size in inches, and resolution in pixels
#'   per inch.
#' @param progress Show a progress bar while drawing the frames?
#' @export
ipf_gif <- function(steps, file, mapping = NULL, ..., fps = 8, pause = 1.5,
                    move = 1, tol = 0.01, width = 7, height = 6, res = 96,
                    progress = interactive()) {
  ipf_check_steps(steps)
  rlang::check_installed("gifski", reason = "to write an animated GIF.")
  if (!is.character(file) || length(file) != 1L) {
    stop("`file` must be a single file name.", call. = FALSE)
  }
  mapping <- ipf_mapping(steps, mapping)
  sched <- ipf_schedule(steps, fps, pause, move, tol)
  device <- if (requireNamespace("ragg", quietly = TRUE)) {
    function(f) ragg::agg_png(f, width = width, height = height,
                              units = "in", res = res)
  } else {
    function(f) grDevices::png(f, width = width, height = height,
                               units = "in", res = res)
  }

  dir <- tempfile("ipf-frames-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  files <- file.path(dir, sprintf("frame%04d.png", seq_len(nrow(sched))))
  if (progress) bar <- utils::txtProgressBar(max = nrow(sched), style = 3)
  for (i in seq_len(nrow(sched))) {
    if (i > 1 && all(sched[i, ] == sched[i - 1, ])) {
      # a pause: the same frame again
      file.copy(files[i - 1], files[i])
    } else {
      device(files[i])
      tryCatch(
        print(ipf_frame(steps, mapping, sched$from[i], sched$to[i],
                        sched$t[i], ...)),
        finally = grDevices::dev.off()
      )
    }
    if (progress) utils::setTxtProgressBar(bar, i)
  }
  if (progress) close(bar)
  gifski::gifski(files, file, width = round(width * res),
                 height = round(height * res), delay = 1 / fps,
                 progress = FALSE)
  invisible(file)
}

#' @rdname ipf_plot
#' @param at The steps to draw. The default is the start, each step of the
#'   first cycle, and the converged fit.
#' @param ncol Number of columns of panels.
#' @export
ipf_panels <- function(steps, at = NULL, mapping = NULL, ..., ncol = 3,
                       base_size = 9) {
  ipf_check_steps(steps)
  rlang::check_installed("patchwork", reason = "to arrange the panels.")
  if (is.null(at)) {
    at <- unique(c(0L, seq_along(steps$margins), nrow(steps$steps) - 1L))
  }
  mapping <- ipf_mapping(steps, mapping)
  plots <- lapply(at, function(k)
    ipf_plot(steps, step = k, mapping = mapping, ..., title = "",
             base_size = base_size) +
      theme(legend.position = "none"))
  patchwork::wrap_plots(plots, ncol = ncol)
}

#' @rdname ipf_plot
#' @export
ipf_trace <- function(steps, tol = 0.01, base_size = 12) {
  ipf_check_steps(steps)
  d <- steps$steps
  d$shown <- d$cycle <= ipf_visible_cycles(steps, tol)
  d$margin <- factor(d$margin, unique(d$margin))
  ggplot(d, aes(.data$step, .data$G2)) +
    geom_line(colour = "grey50") +
    geom_point(aes(colour = .data$margin, alpha = .data$shown), size = 2.5) +
    scale_alpha_manual(values = c(`TRUE` = 1, `FALSE` = 0.3), guide = "none") +
    scale_y_log10() +
    labs(x = "IPF step", y = "G\u00b2 (log scale)", colour = "Margin fitted",
         title = ipf_title(steps)) +
    theme_minimal(base_size = base_size)
}

#' @rdname ipf_plot
#' @param x The result of [ipf_steps()].
#' @param type Which view `plot()` draws: `"mosaic"` (the default) a single
#'   step with `ipf_plot()`, `"panels"` several steps with `ipf_panels()`,
#'   or `"trace"` G² by step with `ipf_trace()`. Other arguments in `...`,
#'   such as `step`, `at` or `mapping`, go to that function. For an
#'   animation, use `ipf_gif()`.
#' @export
plot.ipf_steps <- function(x, type = c("mosaic", "panels", "trace"), ...) {
  type <- match.arg(type)
  p <- switch(type,
    mosaic = ipf_plot(x, ...),
    panels = ipf_panels(x, ...),
    trace  = ipf_trace(x, ...)
  )
  print(p)
  invisible(p)
}

# ---- internal helpers ---------------------------------------------------

ipf_check_steps <- function(steps) {
  if (!inherits(steps, "ipf_steps")) {
    stop("`steps` must be the result of `ipf_steps()`.", call. = FALSE)
  }
}

ipf_model_label <- function(steps) {
  paste0("{", paste(vapply(steps$margins, paste, character(1), collapse = ":"),
                    collapse = ", "), "}")
}

# Title naming the margins, wrapped when there are many
ipf_title <- function(steps) {
  paste(strwrap(paste0("IPF for margins ", ipf_model_label(steps)), 55),
        collapse = "
")
}

# The mosaic mapping: the default is product() of the table's variables in
# reverse order; a given mapping may use only the table's variables. A weight
# for the counts is always added.
ipf_mapping <- function(steps, mapping) {
  varnames <- names(dimnames(steps$table))
  if (is.null(mapping)) {
    mapping <- aes(x = product(!!!rlang::syms(rev(varnames))))
  } else if (!inherits(mapping, "ggplot2::mapping") &&
             !inherits(mapping, "uneval")) {
    stop("`mapping` must be made with `aes()`, e.g. ",
         "`aes(x = product(", paste(rev(varnames), collapse = ", "), "))`.",
         call. = FALSE)
  }
  used <- unique(unlist(lapply(mapping, function(q) all.vars(rlang::quo_get_expr(q)))))
  unknown <- setdiff(used, c(varnames, "Freq"))
  if (length(unknown)) {
    stop("`mapping` uses ", paste0("`", unknown, "`", collapse = ", "),
         ", not in the table. Its variables are: ",
         paste(varnames, collapse = ", "), ".", call. = FALSE)
  }
  mapping$weight <- rlang::quo(!!rlang::sym("Freq"))
  mapping
}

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

# Subtitle describing the move from step `from` to step `to`, with the G2 of
# the table actually drawn
ipf_caption <- function(steps, from, to, t, fit) {
  d <- steps$steps
  k <- if (t > 0) to else from
  s <- d[k + 1L, ]
  what <- if (k == 0) {
    "start: all cells equal"
  } else if (t > 0 && to - from > 1) {
    sprintf("cycles %d\u2013%d: converging", d$cycle[from + 2L], s$cycle)
  } else if (k == nrow(d) - 1L && from != to - 1L && t == 0) {
    sprintf("converged after %d cycles", s$cycle)
  } else {
    sprintf("cycle %d: balance %s", s$cycle, s$margin)
  }
  G2 <- ipf_fit_stats(steps$table, fit)[["G2"]]
  sprintf("Step %d, %s.   G\u00b2 = %.1f", k, what, G2)
}

# One frame: the fit a fraction t of the way from step `from` to step `to`
ipf_frame <- function(steps, mapping, from = 0, to = from, t = 0, ...,
                      limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4),
                      seed = 1995, title = NULL, subtitle = NULL,
                      base_size = 12) {
  dots <- list(...)
  # American spelling: jitter_color is geom_mosaic()'s alias for jitter_colour
  names(dots)[names(dots) == "jitter_color"] <- "jitter_colour"
  fixed <- intersect(names(dots), c("expected", "area", "mapping", "data"))
  if (length(fixed)) {
    stop(paste0("`", fixed, "`", collapse = ", "),
         " can't be given here: the IPF functions set it.", call. = FALSE)
  }
  fit <- ipf_fit_between(steps, from, to, t)
  layer_args <- utils::modifyList(
    list(expected = fit, area = "expected", jitter = TRUE,
         jitter_size = 1.2, seed = seed),
    dots
  )
  if (is.null(title)) title <- ipf_title(steps)
  if (is.null(subtitle)) subtitle <- ipf_caption(steps, from, to, t, fit)
  # as.data.frame() would make names like `Hair Colour` syntactic
  data <- as.data.frame(steps$table)
  names(data) <- c(names(dimnames(steps$table)), "Freq")
  ggplot(data, mapping) +
    do.call(geom_mosaic, layer_args) +
    scale_fill_residual(limits = limits, breaks = breaks) +
    labs(title = title, subtitle = subtitle) +
    theme_mosaic(base_size = base_size)
}

# Frame schedule, timed in seconds at `fps` frames per second: a pause of
# `pause` on each key step (3 times as long on the start and the final fit)
# and a glide of `move` between key steps (twice as long for the final glide
# over the remaining cycles).
ipf_schedule <- function(steps, fps = 8, pause = 1.5, move = 1, tol = 0.01) {
  keys <- ipf_key_steps(steps, tol)
  n <- length(keys)
  rows <- list()
  for (i in seq_len(n)) {
    h <- max(1L, round(fps * pause * if (i == 1 || i == n) 3 else 1))
    rows[[length(rows) + 1L]] <- data.frame(from = keys[i], to = keys[i],
                                            t = rep(0, h))
    if (i < n) {
      nt <- max(1L, round(fps * move * if (keys[i + 1] - keys[i] > 1) 2 else 1))
      rows[[length(rows) + 1L]] <- data.frame(
        from = keys[i], to = keys[i + 1], t = seq_len(nt) / (nt + 1))
    }
  }
  do.call(rbind, rows)
}
