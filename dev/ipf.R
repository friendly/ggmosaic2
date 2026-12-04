# ipf_steps() is now in the package (R/ipf.R). This file makes the internal
# helpers used by dev/ipf-animate.R available when sourced.
#
#   source("dev/ipf.R"); source("dev/ipf-animate.R")

library(ggmosaic2)
ipf_fit_stats <- ggmosaic2:::ipf_fit_stats
ipf_visible_cycles <- ggmosaic2:::ipf_visible_cycles
