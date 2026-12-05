# Pre-render the IPF animation used in vignettes/pressure-model.Rmd.
# Run from the package root after installing ggmosaic2:
#   Rscript dev/make-ipf-gif.R
source("dev/ipf.R")
source("dev/ipf-animate.R")
# Short Sex labels, as in the vignette
HEC <- HairEyeColor
dimnames(HEC)$Sex <- c("M", "F")
steps <- ipf_steps(HEC, ~ (Hair + Eye + Sex)^2)
ipf_gif(steps, aes(x = product(Sex, Hair, Eye)), "vignettes/fig/ipf-hec.gif",
        width = 6.5, height = 5.5, res = 80, jitter_size = 1)
cat("vignettes/fig/ipf-hec.gif:", round(file.size("vignettes/fig/ipf-hec.gif") / 1e6, 2), "MB\n")
