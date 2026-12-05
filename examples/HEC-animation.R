# IPF animations for HairEyeColor under two loglinear models
#
#   1. No three-way association: ~ (Hair + Eye + Sex)^2, i.e. margins
#      {Hair:Eye, Hair:Sex, Eye:Sex}, the model used in the pressure-model vignette.
#      No closed-form fit, so IPF takes several cycles.
#   2. Mutual independence: ~ Hair + Eye + Sex, margins {Hair, Eye, Sex}.
#      Closed-form fit, so IPF converges exactly in the first cycle (3 steps).
#
# The animation helpers (ipf_gif(), ipf_plot(), ...) are still prototypes in dev/.
# Needs gifski and ragg. Run from anywhere inside the project.

library(ggmosaic2)
library(here)

source(here("dev", "ipf.R"))
source(here("dev", "ipf-animate.R"))

# Short Sex labels, as in the vignette, so they fit in the narrow columns
HEC <- HairEyeColor
dimnames(HEC)$Sex <- c("M", "F")
mapping <- aes(x = product(Sex, Hair, Eye))

models <- list(
  "no3way"       = ~ (Hair + Eye + Sex)^2,
  "independence" = ~ Hair + Eye + Sex
)

# Same frame size and resolution as the vignette GIF (dev/make-ipf-gif.R).
# fps = 8 instead of the default 12 cuts the frames by a third; `res` also
# shrinks the file.
fps <- 8
gifs <- character()
for (nm in names(models)) {
  steps <- ipf_steps(HEC, models[[nm]])
  print(steps$steps)

  file <- here("examples", paste0("HEC-ipf-", nm, ".gif"))
  ipf_gif(steps, mapping, file, fps = fps,
          width = 6.5, height = 5.5, res = 80, jitter_size = 1)
  cat(basename(file), ":",
      nrow(ipf_schedule(steps, fps = fps)), "frames,",
      round(file.size(file) / 1e6, 2), "MB\n")
  gifs[nm] <- file
}

# Static check of the steps for one model:
# ipf_panels(ipf_steps(HEC, models$no3way), mapping)
# ipf_trace(ipf_steps(HEC, models$no3way))
