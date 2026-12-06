# Prototype: animate any mosaic over a variable.
#
#   source("dev/mosaic-animate.R")
#   p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
#     geom_mosaic(expected = "independence", jitter = TRUE)
#   mosaic_animate(p, by = Dept, file = "ucb.gif")
#
# One state per level of `by`. Between states, the *frequencies* are
# interpolated (cell by cell, over the complete cross-classification), and so
# is any `expected` table that has a `by` dimension; each frame is then an
# ordinary mosaic of the interpolated table. Unlike tweening the drawn
# rectangles (gganimate), every frame is an exact mosaic: tiles stay nested,
# and the axis labels move with the cells.
#
# Design notes: dev/ipf-animation.md, issues/TASKS.md ("cheaper alternative
# to gganimate"). If this works out, it moves to R/ and ipf_gif() becomes a
# wrapper (data repeated per step, `expected` with a `step` dimension).

library(ggmosaic2)

# ---- stable points ---------------------------------------------------------
# geom_mosaic(jitter = TRUE) draws all points from one random stream, so when
# one cell's count changes, every later point moves. For animation each cell
# needs its own streams (one for x, one for y): then a cell keeping k points
# keeps the same k positions, and points only appear or disappear.
# Prototype only: patches the package's internal mosaic_jitter_points() for
# this session. In R/ this would replace the `u <- ...` lines.
stable_cell_uniforms <- function(n, seed) {
  if (is.null(seed)) {
    cell <- rep(seq_along(n), n)
    return(list(x = stats::runif(length(cell)), y = stats::runif(length(cell))))
  }
  base <- as.numeric(seed) %% 1e8
  draw <- function(offset) {
    unlist(lapply(seq_along(n), function(i) {
      if (n[i] == 0) return(numeric(0))
      withr::with_seed(base + 2 * i + offset, stats::runif(n[i]))
    }))
  }
  list(x = draw(0), y = draw(1))
}

local({
  f <- ggmosaic2:::mosaic_jitter_points
  b <- body(f)
  is_u <- vapply(as.list(b), function(e) {
    is.call(e) && identical(e[[1]], as.name("<-")) && identical(e[[2]], as.name("u"))
  }, logical(1))
  stopifnot(sum(is_u) == 1)
  b[[which(is_u)]] <- bquote(u <- .(stable_cell_uniforms)(n, seed))
  body(f) <- b
  utils::assignInNamespace("mosaic_jitter_points", f, "ggmosaic2")
})

