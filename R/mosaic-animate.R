#' Animate a mosaic over a variable
#'
#' Draws a mosaic plot once for each level of a variable (the *states*) and
#' animates the changes between them, as an animated GIF, an MP4 video, or a
#' list of frames. Between two states the cell frequencies are interpolated,
#' so every frame is itself an exact mosaic: tiles stay nested, residual
#' shading and the axis labels change with the cells, and jittered points
#' (`geom_mosaic(jitter = TRUE)`, [geom_mosaic_jitter()]) stay in place, only
#' appearing or disappearing as the counts change.
#'
#' @param plot A ggplot with mosaic layers ([geom_mosaic()],
#'   [geom_mosaic_jitter()], [geom_mosaic_text()]), drawn from the plot's own
#'   data. Layers with their own `data` are not supported.
#' @param by The variable whose levels are the states: a column of the plot's
#'   data, unquoted (`by = Dept`) or as a string. It should not also be a
#'   mosaic variable.
#' @param states The levels of `by` to show, in the order shown. The default
#'   is all levels, in level order. Moves go between consecutive states, so
#'   leaving some out glides over them.
#' @param file The file to write: a name ending in `.gif` (needs the gifski
#'   package) or `.mp4` (needs the av package). `NULL` (the default) returns
#'   the frames instead, as a list of ggplots: printed in turn, for example in
#'   a knitr chunk with `fig.show = "animate"`, they give the animation.
#' @param fps Frames per second.
#' @param pause,move Timing in seconds: each state is held for `pause` (three
#'   times as long for the first and the last), and each move from one state
#'   to the next takes `move`.
#' @param ease If `TRUE` (the default), each move starts and ends slowly
#'   (smoothstep easing); `FALSE` moves at constant speed.
#' @param label The subtitle of each frame. `NULL` (the default) gives the
#'   state, e.g. "Dept: A", and the move, "Dept: A → B"; `FALSE` gives
#'   none (the plot's own subtitle is kept). Or a function of `from`, `to`
#'   (the two states, as character) and `t` (the fraction of the move, 0 when
#'   holding a state) returning the subtitle.
#' @param width,height,res Frame size in inches, and resolution in pixels per
#'   inch, for `file`.
#' @param progress Show a progress bar while drawing the frames for `file`?
#'
#' @details
#' The frequencies are taken from the plot's data and its `weight` mapping
#' (each row counts once without one), summed over the mosaic variables and
#' `by`. Between states `a` and `b`, a fraction `t` of the way, each cell has
#' frequency \eqn{(1 - t) n_a + t n_b}. Cells that are empty in one state
#' are kept, with frequency 0, so the cells are the same in every frame.
#'
#' A model in `expected` (a formula or shortcut) is fitted to each frame's
#' frequencies. A table of expected frequencies with a dimension named like
#' `by` is interpolated the same way (only its slice for the frame is used),
#' so a sequence of fitted tables, such as the steps of [ipf_steps()], can be
#' animated with the observed data repeated for each step. A table without a
#' `by` dimension is used as it is in every frame.
#'
#' Mosaic variables should be columns or simple functions of columns (such as
#' `factor(cyl)`) that give the same categories from the summed frequencies.
#' With residual shading and no fill scale of the plot's own, a residual
#' scale with fixed limits and breaks (`-4` to `4`) is added, so the legend
#' does not change from frame to frame.
#'
#' The same states can be shown side by side with `facet_wrap(~ by)`.
#'
#' @return With `file`, the file name, invisibly; otherwise the list of
#'   frames.
#' @seealso [geom_mosaic()], [ipf_gif()] for the animation of iterative
#'   proportional fitting.
#' @export
#' @examples
#' ucb <- as.data.frame(UCBAdmissions)
#' p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
#'   geom_mosaic(expected = "independence", area = "expected",
#'               jitter = TRUE, seed = 1) +
#'   theme_mosaic()
#'
#' # the frames: one plot per frame
#' frames <- mosaic_animate(p, by = Dept, fps = 4)
#' length(frames)
#' frames[[1]]                   # Dept A
#' frames[[length(frames) %/% 2]] # on the way
#'
#' \donttest{
#' if (requireNamespace("gifski", quietly = TRUE)) {
#'   gif <- mosaic_animate(p, by = Dept, file = tempfile(fileext = ".gif"))
#' }
#' }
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
    stop("Layers with their own `data` are not supported by mosaic_animate().",
         call. = FALSE)
  }
  if (!is.null(file) && (!is.character(file) || length(file) != 1L)) {
    stop("`file` must be a single file name, or NULL.", call. = FALSE)
  }

  # The table: the weight summed over the mosaic variables and `by`, with all
  # combinations, so cells empty in one state are present (0) in every frame
  mappings <- c(list(plot$mapping), lapply(plot$layers, function(l) l$mapping))
  weight <- NULL
  for (m in mappings) if (!is.null(m$weight)) weight <- m$weight
  vars <- unique(unlist(lapply(mappings, function(m) {
    unlist(lapply(m[setdiff(names(m), "weight")],
                  function(e) all.vars(rlang::quo_get_expr(e))))
  })))
  vars <- setdiff(intersect(vars, names(data)), by)
  w <- if (is.null(weight)) rep(1, nrow(data)) else rlang::eval_tidy(weight, data)
  tab <- tapply(w, data[c(vars, by)], sum, default = 0)
  tab[is.na(tab)] <- 0  # factor levels keep their order in tapply()
  all_states <- dimnames(tab)[[by]]
  states <- if (is.null(states)) all_states else as.character(states)
  bad <- setdiff(states, all_states)
  if (length(bad)) {
    stop("Not levels of `", by, "`: ", paste(bad, collapse = ", "), call. = FALSE)
  }

  # Weights now come from the interpolated table, in the column `.weight`.
  # Layers are reference objects (environments): change copies, not the
  # caller's plot.
  plot$mapping$weight <- rlang::new_quosure(rlang::sym(".weight"), emptyenv())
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
      if (t == 0) paste0(by, ": ", from) else paste0(by, ": ", from, " \u2192 ", to)
    }
  } else if (isFALSE(label)) {
    label <- NULL
  } else if (!is.function(label)) {
    stop("`label` must be NULL, FALSE or a function(from, to, t).", call. = FALSE)
  }

  frame <- function(from, to, t) {
    tt <- if (ease) t * t * (3 - 2 * t) else t
    p <- plot
    p$data <- animate_frame_data(tab, by, from, to, tt)
    # tables of expected frequencies with a `by` dimension: the frame's slice
    for (i in seq_along(p$layers)) {
      if (animate_has_dim(p$layers[[i]]$stat_params$expected, by)) {
        layer <- copy_layer(p$layers[[i]])
        layer$stat_params$expected <-
          animate_slice(layer$stat_params$expected, by, from, to, tt)
        p$layers[[i]] <- layer
      }
    }
    if (animate_has_dim(p$ggmosaic2_settings$expected, by)) {
      p$ggmosaic2_settings$expected <-
        animate_slice(p$ggmosaic2_settings$expected, by, from, to, tt)
    }
    if (is.function(label)) p <- p + labs(subtitle = label(from, to, t))
    p
  }

  sched <- animate_schedule(states, fps, pause, move)
  if (is.null(file)) {
    frames <- vector("list", nrow(sched))
    for (i in seq_len(nrow(sched))) {
      frames[[i]] <- if (i > 1 && animate_same_frame(sched, i)) {
        frames[[i - 1]]
      } else {
        frame(sched$from[i], sched$to[i], sched$t[i])
      }
    }
    return(frames)
  }
  animate_render(sched, frame, file, fps, width, height, res, progress)
}

