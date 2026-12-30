# Marimekko-style mosaic: marimekko vs ggmosaic2, as each package is now.
#
# Original: Andriambelo Rajo, TidyTuesday 2026 week 52
#   https://github.com/rajodm/TidyTuesday/blob/main/2026/w52/tt2026_w52-oa_status.R
# Both plots share the same data, font, colors and theme, so the differences
# come from the packages. Open Sans replaces the original fonts (Atkinson
# Hyperlegible Next, Inter).
#
# Run from the package root; writes the PNG files to dev/marimekko/.

library(ggplot2)
library(marquee)
pkgload::load_all(".", quiet = TRUE)   # ggmosaic2, development version

out <- "dev/marimekko"
font <- "Open Sans"

# Data ---------------------------------------------------------------------

oecd <- read.csv(paste0(
  "https://raw.githubusercontent.com/rfordatascience/tidytuesday/main/",
  "data/2026/2026-12-29/oecd.csv"))

oa <- aggregate(n_dois ~ oa_status + oecd_major, oecd, sum) |>
  transform(
    field  = stringr::str_wrap(stringr::str_to_sentence(oecd_major), 16),
    status = stringr::str_to_title(stringr::word(oa_status))
  )

# Shared look --------------------------------------------------------------

ink <- "#1a1a1a"
paper <- "#fafaf8"
pal <- c(Diamond = "#04A3BD", Gold = "#F0BE3D", Hybrid = "#931E18")

key_style <- classic_style()
for (k in names(pal)) {
  key_style <- modify_style(
    key_style, tolower(k), weight = "bold", background = pal[[k]],
    color = if (k == "Hybrid") paper else ink, size = relative(1.1),
    padding = trbl(0, em(0.15)))
}

subtitle <- "Open access (OA) research is free to read online and can be reused with few restrictions.

{.diamond Diamond}: OA journal, no author fee (APC).\\
\\
{.gold Gold}: OA journal, APC charged.\\
\\
{.hybrid Hybrid}: subscription journal, APC to make an article OA."

caption <- "**Source**: Butler, L.-A. et al. (2022). https://doi.org/10.5281/zenodo.7086420\\
**TidyTuesday**: 2026 Week 52 | **Original design**: Andriambelo Rajo"

look <- list(
  scale_fill_manual(values = pal, guide = "none"),
  labs(title = "**Open Access Model Choices Differ Across OECD Fields of Science**",
       subtitle = subtitle, caption = caption),
  theme_minimal(base_family = font, base_size = 13, ink = ink, paper = paper),
  theme(
    axis.title = element_blank(),
    axis.text.x = element_blank(),
    axis.text.y = element_text(hjust = 0, size = rel(1.05), colour = "grey30"),
    panel.grid = element_blank(),
    plot.title.position = "plot",
    plot.caption.position = "plot",
    plot.title = element_marquee(size = rel(1.6), width = 0.98),
    plot.subtitle = element_marquee(size = rel(1.05), width = 0.98,
                                    colour = "grey30", style = key_style,
                                    margin = margin(b = 30)),
    plot.caption = element_marquee(hjust = 0, size = rel(0.85), width = 1,
                                   colour = "grey55"),
    plot.margin = margin(10, 25, 10, 25))
)

# marimekko ----------------------------------------------------------------

f <- ~ field | status
tiles_mk <- marimekko::fortify_marimekko(
  oa, formula = f, weight = n_dois, gap_y = 0.007, gap_x = 0.007 / 0.618)

p_mk <- ggplot(oa) +
  marimekko::geom_marimekko(
    aes(fill = status, weight = n_dois), formula = f,
    gap_y = 0.007, gap_x = 0.007 / 0.618) +
  ggfittext::geom_fit_text(
    data = tiles_mk, family = font, min.size = 10, size = 12,
    aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax,
        label = scales::percent(.proportion, 0.1),
        colour = ifelse(status == "Hybrid", paper, ink))) +
  scale_colour_identity() +
  coord_flip() +
  look

# ggmosaic2, its own layers only -------------------------------------------

base_gm <- ggplot(oa, aes(x = product(status, field), weight = n_dois,
                          fill = status)) +
  mosaic_settings(divider = mosaic("v"), offset = 0.007) +
  geom_mosaic(alpha = 0.9) +
  scale_x_productlist(expand = expansion(mult = 0.01)) +
  scale_y_productlist(expand = expansion(mult = 0.01)) +
  look

p_gm <- base_gm +
  geom_mosaic_text(
    aes(label = after_stat(ifelse(
      xmax - xmin > 0.09 & ymax - ymin > 0.03,    # hide labels that don't fit
      scales::percent(.proportion, 0.1), ""))),
    family = font, size = 12 / .pt)

# ggmosaic2 + ggfittext: labels fitted to the tiles, as in the original ------

tiles_gm <- mosaic_tiles(base_gm)

p_gm_fit <- base_gm +
  ggfittext::geom_fit_text(
    data = tiles_gm, family = font, min.size = 10, size = 12,
    inherit.aes = FALSE,
    aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax,
        label = scales::percent(.proportion, 0.1),
        colour = ifelse(status == "Hybrid", paper, ink))) +
  scale_colour_identity()

# Do the tiles agree? (marimekko's x and y are swapped by coord_flip()) ------

m <- merge(
  tiles_mk[c("field", "status", "xmin", "xmax", "ymin", "ymax", ".proportion")],
  setNames(tiles_gm[c("field", "status", "ymin", "ymax", "xmin", "xmax", ".proportion")],
           c("field", "status", "f0", "f1", "s0", "s1", "prop")))
stopifnot(nrow(m) == 18, all.equal(m$.proportion, m$prop))
cat("Largest difference in a tile edge:",
    signif(with(m, max(abs(c(xmin - f0, xmax - f1, ymin - s0, ymax - s1)))), 2),
    "\n")

# Save ---------------------------------------------------------------------

save <- function(p, name) {
  path <- file.path(out, name)
  ggsave(path, p, width = 21, height = 25, units = "cm", dpi = 150,
         device = ragg::agg_png)
  magick::image_read(path)
}
panel <- function(img, title) {
  magick::image_extent(img, paste0(magick::image_info(img)$width, "x",
                                   magick::image_info(img)$height + 90),
                       gravity = "south", color = "white") |>
    magick::image_annotate(title, gravity = "north", location = "+0+18",
                           size = 46, font = font, weight = 700)
}
img <- list(save(p_mk, "oa-marimekko.png"), save(p_gm, "oa-ggmosaic2.png"),
            save(p_gm_fit, "oa-ggmosaic2-fit.png"))
gap <- magick::image_blank(30, 10, "white")
magick::image_append(c(panel(img[[1]], "marimekko + ggfittext"), gap,
                       panel(img[[2]], "ggmosaic2 only"), gap,
                       panel(img[[3]], "ggmosaic2 + ggfittext"))) |>
  magick::image_write(file.path(out, "oa-comparison.png"))
