library(ggmosaic2)

ucb <- as.data.frame(UCBAdmissions)
cells <- function(p) {
  d <- layer_data(p)
  d <- d[d$level == max(d$level), ]
  keep <- intersect(c("xmin", "xmax", "ymin", "ymax", ".n", ".expected"), names(d))
  d[order(d$xmin, d$ymin), keep]
}
subtitle <- function(f) f$labels$subtitle

p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected", jitter = TRUE, seed = 1)

# frames: holds and moves, in schedule order
frames <- mosaic_animate(p, by = Dept, fps = 2, pause = 0.5, move = 1)
subs <- vapply(frames, subtitle, character(1))
stopifnot(
  identical(unique(subs[!grepl("→", subs)]), paste("Dept:", LETTERS[1:6])),
  identical(subs[1], "Dept: A"), identical(subs[length(subs)], "Dept: F"),
  any(subs == "Dept: A → B")
)

# a frame holding a state is the ordinary mosaic of that state's data
held <- frames[[match("Dept: C", subs)]]
plain <- ggplot(subset(ucb, Dept == "C"), aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected")
stopifnot(isTRUE(all.equal(cells(held), cells(plain), check.attributes = FALSE)))

# a frame between states has the interpolated frequencies (eased)
move <- frames[match("Dept: A → B", subs)]
mid <- cells(move[[1]])
a <- cells(frames[[1]])$.n
b <- cells(frames[[match("Dept: B", subs)]])$.n
stopifnot(all(pmin(a, b) - 1e-8 <= mid$.n & mid$.n <= pmax(a, b) + 1e-8))

# the caller's plot is not modified, and states, label and errors work
stopifnot(identical(rlang::as_label(p$mapping$weight), "Freq"))
two <- mosaic_animate(p, by = "Dept", states = c("F", "A"), fps = 1, pause = 1,
                      move = 1, label = function(from, to, t) sprintf("%s-%s", from, to))
stopifnot(identical(subtitle(two[[1]]), "F-F"), identical(subtitle(two[[length(two)]]), "A-A"))
none <- mosaic_animate(p + labs(subtitle = "mine"), by = Dept, fps = 1, label = FALSE)
stopifnot(identical(subtitle(none[[1]]), "mine"))
err <- function(expr) tryCatch({expr; ""}, error = conditionMessage)
stopifnot(
  grepl("column of the plot's data", err(mosaic_animate(p, by = Major))),
  grepl("Not levels of `Dept`: Z", err(mosaic_animate(p, by = Dept, states = c("A", "Z")))),
  grepl(".gif or .mp4", err(mosaic_animate(p, by = Dept, file = "x.png")))
)

# weight mapped in the layer, and no weight at all (case form)
pl <- ggplot(ucb, aes(x = product(Admit, Gender))) + geom_mosaic(aes(weight = Freq))
fl <- mosaic_animate(pl, by = Dept, fps = 1)
stopifnot(identical(cells(fl[[1]])$.n, cells(frames[[1]])$.n))
cases <- ucb[rep(seq_len(nrow(ucb)), ucb$Freq), c("Admit", "Gender", "Dept")]
fc <- mosaic_animate(ggplot(cases, aes(x = product(Admit, Gender))) + geom_mosaic(),
                     by = Dept, fps = 1)
stopifnot(identical(cells(fc[[1]])$.n, cells(frames[[1]])$.n))

# a table of expected frequencies with a `by` dimension: each held frame uses
# its own slice (here the steps of IPF, with the data repeated per step)
s <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
k <- seq_along(s$fits) - 1
ex <- as.table(simplify2array(s$fits))
dimnames(ex) <- c(dimnames(HairEyeColor), list(step = k))
hec <- as.data.frame(HairEyeColor)
d <- do.call(rbind, lapply(k, function(i) transform(hec, step = i)))
pi <- ggplot(d, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = ex, area = "expected")
fi <- mosaic_animate(pi, by = step, states = c(0, 1, 2), fps = 1, pause = 1, move = 1)
si <- vapply(fi, subtitle, character(1))
for (j in 0:2) {
  stopifnot(isTRUE(all.equal(sort(cells(fi[[match(paste("step:", j), si)]])$.expected),
                             sort(as.vector(s$fits[[j + 1]])))))
}
# the same through mosaic_settings()
ps <- ggplot(d, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
  mosaic_settings(expected = ex, area = "expected") + geom_mosaic()
fs <- mosaic_animate(ps, by = step, states = c(0, 1), fps = 1, pause = 1, move = 1)
stopifnot(isTRUE(all.equal(sort(cells(fs[[length(fs)]])$.expected),
                           sort(as.vector(s$fits[[2]])))))

# per-cell random streams: a cell's points do not depend on other cells, and
# a cell keeping k points keeps their positions
u1 <- ggmosaic2:::cell_uniforms(c(3, 5), c("a", "b"), seed = 1)
u2 <- ggmosaic2:::cell_uniforms(c(4, 5), c("a", "b"), seed = 1)
u3 <- ggmosaic2:::cell_uniforms(c(0, 5), c("a", "b"), seed = 1)
u4 <- ggmosaic2:::cell_uniforms(5, "b", seed = 1)
stopifnot(
  identical(u1$x[1:3], u2$x[1:3]), identical(u1$y[1:3], u2$y[1:3]),
  identical(u1$x[4:8], u2$x[5:9]),
  identical(u3$x, u4$x),                         # cell "a" absent: "b" unchanged
  !identical(u1$x[4:8], ggmosaic2:::cell_uniforms(5, "c", seed = 1)$x)
)
# ... in the drawn points: geom_mosaic(jitter = TRUE) and geom_mosaic_jitter()
jit <- function(data) layer_data(
  ggplot(data, aes(x = product(Admit, Gender), weight = Freq)) +
    geom_mosaic_jitter(seed = 7))
j1 <- jit(subset(ucb, Dept == "A"))
more <- subset(ucb, Dept == "A"); more$Freq[more$Admit == "Admitted" & more$Gender == "Male"] <-
  more$Freq[more$Admit == "Admitted" & more$Gender == "Male"] + 10
j2 <- jit(more)
same_cell <- function(j) j[j$label == j1$label[j1$.n == min(j1$.n)][1], c("x", "y")]
stopifnot(isTRUE(all.equal(same_cell(j1), same_cell(j2), check.attributes = FALSE)))

# files
if (requireNamespace("gifski", quietly = TRUE)) {
  gif <- tempfile(fileext = ".gif")
  small <- mosaic_animate(p, by = Dept, states = c("A", "B"), file = gif, fps = 2,
                          pause = 0.5, move = 0.5, width = 3, height = 3, res = 50,
                          progress = FALSE)
  stopifnot(identical(small, gif), file.size(gif) > 0)
}
if (requireNamespace("av", quietly = TRUE)) {
  mp4 <- tempfile(fileext = ".mp4")
  mosaic_animate(p, by = Dept, states = c("A", "B"), file = mp4, fps = 2,
                 pause = 0.5, move = 0.5, width = 3, height = 3, res = 50,
                 progress = FALSE)
  stopifnot(file.size(mp4) > 0)
}