# A copy of a layer that can be changed without changing the original.
# Layers are environments (ggproto objects), so they must be copied, not
# modified. A sibling with the same fields (env_clone) has no link to the
# original. Fields are copied shallowly: replace them, do not modify
# environments they hold.
#
# Not ggproto(NULL, p$layers[[i]]): ggproto() keeps its parent as the
# *expression* `p$layers[[i]]` and re-evaluates it in the caller's frame on
# every inherited field lookup. After `p$layers[[i]] <- <the child>` that
# expression gives the child itself, so the child is its own parent and the
# first lookup that climbs the chain (ggplot2's `layer$constructor`) recurses
# until "node stack overflow". This happens with any ggplot2 layer.
copy_layer <- function(layer) {
  new <- rlang::env_clone(layer)
  class(new) <- class(layer)
  new
}

# The table `tab` at the slice for state `s` of dimension `by`, keeping all
# dimensions
animate_pick <- function(tab, by, s) {
  k <- match(by, names(dimnames(tab)))
  idx <- rep(list(TRUE), length(dim(tab)))
  idx[[k]] <- s
  do.call(`[`, c(list(tab), idx, drop = FALSE))
}

# Data for one frame: the table a fraction t of the way from state `from` to
# state `to`, in frequency form with the weight in `.weight`, and `by` set to
# the nearer state (so mappings that use it still work)
animate_frame_data <- function(tab, by, from, to, t) {
  w <- (1 - t) * animate_pick(tab, by, from) + t * animate_pick(tab, by, to)
  d <- as.data.frame(as.table(w), stringsAsFactors = TRUE,
                     responseName = ".weight")
  d[[by]] <- factor(if (t < 0.5) from else to, levels = dimnames(tab)[[by]])
  d
}

