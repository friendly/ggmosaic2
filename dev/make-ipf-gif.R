# Pre-render the IPF animations used in vignettes/pressure-model.Rmd:
#   vignettes/fig/ipf-hec.gif              no three-way association, ~ (Hair + Eye + Sex)^2
#   vignettes/fig/ipf-hec-independence.gif mutual independence, ~ Hair + Eye + Sex
# Both are in .Rbuildignore: the pkgdown site uses the files, other builds of the
# vignette link to the copies on GitHub `master`.
# Run from the package root after installing ggmosaic2 (needs gifski):
#   Rscript dev/make-ipf-gif.R
library(ggmosaic2)
# Short Sex labels, as in the vignette
HEC <- HairEyeColor
dimnames(HEC)$Sex <- c("M", "F")

gifs <- list(
  "vignettes/fig/ipf-hec.gif"              = ~ (Hair + Eye + Sex)^2,
  "vignettes/fig/ipf-hec-independence.gif" = ~ Hair + Eye + Sex
)
for (file in names(gifs)) {
  steps <- ipf_steps(HEC, gifs[[file]])
  ipf_gif(steps, file, aes(x = product(Sex, Hair, Eye)),
          width = 6.5, height = 5.5, res = 80, jitter_size = 1)
  cat(file, ":", round(file.size(file) / 1e6, 2), "MB\n")
}