# ---- mosaic_animate() --------------------------------------------------------
# plot     A ggplot with mosaic layers, using the plot's data (layers with their
#          own `data` are not supported).
# by       The variable whose levels are the states: a column of the plot's
#          data, unquoted or as a string.
# states   Levels of `by` to show, in order. Default: all, in level order.
#          Moves go between consecutive states given, so leaving some out
#          glides over them.
# file     ".gif" (gifski) or ".mp4" (av). NULL: return the frames, a list of
#          ggplots, e.g. for knitr's fig.show = "animate" (pauses are repeated
#          frames).
# fps, pause, move   Timing in seconds, as in ipf_gif(): each state held for
#          `pause` (3x for the first and last), each move takes `move`.
# ease     Ease in and out of each move (smoothstep) instead of constant speed.
# label    Subtitle for a frame: function(from, to, t) of the two state labels
#          and the fraction of the move; NULL for none. The default gives
#          "Dept: A" when holding and "Dept: A -> B" while moving.
mosaic_animate <- function(plot, by, states = NULL, file = NULL, fps = 8,
                           pause = 1.5, move = 1, ease = TRUE, label = NULL,
                           width = 7, height = 6, res = 96,
                           progress = interactive()) {
  by <- rlang::as_name(rlang::ensym(by))
  data <- plot$data
  if (!is.data.frame(data) || !by %in% names(data)) {
    stop("`by` must be a column of the plot's data.", call. = FALSE)
  }
  if (any(vapply(plot$layers, function(l) is.data.frame(l$data), logical(1)))) {
    stop("Layers with their own `data` are not supported.", call. = FALSE)
  }

  # the table: weight summed over the mosaic variables x `by`, all combinations
  # (cells empty in one state are present, with 0, in every frame)
  mappings <- c(list(plot$mapping), lapply(plot$layers, function(l) l$mapping))
  weight <- NULL
  for (m in mappings) if (!is.null(m$weight)) weight <- m$weight
  vars <- unique(unlist(lapply(mappings, function(m) {
    unlist(lapply(m[setdiff(names(m), "weight")], function(e) all.vars(rlang::quo_get_expr(e))))
  })))
  vars <- setdiff(intersect(vars, names(data)), by)
  w <- if (is.null(weight)) rep(1, nrow(data)) else rlang::eval_tidy(weight, data)
  tab <- tapply(w, data[c(vars, by)], sum, default = 0)
  tab[is.na(tab)] <- 0  # (factor levels keep their order in tapply())
  all_states <- dimnames(tab)[[by]]
  if (is.null(states)) states <- all_states
  states <- as.character(states)
  bad <- setdiff(states, all_states)
  if (length(bad)) stop("Not levels of `", by, "`: ", paste(bad, collapse = ", "), call. = FALSE)

  # weights now come from the interpolated table, in a column `.weight`
  # (layers are reference objects: change copies, not the caller's plot)
  plot$mapping$weight <- rlang::quo(.weight)
  for (i in seq_along(plot$layers)) {
    if (!is.null(plot$layers[[i]]$mapping$weight)) {
      layer <- copy_layer(plot$layers[[i]])
      layer$mapping$weight <- NULL
      plot$layers[[i]] <- layer
    }
  }

  # a fixed residual legend, unless the plot has a fill scale
  is_set <- function(ex) !is.null(ex) && !inherits(ex, "ggmosaic_inherit_setting")
  has_expected <- is_set(plot$ggmosaic2_settings$expected) ||
    any(vapply(plot$layers, function(l) is_set(l$stat_params$expected), logical(1)))
  if (has_expected && is.null(plot$scales$get_scales("fill"))) {
    plot <- plot + scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4))
  }

  if (is.null(label)) {
    label <- function(from, to, t) {
      if (t == 0) paste0(by, ": ", from) else paste0(by, ": ", from, " → ", to)
    }
  }

  frame <- function(from, to, t) {
    tt <- if (ease) t * t * (3 - 2 * t) else t
    p <- plot
    p$data <- anim_frame_data(tab, vars, by, from, to, tt)
    # expected tables with a `by` dimension: the interpolated slice
    for (i in seq_along(p$layers)) {
      ex <- p$layers[[i]]$stat_params$expected
      if (anim_has_dim(ex, by)) {
        layer <- copy_layer(p$layers[[i]])  # don't modify `plot`
        layer$stat_params$expected <- anim_slice(ex, by, from, to, tt)
        p$layers[[i]] <- layer
      }
    }
    ex <- p$ggmosaic2_settings$expected
    if (anim_has_dim(ex, by)) {
      p$ggmosaic2_settings$expected <- anim_slice(ex, by, from, to, tt)
    }
    if (is.function(label)) p <- p + labs(subtitle = label(from, to, t))
    p
  }

  sched <- anim_schedule(states, fps, pause, move)
  if (is.null(file)) {
    frames <- list()
    for (i in seq_len(nrow(sched))) {
      frames[[i]] <- if (i > 1 && same_row(sched, i)) {
        frames[[i - 1]]
      } else {
        frame(sched$from[i], sched$to[i], sched$t[i])
      }
    }
    return(frames)
  }
  anim_render(sched, frame, file, fps, width, height, res, progress)
}

# Data for one frame: the table interpolated between states `from` and `to`,
# in frequency form with the weight in `.weight` and `by` set to the nearer
# state (so mappings that use `by` still work)
anim_frame_data <- function(tab, vars, by, from, to, t) {
  k <- match(by, names(dimnames(tab)))
  slice <- function(s) {
    idx <- rep(list(TRUE), length(dim(tab)))
    idx[[k]] <- s
    do.call(`[`, c(list(tab), idx, drop = FALSE))
  }
  w <- (1 - t) * slice(from) + t * slice(to)
  d <- as.data.frame(as.table(w), stringsAsFactors = TRUE, responseName = ".weight")
  d[[by]] <- factor(if (t < 0.5) from else to, levels = dimnames(tab)[[by]])
  d
}

