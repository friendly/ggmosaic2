library(ggmosaic2)
library(ggplot2)

# `expected` given as a fitted model (R/expected-model.R)

hec <- as.data.frame(HairEyeColor)
he <- as.data.frame(margin.table(HairEyeColor, 1:2))
base <- ggplot(he, aes(x = product(Eye, Hair), weight = Freq))

# .expected, .residual (and .n) of the finest cells, in the order of `ref`
cells <- function(p, ref = he) {
  d <- layer_data(p)
  d <- d[d$level == max(d$level), ]
  d[match(paste(ref$Hair, ref$Eye), paste(d$.mosaic_x2, d$.mosaic_x1)), ]
}
same <- function(x, y, ...) {
  stopifnot(isTRUE(all.equal(as.vector(x), as.vector(y), ...)))
}
# The message of the error, or of the warning that ggplot2 makes of an error
# in a stat
err <- function(expr, pattern) {
  msg <- tryCatch({ force(expr); "" }, error = conditionMessage,
                  warning = conditionMessage)
  if (!grepl(pattern, msg, fixed = TRUE)) {
    stop("expected an error matching '", pattern, "', got: '", msg, "'")
  }
}

# ---- glm: the same as the formula ------------------------------------------
m <- glm(Freq ~ Hair + Eye, family = poisson, data = he)
for (type in c("pearson", "deviance", "rstandard")) {
  a <- cells(base + geom_mosaic(expected = m, residuals_type = type))
  b <- cells(base + geom_mosaic(expected = ~ Hair + Eye, residuals_type = type))
  same(a$.expected, fitted(m), tolerance = 1e-6)
  same(a$.residual, b$.residual, tolerance = 1e-6)
}

# data as a table, and variables from the environment rather than `data`
m_tab <- glm(Freq ~ Hair + Eye, family = poisson,
             data = margin.table(HairEyeColor, 1:2))
same(cells(base + geom_mosaic(expected = m_tab))$.expected, fitted(m))
Freq <- he$Freq; Hair <- he$Hair; Eye <- he$Eye
m_env <- glm(Freq ~ Hair + Eye, family = poisson)
same(cells(base + geom_mosaic(expected = m_env))$.expected, fitted(m))
rm(Freq, Hair, Eye)

# rows in another order, and a variable of the data that is not in the model
shuffled <- he[c(16:9, 1:8), ]
m_hair <- glm(Freq ~ Hair, family = poisson, data = shuffled)
same(cells(base + geom_mosaic(expected = m_hair))$.expected,
     rep(tapply(he$Freq, he$Hair, mean), 4), tolerance = 1e-6)

# a model with terms that are not hierarchical
linear <- update(m, . ~ . + as.numeric(Hair):as.numeric(Eye))
same(cells(base + geom_mosaic(expected = linear))$.residual,
     residuals(linear, type = "pearson"), tolerance = 1e-6)

# ---- every layer, the settings, and prodcalc() -----------------------------
p <- base + mosaic_settings(expected = linear, area = "expected") +
  geom_mosaic(jitter = TRUE, seed = 1) + geom_mosaic_jitter(seed = 1) +
  geom_mosaic_text(display_values = "expected") + stat_mosaic() +
  stat_mosaic_text() + stat_mosaic_jitter()
options(warn = 2)
invisible(ggplotGrob(p))
options(warn = 0)
pc <- ggmosaic2:::prodcalc(he, Freq ~ Hair + Eye, expected = linear)
same(sum(pc$.residual[pc$level == max(pc$level)]^2),
     sum(residuals(linear, type = "pearson")^2), tolerance = 1e-6)

# ---- loglm ------------------------------------------------------------------
tab2 <- margin.table(HairEyeColor, 1:2)
l <- MASS::loglm(~ Hair + Eye, tab2)
out <- capture.output(p <- base + geom_mosaic(expected = l))
stopifnot(length(out) == 0)
same(cells(p)$.expected, fitted(m), tolerance = 1e-6)
l_local <- local({ gone <- tab2; MASS::loglm(~ Hair + Eye, gone) })
err(geom_mosaic(expected = l_local), "fitted = TRUE")
l_fit <- local({ gone <- tab2; MASS::loglm(~ Hair + Eye, gone, fitted = TRUE) })
same(cells(base + geom_mosaic(expected = l_fit))$.expected, fitted(m),
     tolerance = 1e-6)
err(ggplot_build(base + geom_mosaic(expected = l, residuals_type = "rstandard")),
    "loglm()")

# ---- cells left out of the fit ---------------------------------------------
# structural zeros
ca <- as.data.frame(margin.table(Titanic, c("Class", "Age")))
names(ca)[1:2] <- c("Hair", "Eye")  # (for cells())
possible <- !(ca$Hair == "Crew" & ca$Eye == "Child")
pca <- ggplot(ca, aes(x = product(Eye, Hair), weight = Freq))
by_subset <- glm(Freq ~ Hair + Eye, family = poisson, data = ca, subset = possible)
by_weight <- glm(Freq ~ Hair + Eye, family = poisson, data = ca,
                 weights = as.numeric(possible))
