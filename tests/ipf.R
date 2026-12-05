library(ggmosaic2)

# ipf_steps() reaches the same fit as loglin()/loglm(), with the same margins
# (loglm order) and number of cycles
models <- list(~ Hair + Eye + Sex, ~ Hair * Eye + Sex, ~ Hair * Sex + Eye * Sex,
               ~ (Hair + Eye + Sex)^2, ~ (1 + 2 + 3)^2, ~ Hair * Eye * Sex)
for (m in models) {
  s <- ipf_steps(HairEyeColor, m)
  ref <- MASS::loglm(m, HairEyeColor, fitted = TRUE)
  final <- s$fits[[length(s$fits)]]
  stopifnot(
    inherits(s, "ipf_steps"), s$converged,
    max(abs(final - fitted(ref))) < 1e-8,
    abs(s$steps$G2[nrow(s$steps)] - ref$lrt) < 1e-8,
    nrow(s$steps) == 1 + s$cycles * length(s$margins),
    length(s$fits) == nrow(s$steps)
  )
}

s <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
stopifnot(
  identical(s$margins, list(c("Hair", "Eye"), c("Hair", "Sex"), c("Eye", "Sex"))),
  identical(s$steps$margin[2:4], c("Hair:Eye", "Hair:Sex", "Eye:Sex")),
  # step 0: all cells equal, same total
  all(s$fits[[1]] == sum(HairEyeColor) / 32),
  # after step 1 the Hair x Eye margin is fitted exactly
  max(abs(margin.table(s$fits[[2]], 1:2) - margin.table(HairEyeColor, 1:2))) < 1e-8,
  # G2 never increases
  all(diff(s$steps$G2) <= 1e-8),
  ggmosaic2:::ipf_visible_cycles(s) == 2L,
  # fits keep the table's dimnames, so geom_mosaic(expected = ) can use them
  identical(dimnames(s$fits[[5]]), dimnames(HairEyeColor))
)

# margins as a list, as for loglin(); names or numbers
s2 <- ipf_steps(HairEyeColor, list(c("Hair", "Eye"), c(1, 3), c(2, 3)))
stopifnot(isTRUE(all.equal(s2$fits[[length(s2$fits)]], s$fits[[length(s$fits)]])))

# equal-probability model: start only
s0 <- ipf_steps(HairEyeColor, list())
stopifnot(nrow(s0$steps) == 1, s0$converged)

# errors
stopifnot(inherits(try(ipf_steps(HairEyeColor, ~ Hair + Colour), silent = TRUE), "try-error"),
          inherits(try(ipf_steps(unname(matrix(1:4, 2)), ~ 1 + 2), silent = TRUE), "try-error"))

