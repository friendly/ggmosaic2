# Pre-render the IPF animation used in vignettes/pressure-model.Rmd.
# Run from the package root after installing ggmosaic2 (needs gifski):
#   Rscript dev/make-ipf-gif.R
library(ggmosaic2)
# Short Sex labels, as in the vignette
HEC <- HairEyeColor
dimnames(HEC)$Sex <- c("M", "F")
steps <- ipf_steps(HEC, ~ (Hair + Eye + Sex)^2)
ipf_gif(steps, "vignettes/fig/ipf-hec.gif", aes(x = product(Sex, Hair, Eye)),
        width = 6.5, height = 5.5, res = 80, jitter_size = 1)
cat("vignettes/fig/ipf-hec.gif:", round(file.size("vignettes/fig/ipf-hec.gif") / 1e6, 2), "MB\n")
