# Compare alternatives for the default colors of scale_fill_residual().
# The plan is in dev/residual-colors.md. Nothing here changes the package.
# Kept for reference: the pages were drawn before D8 became the default (commit
# eb633bf), and the script replaces the palette of the scale as it was then.
#
# Writes to dev/residual-colors/:
#   swatches.png, model-*.png (one model, all alternatives),
#   alt-*.png (one alternative, all models), vision.png, text.png,
#   residual-colors.pdf (all of these pages) and delta-e.csv

library(ggplot2)
library(ggmosaic2)
library(patchwork)

out <- here::here("dev", "residual-colors")

# ---- alternatives -----------------------------------------------------------

# Each alternative is a list: lim = largest |residual| with its own color (NULL: from the
# data), and col(r) = fill for residuals r. The scale is scale_fill_residual() with
# its palette replaced, so the legend is the real one.

red  <- "#B2182B"
blue <- "#2166AC"

# colors at given |residual| anchors, interpolated in Lab
anchored <- function(at, neg, pos) {
  lim <- max(at)
  pal <- scales::pal_gradient_n(c(rev(neg), "white", pos),
                                values = scales::rescale(c(-rev(at), 0, at)))
  function(r) pal((scales::squish(r, c(-lim, lim)) + lim) / (2 * lim))
}
curved <- function(p) {
  f <- anchored(4, red, blue)
  function(r) {
    r <- scales::squish(r, c(-4, 4))
    f(sign(r) * 4 * abs(r / 4)^p)
  }
}
stepped <- function(r) {
  # cuts are on |r|, so that -2 and +2, -4 and +4 are treated alike (the small
  # tolerance is for rounding when the scale rescales r)
  k <- findInterval(abs(r) + 1e-8, c(2, 4)) + 1
  ifelse(r < 0, c("white", "#F0B4A8", red)[k], c("white", "#ABC8E4", blue)[k])
}

pale_red  <- c("#FCF0ED", "#F0B4A8")     # at 1 and 2
pale_blue <- c("#EEF3FA", "#ABC8E4")

alts <- list(
  "0"  = list(label = "0  Current default",           lim = NULL, col = NULL),
  "A"  = list(label = "A  Current colors, limits 4",  lim = 4, col = anchored(4, "darkred", "darkblue")),
  "B"  = list(label = "B  Lighter, balanced ends",    lim = 4, col = anchored(4, red, blue)),
  "C1" = list(label = "C1  B + curve, p = 1.5",       lim = 4, col = curved(1.5)),
  "C2" = list(label = "C2  B + curve, p = 2",         lim = 4, col = curved(2)),
  "D"  = list(label = "D  Anchors at 1, 2, 4",        lim = 4,
              col = anchored(c(1, 2, 4), c(pale_red, red), c(pale_blue, blue))),
  "D8" = list(label = "D8  Anchors at 1, 2, 4, 8",    lim = 8,
              col = anchored(c(1, 2, 4, 8), c(pale_red, red, "#67001F"),
                             c(pale_blue, blue, "#053061"))),
  "E"  = list(label = "E  Steps at 2, 4",             lim = 4, col = stepped)
)

alt_scale <- function(alt, transform = identity) {
  if (is.null(alt$lim)) {
    s <- scale_fill_residual()
    old <- s$palette
    s$palette <- function(x) transform(old(x))
    return(s)
  }
  lim <- alt$lim
  s <- scale_fill_residual(limits = c(-lim, lim))
  s$palette <- function(x) transform(alt$col((x - 0.5) * 2 * lim))
  s
}

# ---- models -----------------------------------------------------------------

as_freq <- function(tab) as.data.frame(tab, responseName = "Freq")
hec <- HairEyeColor
dimnames(hec)$Sex <- c("M", "F")
ucb <- UCBAdmissions
dimnames(ucb)$Admit <- c("Adm", "Rej")
dimnames(ucb)$Gender <- c("M", "F")
titanic3 <- margin.table(Titanic, c(1, 2, 4))
dimnames(titanic3)$Sex <- c("M", "F")

models <- list(
  "hair-eye"        = list("Hair, Eye: independence", margin.table(hec, 1:2),
                           aes(product(Hair, Eye), weight = Freq), ~ Hair + Eye),
  "hec-mutual"      = list("HairEyeColor: mutual independence", hec,
                           aes(product(Sex, Hair, Eye), weight = Freq), ~ Hair + Eye + Sex),
  "hec-joint"       = list("HairEyeColor: [Hair Eye][Sex]", hec,
                           aes(product(Sex, Hair, Eye), weight = Freq), ~ Hair * Eye + Sex),
  "titanic-indep"   = list("Titanic Class, Sex: independence", margin.table(titanic3, 1:2),
                           aes(product(Sex, Class), weight = Freq), ~ Class + Sex),
  "titanic-joint"   = list("Titanic: [Class Sex][Survived]", titanic3,
                           aes(product(Survived, Sex, Class), weight = Freq), ~ Class * Sex + Survived),
  "ucb-joint"       = list("UCB: [Dept Gender][Admit]", ucb,
                           aes(product(Admit, Gender, Dept), weight = Freq), ~ Dept * Gender + Admit),
  "ucb-conditional" = list("UCB: [Dept Gender][Dept Admit]", ucb,
                           aes(product(Admit, Gender, Dept), weight = Freq), ~ Dept * Gender + Dept * Admit)
)

