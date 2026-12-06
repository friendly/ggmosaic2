# Examples for mosaic_animate() (in the package since 2026-12-06; the checks
# are in tests/mosaic-animate.R). Also the comparison with ipf_gif(), to
# decide whether ipf_gif() can become a wrapper around mosaic_animate().
#   Rscript dev/mosaic-animate-demo.R [outdir]
library(ggmosaic2)

args <- commandArgs(trailingOnly = TRUE)
outdir <- if (length(args)) args[1] else tempdir()

# UCB admissions, department by department
ucb <- as.data.frame(UCBAdmissions)
p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence", area = "expected", jitter = TRUE, seed = 1) +
  theme_mosaic() + labs(title = "UC Berkeley admissions, by department")
mosaic_animate(p, by = Dept, file = file.path(outdir, "ucb-dept.gif"))
mosaic_animate(p, by = Dept, file = file.path(outdir, "ucb-dept.mp4"))

# IPF as ipf_gif() shows it: the observed data repeated per step, `expected`
# a table with a `step` dimension; step by step through the visible cycles,
# then a glide to the converged fit
s <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
k <- seq_along(s$fits) - 1
ex <- as.table(simplify2array(s$fits))
dimnames(ex) <- c(dimnames(HairEyeColor), list(step = k))
hec <- as.data.frame(HairEyeColor)
d <- do.call(rbind, lapply(k, function(i) transform(hec, step = i)))
pi <- ggplot(d, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
  geom_mosaic(expected = ex, area = "expected", jitter = TRUE,
              jitter_size = 1.2, seed = 1995) +
  theme_mosaic() + labs(title = "IPF for ~ (Hair + Eye + Sex)^2")
key <- c(0:(3 * ggmosaic2:::ipf_visible_cycles(s)), max(k))
mosaic_animate(pi, by = step, states = key, file = file.path(outdir, "ipf-hec-animate.gif"))
ipf_gif(s, file.path(outdir, "ipf-hec-ipf_gif.gif"))
cat("files in", outdir, "\n")