# a step drawn with geom_mosaic(): tile areas follow the step's fit
hec <- as.data.frame(HairEyeColor)
d <- layer_data(ggplot(hec, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
                  geom_mosaic(expected = s$fits[[2]], area = "expected"))
stopifnot(isTRUE(all.equal(sum(d$.expected), sum(HairEyeColor))),
          isTRUE(all.equal(sort(d$.expected), sort(as.vector(s$fits[[2]])))))

# a zero margin: cells fitted as 0 add nothing to X2 (no 0/0), and the fit
# still matches loglm(). (loglm()'s own Pearson statistic is NaN here, so
# compare with X2 summed over the cells it fits as nonzero.)
tz <- HairEyeColor; tz["Red", , ] <- 0
sz <- ipf_steps(tz, ~ Hair * Eye + Sex)
refz <- MASS::loglm(~ Hair * Eye + Sex, tz, fitted = TRUE)
fz <- fitted(refz)
stopifnot(
  all(is.finite(sz$steps$X2)), all(is.finite(sz$steps$G2)),
  max(abs(sz$fits[[length(sz$fits)]] - fz)) < 1e-8,
  abs(sz$steps$X2[nrow(sz$steps)] - sum(((tz - fz)^2 / fz)[fz > 0])) < 1e-8,
  abs(sz$steps$G2[nrow(sz$steps)] - refz$lrt) < 1e-8
)

# data frames and two-sided formulas give the same fit as the table
ref <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
same_fit <- function(s) {
  isTRUE(all.equal(s$fits[[length(s$fits)]], ref$fits[[length(ref$fits)]])) &&
    identical(s$steps$margin, ref$steps$margin)
}
hec <- as.data.frame(HairEyeColor)
cases <- hec[rep(seq_len(nrow(hec)), hec$Freq), c("Hair", "Eye", "Sex")]
counts <- setNames(hec, c("Hair", "Eye", "Sex", "n"))
stopifnot(
  same_fit(ipf_steps(HairEyeColor, Freq ~ (Hair + Eye + Sex)^2)),  # response ignored
  same_fit(ipf_steps(hec, ~ (Hair + Eye + Sex)^2)),                # Freq column
  same_fit(ipf_steps(hec, Freq ~ (Hair + Eye + Sex)^2)),
  same_fit(ipf_steps(hec, ~ (1 + 2 + 3)^2)),                       # positions
  same_fit(ipf_steps(counts, n ~ (Hair + Eye + Sex)^2)),           # named counts
  same_fit(ipf_steps(cases, ~ (Hair + Eye + Sex)^2)),              # case form
  same_fit(ipf_steps(hec, list(c("Hair", "Eye"), c("Hair", "Sex"), c("Eye", "Sex")))),
  identical(class(ipf_steps(hec, ~ Hair + Eye)$table), "table")
)

# errors name ipf_steps()'s own arguments
err <- function(expr) tryCatch({expr; ""}, error = conditionMessage)
stopifnot(
  grepl("`formula` refers to variable 0", err(ipf_steps(HairEyeColor, ~ 0))),
  grepl("formula = list()", err(ipf_steps(HairEyeColor, ~ 4)), fixed = TRUE),
  grepl("column of counts", err(ipf_steps(hec, Count ~ Hair + Eye)))
)

# old-style internal names lose their whole prefix
stopifnot(identical(
  ggmosaic2:::strip_mosaic_prefix(c("x__Hair", "x__fill__Hair", "x__alpha__Eye", "conds1__Sex")),
  c("Hair", "Hair", "Eye", "Sex")
))

# a zero in an observed margin gives zero fitted cells: X2 is computed over
# the cells with a positive fit (as G2 is), not NaN
t2 <- HairEyeColor
t2["Blond", , ] <- 0
sz <- ipf_steps(t2, ~ Hair + Eye + Sex)
last <- sz$fits[[length(sz$fits)]]
stopifnot(
  any(last == 0),
  all(is.finite(sz$steps$X2)), all(is.finite(sz$steps$G2)),
  isTRUE(all.equal(sz$steps$X2[nrow(sz$steps)],
                   sum((t2[last > 0] - last[last > 0])^2 / last[last > 0])))
)

# A data frame gives a table of the model's variables only, as loglm() does:
# an extra column is summed over, not made a dimension
mt <- data.frame(cyl = factor(mtcars$cyl), gear = factor(mtcars$gear),
                 am = factor(mtcars$am), mpg = mtcars$mpg)
sm <- ipf_steps(mt, ~ cyl * gear + am)
stopifnot(
  identical(names(dimnames(sm$table)), c("cyl", "gear", "am")),
  sum(sm$table) == 32,
  isTRUE(all.equal(sm$steps$G2[nrow(sm$steps)],
                   MASS::loglm(~ cyl * gear + am, xtabs(~ cyl + gear + am, mt))$lrt))
)
# `.` and variable numbers still refer to all the columns
stopifnot(length(dim(ipf_steps(mt, ~ .)$table)) == 4,
          identical(names(dimnames(ipf_steps(mt, ~ 1 + 3)$table)), c("cyl", "am")))

# ---- ipf_plot(), ipf_panels(), ipf_trace(), ipf_gif() ----------------------

s <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
last_step <- nrow(s$steps) - 1L

# the jittered points drawn by a plot (they are part of the mosaic layer)
collect_grobs <- function(grob) {
  result <- list(grob)
  for (children in list(grob$grobs, grob$children)) {
    if (!is.null(children)) {
      result <- c(result, unlist(lapply(children, collect_grobs), recursive = FALSE))
    }
  }
  result
}
ipf_points <- function(plot) {
  pts <- Filter(function(g) inherits(g, "points"), collect_grobs(ggplotGrob(plot)))
  if (length(pts)) pts[[1]] else NULL
}

# default: the converged fit, all variables, one point per observation
p <- ipf_plot(s)
b <- ggplot_build(p)
tiles <- b$data[[1]]
stopifnot(
  inherits(p, "ggplot"),
  nrow(tiles) == 32,
  isTRUE(all.equal(sum(tiles$.expected), sum(HairEyeColor))),
  # the tiles are the final fit
  isTRUE(all.equal(sort(tiles$.expected), sort(c(s$fits[[last_step + 1]])))),
  length(ipf_points(p)$x) == sum(HairEyeColor),
  grepl("^Step 15, converged", b$plot$labels$subtitle)
)

# a step, a mapping with fewer variables, layer options passed on
b1 <- ggplot_build(ipf_plot(s, step = 1, mapping = aes(x = product(Hair, Eye)),
                            jitter = FALSE))
stopifnot(nrow(b1$data[[1]]) == 16,
          is.null(ipf_points(ipf_plot(s, 1, jitter = FALSE))))

# the same jitter seed in every step, so points keep their place in a cell:
# the start and step 0 drawn twice are identical
p0 <- ipf_points(ipf_plot(s, 0))
stopifnot(identical(p0$x, ipf_points(ipf_plot(s, 0))$x),
          length(ipf_points(ipf_plot(s, 1))$x) == length(p0$x))

# interpolated frames lie between the steps
f <- ggmosaic2:::ipf_fit_between(s, 1, 2, 0.5)
stopifnot(isTRUE(all.equal(f, (s$fits[[2]] + s$fits[[3]]) / 2)))

# non-syntactic variable names work with the default mapping
H2 <- HairEyeColor
names(dimnames(H2))[1] <- "Hair Colour"
s2 <- ipf_steps(H2, ~ `Hair Colour` * Eye + Sex)
stopifnot(nrow(ggplot_build(ipf_plot(s2))$data[[1]]) == 32)

# errors that name the problem
err <- function(expr, pattern) {
  msg <- tryCatch({ force(expr); "" }, error = conditionMessage)
  if (!grepl(pattern, msg)) stop("expected error matching '", pattern,
                                 "', got: ", msg)
}
err(ipf_plot(HairEyeColor), "result of `ipf_steps")
err(ipf_plot(s, 99), "from 0 to 15")
err(ipf_plot(s, 1.5), "whole number")
err(ipf_plot(s, aes(x = product(Hair, Eye))), "did you mean `mapping")
err(ipf_plot(s, 1, aes(x = product(Hair, Colour))), "`Colour`, not in the table")
err(ipf_plot(s, 1, ~ Hair), "made with `aes")
err(ipf_plot(s, 1, expected = "independence"), "`expected` can't be given")

# the trace and the schedule
tr <- ggplot_build(ipf_trace(s))
stopifnot(nrow(tr$data[[2]]) == nrow(s$steps))
sch <- ggmosaic2:::ipf_schedule(s, fps = 8)
stopifnot(sch$from[1] == 0, sch$to[nrow(sch)] == last_step,
          all(sch$t >= 0 & sch$t < 1))
# a closed-form model ends at the end of the first cycle, without a glide
si <- ipf_steps(HairEyeColor, ~ Hair + Eye + Sex)
stopifnot(identical(ggmosaic2:::ipf_key_steps(si), 0:3))

if (requireNamespace("patchwork", quietly = TRUE)) {
  stopifnot(inherits(ipf_panels(s), "patchwork"))
}
if (requireNamespace("gifski", quietly = TRUE)) {
  gif <- tempfile(fileext = ".gif")
  out <- ipf_gif(ipf_steps(margin.table(HairEyeColor, 1:2), ~ Hair + Eye),
                 gif, fps = 2, pause = 0.5, move = 0.5, res = 30,
                 width = 3, height = 3)
  stopifnot(identical(out, gif), file.exists(gif), file.size(gif) > 0)
  unlink(gif)
}

# plot(): draws the view chosen by `type` and returns it invisibly
pdf(NULL)
pm <- plot(s)
pm1 <- plot(s, step = 1)
pt <- plot(s, type = "trace")
pv <- withVisible(plot(s))
dev.off()
stopifnot(
  inherits(pm, "ggplot"), inherits(pt, "ggplot"), !pv$visible,
  grepl("^Step 15", ggplot_build(pm)$plot$labels$subtitle),
  grepl("^Step 1,", ggplot_build(pm1)$plot$labels$subtitle),
  nrow(ggplot_build(pt)$data[[2]]) == nrow(s$steps)
)
if (requireNamespace("patchwork", quietly = TRUE)) {
  pdf(NULL); pp <- plot(s, type = "panels"); dev.off()
  stopifnot(inherits(pp, "patchwork"))
}
err(plot(s, type = "gif"), "should be one of")