want <- numeric(nrow(ca))
want[possible] <- fitted(by_subset)
for (type in c("pearson", "rstandard")) {
  for (mod in list(by_subset, by_weight)) {
    d <- cells(pca + geom_mosaic(expected = mod, residuals_type = type), ca)
    same(d$.expected, want, tolerance = 1e-6)
    stopifnot(d$.residual[!possible] == 0)
  }
}
# cells that are not zero: fitted exactly
off <- as.integer(he$Hair) != as.integer(he$Eye)
quasi <- glm(Freq ~ Hair + Eye, family = poisson, data = he, subset = off)
d <- cells(base + geom_mosaic(expected = quasi))
same(d$.expected[!off], he$Freq[!off])
same(d$.residual[off], residuals(quasi, type = "pearson"), tolerance = 1e-6)
stopifnot(d$.residual[!off] == 0)

# missing frequencies, with na.exclude
he_na <- he
he_na$Freq[3] <- NA
m_na <- glm(Freq ~ Hair + Eye, family = poisson, data = he_na,
            na.action = na.exclude)
tab <- ggmosaic2:::expected_from_glm(m_na)
same(attr(tab, "ggmosaic_model")$rstandard[-3],
     rstandard(m_na, type = "pearson")[-3])

# ---- facets -----------------------------------------------------------------
m3 <- glm(Freq ~ (Hair + Eye + Sex)^2, family = poisson, data = hec)
for (type in c("pearson", "rstandard")) {
  p <- ggplot(hec, aes(x = product(Eye, Hair), weight = Freq)) +
    geom_mosaic(expected = m3, residuals_type = type) + facet_wrap(~ Sex)
  d <- layer_data(p)
  d <- d[d$level == max(d$level) & d$.n > 0, ]
  r <- if (type == "pearson") residuals(m3, type = "pearson") else rstandard(m3, type = "pearson")
  same(sort(d$.residual), sort(r[hec$Freq > 0]), tolerance = 1e-6)
}

# a collapsed mosaic: expected frequencies are summed, rstandard cannot be
collapsed <- ggplot(hec, aes(x = product(Eye, Hair), weight = Freq))
same(cells(collapsed + geom_mosaic(expected = m3))$.expected, he$Freq,
     tolerance = 1e-6)
err(ggplot_build(collapsed + geom_mosaic(expected = m3, residuals_type = "rstandard")),
    "one row of data for each cell")
# a model fitted to other frequencies
twice <- glm(2 * Freq ~ Hair + Eye, family = poisson, data = he)
err(ggplot_build(base + geom_mosaic(expected = twice, residuals_type = "rstandard")),
    "fitted to the frequencies shown")

# ---- animation --------------------------------------------------------------
p <- ggplot(hec, aes(x = product(Eye, Hair), weight = Freq)) +
  geom_mosaic(expected = m3)
frames <- mosaic_animate(p, by = Sex, fps = 1, pause = 1, move = 1)
male <- hec$Sex == "Male"
same(cells(frames[[1]])$.expected, fitted(m3)[male], tolerance = 1e-6)

# ---- gnm --------------------------------------------------------------------
if (requireNamespace("gnm", quietly = TRUE)) {
  g <- gnm::gnm(Freq ~ Hair + Eye, family = poisson, data = he, verbose = FALSE)
  same(cells(base + geom_mosaic(expected = g))$.expected, fitted(m),
       tolerance = 1e-6)
  # standardized Pearson residuals, as for a glm; also with cells fitted exactly
  same(cells(base + geom_mosaic(expected = g, residuals_type = "rstandard"))$.residual,
       rstandard(m, type = "pearson"), tolerance = 1e-5)
  diagonal <- factor(ifelse(off, 0, as.integer(he$Hair)))
  g <- gnm::gnm(Freq ~ Hair + Eye + diagonal, family = poisson,
                data = cbind(he, diagonal), verbose = FALSE)
  q <- glm(Freq ~ Hair + Eye + diagonal, family = poisson,
           data = cbind(he, diagonal))
  r <- cells(base + geom_mosaic(expected = g, residuals_type = "rstandard"))$.residual
  stopifnot(abs(r[!off]) < 1e-6)
  same(r[off], rstandard(q, type = "pearson")[off], tolerance = 1e-4)
}

# ---- models that cannot be used ---------------------------------------------
err(geom_mosaic(expected = glm(Sex == "Male" ~ Hair, family = binomial,
                               weights = Freq, data = hec)),
    "family = poisson")
err(mosaic_settings(expected = glm(Freq ~ Hair, family = poisson, data = he,
                                   weights = rep(2, 16))),
    "prior weights")
err(mosaic_settings(expected = lm(Freq ~ Hair, data = he)), "a fitted model")