# A copy of a layer that can be changed without changing the original.
# Layers are environments (ggproto objects), so they must be copied, not
# modified. A sibling with the same fields (env_clone) has no link to the
# original. Fields are copied shallowly: replace them (as below), do not
# modify environments they hold.
#
# Not ggproto(NULL, p$layers[[i]]): ggproto() keeps its parent as the
# *expression* `p$layers[[i]]` and re-evaluates it in the caller's frame on
# every inherited field lookup. After `p$layers[[i]] <- <the child>` that
# expression gives the child itself, so the child is its own parent and the
# first lookup that climbs the chain (ggplot2's `layer$constructor`) recurses
# until "node stack overflow". This happens with any ggplot2 layer
# (geom_point() too), not just mosaic layers. A child made inside a function
# (`function(layer) ggproto(NULL, layer)`) is safe, since its parent is that
# call's own `layer`; a loop variable shared by several children is not (all
# would get the last value as parent).
copy_layer <- function(layer) {
  new <- rlang::env_clone(layer)
  class(new) <- class(layer)
  new
}

anim_has_dim <- function(x, by) {
  (is.table(x) || is.array(x)) && by %in% names(dimnames(x))
}

# An expected table between states, without its `by` dimension
anim_slice <- function(x, by, from, to, t) {
  x <- as.table(x)
  k <- match(by, names(dimnames(x)))
  pick <- function(s) {
    idx <- rep(list(TRUE), length(dim(x)))
    idx[[k]] <- s
    do.call(`[`, c(list(x), idx, drop = FALSE))
  }
  y <- (1 - t) * pick(from) + t * pick(to)
  margin.table(y, setdiff(seq_along(dim(x)), k))
}

# Is row i of the schedule the same frame as row i - 1 (a pause)?
same_row <- function(sched, i) {
  sched$from[i] == sched$from[i - 1] && sched$to[i] == sched$to[i - 1] &&
    sched$t[i] == sched$t[i - 1]
}

# Frame schedule: hold each state (3x for first and last), move between them
anim_schedule <- function(states, fps, pause, move) {
  n <- length(states)
  rows <- list()
  for (i in seq_len(n)) {
    h <- max(1L, round(fps * pause * if (i == 1 || i == n) 3 else 1))
    rows[[length(rows) + 1L]] <- data.frame(from = states[i], to = states[i], t = rep(0, h))
    if (i < n) {
      nt <- max(1L, round(fps * move))
      rows[[length(rows) + 1L]] <- data.frame(from = states[i], to = states[i + 1],
                                              t = seq_len(nt) / (nt + 1))
    }
  }
  do.call(rbind, rows)
}

anim_render <- function(sched, frame, file, fps, width, height, res, progress) {
  ext <- tolower(tools::file_ext(file))
  if (ext == "gif") {
    rlang::check_installed("gifski", reason = "to write an animated GIF.")
  } else if (ext == "mp4") {
    rlang::check_installed("av", reason = "to write an MP4 video.")
  } else {
    stop("`file` must end in .gif or .mp4.", call. = FALSE)
  }
  device <- if (requireNamespace("ragg", quietly = TRUE)) {
    function(f) ragg::agg_png(f, width = width, height = height, units = "in", res = res)
  } else {
    function(f) grDevices::png(f, width = width, height = height, units = "in", res = res)
  }
  dir <- tempfile("mosaic-frames-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  files <- file.path(dir, sprintf("frame%04d.png", seq_len(nrow(sched))))
  if (progress) bar <- utils::txtProgressBar(max = nrow(sched), style = 3)
  for (i in seq_len(nrow(sched))) {
    if (i > 1 && same_row(sched, i)) {
      file.copy(files[i - 1], files[i])
    } else {
      device(files[i])
      tryCatch(print(frame(sched$from[i], sched$to[i], sched$t[i])),
               finally = grDevices::dev.off())
    }
    if (progress) utils::setTxtProgressBar(bar, i)
  }
  if (progress) close(bar)
  if (ext == "gif") {
    gifski::gifski(files, file, width = round(width * res), height = round(height * res),
                   delay = 1 / fps, progress = FALSE)
  } else {
    av::av_encode_video(files, file, framerate = fps, verbose = FALSE)
  }
  invisible(file)
}