animate_has_dim <- function(x, by) {
  (is.table(x) || is.array(x)) && by %in% names(dimnames(x))
}

# A table of expected frequencies between states, without its `by` dimension
animate_slice <- function(x, by, from, to, t) {
  x <- as.table(x)
  y <- (1 - t) * animate_pick(x, by, from) + t * animate_pick(x, by, to)
  margin.table(y, setdiff(seq_along(dim(x)), match(by, names(dimnames(x)))))
}

# Is row i of the schedule the same frame as row i - 1 (a pause)?
animate_same_frame <- function(sched, i) {
  sched$from[i] == sched$from[i - 1] && sched$to[i] == sched$to[i - 1] &&
    sched$t[i] == sched$t[i - 1]
}

# Frame schedule: hold each state for `pause` seconds (3x for the first and
# last), then move to the next in `move` seconds
animate_schedule <- function(states, fps, pause, move) {
  n <- length(states)
  rows <- list()
  for (i in seq_len(n)) {
    h <- max(1L, round(fps * pause * if (i == 1 || i == n) 3 else 1))
    rows[[length(rows) + 1L]] <- data.frame(from = states[i], to = states[i],
                                            t = rep(0, h))
    if (i < n) {
      nt <- max(1L, round(fps * move))
      rows[[length(rows) + 1L]] <- data.frame(from = states[i], to = states[i + 1],
                                              t = seq_len(nt) / (nt + 1))
    }
  }
  do.call(rbind, rows)
}

# Draw the frames to PNG files and assemble them into a GIF or MP4
animate_render <- function(sched, frame, file, fps, width, height, res, progress) {
  ext <- tolower(sub("^.*[.]", "", basename(file)))
  if (identical(ext, "gif")) {
    rlang::check_installed("gifski", reason = "to write an animated GIF.")
  } else if (identical(ext, "mp4")) {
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
    if (i > 1 && animate_same_frame(sched, i)) {
      file.copy(files[i - 1], files[i])
    } else {
      device(files[i])
      tryCatch(print(frame(sched$from[i], sched$to[i], sched$t[i])),
               finally = grDevices::dev.off())
    }
    if (progress) utils::setTxtProgressBar(bar, i)
  }
  if (progress) close(bar)
  if (identical(ext, "gif")) {
    gifski::gifski(files, file, width = round(width * res),
                   height = round(height * res), delay = 1 / fps, progress = FALSE)
  } else {
    av::av_encode_video(files, file, framerate = fps, verbose = FALSE)
  }
  invisible(file)
}
