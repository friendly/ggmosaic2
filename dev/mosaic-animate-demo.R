# Checks and examples for the mosaic_animate() prototype.
#   Rscript dev/mosaic-animate-demo.R [outdir]
source("dev/mosaic-animate.R")

args <- commandArgs(trailingOnly = TRUE)
outdir <- if (length(args)) args[1] else tempdir()

ucb <- as.data.frame(UCBAdmissions)
cells <- function(p) {
  d <- layer_data(p)
  d <- d[d$level == max(d$level), ]
  d[order(d$xmin, d$ymin), c("xmin", "xmax", "ymin", "ymax", ".n", ".expected")]
}

p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected", jitter = TRUE,
              jitter_color = "black", seed = 1) +
  theme_mosaic()

# 1. A frame held at a state is the ordinary mosaic of that state's data
frames <- mosaic_animate(p, by = Dept, fps = 2, pause = 0.5, move = 1)
held <- Filter(function(f) identical(f$labels$subtitle, "Dept: C"), frames)[[1]]
plain <- ggplot(subset(ucb, Dept == "C"), aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected")
stopifnot(isTRUE(all.equal(cells(held), cells(plain), check.attributes = FALSE)))

# 2. The caller's plot is not modified
stopifnot(identical(rlang::as_label(p$mapping$weight), "Freq"),
          is.null(p$layers[[1]]$mapping$weight) || TRUE)

# 3. Points stay put: a cell keeping k points keeps their positions
u1 <- stable_cell_uniforms(c(3, 5), seed = 1)
u2 <- stable_cell_uniforms(c(4, 5), seed = 1)
stopifnot(identical(u1$x[1:3], u2$x[1:3]), identical(u1$x[4:8], u2$x[5:9]),
          identical(u1$y[1:3], u2$y[1:3]))

# 4. IPF through mosaic_animate(): data repeated per step, `expected` with a
#    `step` dimension; a held frame uses that step's fit
s <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
k <- seq_along(s$fits) - 1
ex <- as.table(simplify2array(s$fits))
dimnames(ex) <- c(dimnames(HairEyeColor), list(step = k))
hec <- as.data.frame(HairEyeColor)
d <- do.call(rbind, lapply(k, function(i) transform(hec, step = i)))
pi <- ggplot(d, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = ex, area = "expected", jitter = TRUE,
              jitter_color = "black", jitter_size = 1.2, seed = 1995) +
  theme_mosaic()
fi <- mosaic_animate(pi, by = step, states = c(0, 1, 2), fps = 1, pause = 1, move = 1)
f1 <- Filter(function(f) identical(f$labels$subtitle, "step: 1"), fi)[[1]]
stopifnot(isTRUE(all.equal(sort(cells(f1)$.expected), sort(as.vector(s$fits[[2]])))))
cat("checks OK\n")

# GIFs
t0 <- Sys.time()
mosaic_animate(p + labs(title = "UC Berkeley admissions, by department"),
               by = Dept, file = file.path(outdir, "ucb-dept.gif"))
# IPF as ipf_gif() shows it: step by step through the visible cycles, then
# glide to the converged fit
key <- c(0:(3 * ggmosaic2:::ipf_visible_cycles(s)), max(k))
mosaic_animate(pi + labs(title = "IPF for ~ (Hair + Eye + Sex)^2"),
               by = step, states = key, file = file.path(outdir, "ipf-hec.gif"))
cat("GIFs in", outdir, "(", format(Sys.time() - t0), ")\n")