panel <- function(model, alt, title, transform = identity, text = FALSE) {
  p <- ggplot(as_freq(model[[2]]), model[[3]]) +
    mosaic_settings(expected = model[[4]]) +
    geom_mosaic()
  if (text) p <- p + geom_mosaic_text(display_values = "residual", format_digits = 1, size = 3)
  p + alt_scale(alt, transform) +
    labs(title = title, x = NULL, y = NULL) +
    theme_mosaic(base_size = 9) +
    theme(legend.title = element_blank(), plot.title = element_text(size = 11, face = "bold"),
          axis.text = element_text(size = 6))
}

page <- function(plots, title, ncol = 4) {
  wrap_plots(plots, ncol = ncol) + plot_annotation(
    title = title, theme = theme(plot.title = element_text(size = 16, face = "bold")))
}

# ---- pages ------------------------------------------------------------------

pages <- list()

# swatches: fill by residual
r <- c(-12, -8, -6, -4, -3, -2, -1, -0.5, 0, 0.5, 1, 2, 3, 4, 6, 8, 12)
current <- function(M) {
  f <- anchored(4, "darkred", "darkblue")
  function(r) f(scales::squish(r, c(-M, M)) * 4 / M)
}
cols <- c(list("0  Current, largest = 12" = current(12)),
          setNames(lapply(alts[-1], `[[`, "col"), vapply(alts[-1], `[[`, "", "label")))
sw <- do.call(rbind, lapply(names(cols), function(n) {
  data.frame(alt = n, r = factor(r), fill = cols[[n]](r))
}))
sw$alt <- factor(sw$alt, levels = rev(names(cols)))
pages[["swatches"]] <- ggplot(sw, aes(r, alt, fill = fill)) +
  geom_tile(color = "grey80", height = 0.8) + scale_fill_identity() +
  labs(x = "Residual", y = NULL, title = "Fill for a given residual, by alternative") +
  theme_minimal(base_size = 15) + theme(panel.grid = element_blank())

for (m in names(models)) {
  pages[[paste0("model-", m)]] <- page(
    lapply(alts, function(a) panel(models[[m]], a, a$label)), models[[m]][[1]])
}
for (a in names(alts)) {
  pages[[paste0("alt-", a)]] <- page(
    lapply(models, function(m) panel(m, alts[[a]], m[[1]])), alts[[a]]$label)
}

# color-vision deficiency and grayscale
views <- list("Normal" = identity, "Deuteranopia" = colorspace::deutan,
              "Protanopia" = colorspace::protan, "Grayscale" = colorspace::desaturate)
pages[["vision"]] <- page(
  unlist(lapply(c("A", "D", "E"), function(a) lapply(names(views), function(v) {
    panel(models[["hair-eye"]], alts[[a]], paste0(a, ": ", v), views[[v]])
  })), recursive = FALSE), "Color-vision deficiency and grayscale")

pages[["text"]] <- page(
  lapply(alts, function(a) panel(models[["hair-eye"]], a, a$label, text = TRUE)),
  "With residuals as cell labels")

size <- function(n) if (n == "swatches") c(12, 6) else if (n == "vision") c(17, 12) else c(17, 8.5)
for (n in names(pages)) {
  ggsave(file.path(out, paste0(n, ".png")), pages[[n]], width = size(n)[1], height = size(n)[2],
         dpi = 110, bg = "white")
}
grDevices::cairo_pdf(file.path(out, "residual-colors.pdf"), width = 17, height = 10, onefile = TRUE)
for (p in pages) print(p)
invisible(dev.off())

# ---- Delta E (CIE76) --------------------------------------------------------

de <- function(a, b) {
  round(sqrt(sum((farver::decode_colour(a, to = "lab") - farver::decode_colour(b, to = "lab"))^2)))
}
steps <- list(c(0, 1), c(1, 2), c(2, 3), c(3, 4), c(4, 8), c(0, 4))
tab <- do.call(rbind, lapply(names(cols), function(n) {
  do.call(rbind, lapply(c(negative = -1, positive = 1), function(s) {
    d <- vapply(steps, function(x) de(cols[[n]](s * x[1]), cols[[n]](s * x[2])), 0)
    data.frame(alt = n, side = if (s < 0) "red" else "blue",
               setNames(as.list(d), vapply(steps, paste, "", collapse = "-")), check.names = FALSE)
  }))
}))
write.csv(tab, file.path(out, "delta-e.csv"), row.names = FALSE)
print(tab, row.names = FALSE)
