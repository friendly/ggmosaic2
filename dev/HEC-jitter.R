# test cases for mosaics with jittered points

library(ggmosaic2)

HEC_df <- as.data.frame(HairEyeColor)
ggplot(data = HEC_df) +
  geom_mosaic(aes(x = product(Hair, Eye),
                  weight = Freq,
                  fill = Hair),
              alpha=0.1) +

  geom_mosaic_jitter(aes(weight = Freq,
                         x = product(Hair, Eye),
                         color=Hair),
                     size=2, alpha = 0.8) +
  labs(title = "Hair and Eye Color",
       subtitle = "Observed frequency mosaic with jittered points") +
  theme_mosaic(base_size = 14) +
  theme(legend.position = "none")


# ---- Expected-area mosaics (see dev/expected-area-jitter.md) ---------------
# area = "expected" and jitter = TRUE are in the package since 0.5.1.9100

# Friendly (1995), Fig 6: cells sized by expected frequencies under
# independence; one point per observed case. Cells with more points than their
# area "should" hold are under high pressure (positive residuals).
p_exp1 <- ggplot(data = HEC_df) +
  geom_mosaic(aes(x = product(Hair, Eye), weight = Freq, fill = Hair),
              expected = "independence", area = "expected",
              alpha = 0.15, jitter = TRUE, jitter_size = 1.2, seed = 1995) +
  labs(title = "Hair and Eye Color: expected-area mosaic",
       subtitle = "Areas: independence; points: observed") +
  theme_mosaic(base_size = 14) +
  theme(legend.position = "none")
p_exp1

# Same, residual shading on the cells instead of fill = Hair
p_exp2 <- ggplot(data = HEC_df) +
  geom_mosaic(aes(x = product(Hair, Eye), weight = Freq),
              expected = "independence", area = "expected",
              jitter = TRUE, jitter_colour = "black", jitter_size = 1, seed = 1995) +
  scale_fill_residual() +
  labs(title = "Expected-area mosaic, residual shading",
       subtitle = "Positive residual = more points than the area expects") +
  theme_mosaic(base_size = 14)
p_exp2

# Two-layer form: point colour mapped to a variable. Both layers must be
# given the same expected / area.
p_exp3 <- ggplot(data = HEC_df) +
  geom_mosaic(aes(x = product(Hair, Eye), weight = Freq, fill = Hair),
              expected = "independence", area = "expected", alpha = 0.1) +
  geom_mosaic_jitter(aes(x = product(Hair, Eye), weight = Freq, colour = Hair,
                         shape = Hair),
                     expected = "independence", area = "expected",
                     size = 1.2, seed = 1995) +
  labs(title = "Two-layer form",
       subtitle = "Point colour and shape mapped to Hair") +
  theme_mosaic(base_size = 14) +
  theme(legend.position = "none")
p_exp3

# Sanity check against vcd: same table, same model, type = "expected"
vcd::mosaic(margin.table(HairEyeColor, 1:2), expected = ~ Hair + Eye,
            type = "expected", main = "vcd::mosaic(type = \"expected\")")
