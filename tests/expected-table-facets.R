library(ggmosaic2)

hec <- as.data.frame(HairEyeColor)
base <- function() ggplot(hec, aes(x = product(Hair, Eye), weight = Freq))
fit3 <- fitted(MASS::loglm(~ Hair + Eye + Sex, HairEyeColor, fitted = TRUE))
# one independence model per sex: expected frequencies that differ by panel
fit_by_sex <- HairEyeColor
for (s in dimnames(HairEyeColor)$Sex) {
  fit_by_sex[, , s] <- fitted(MASS::loglm(
    ~ Hair + Eye, HairEyeColor[, , s], fitted = TRUE
  ))
}

# the stat's panel data (finest-level cells) from a built plot
panel_data <- function(p) {
  d <- ggplot_build(p)$data
  lapply(d, function(l) if ("level" %in% names(l)) l[l$level == max(l$level), ] else l)
}
# The message of the error from evaluating `expr`. ggplot2 reports errors in
# a stat's computation as warnings ("Computation failed in `stat_mosaic()`"),
# so those count too; NA if there is neither.
err <- function(expr) {
  tryCatch({ expr; NA_character_ },
           error = function(e) conditionMessage(e),
           warning = function(w) conditionMessage(w))
}

# ---- facets with a table: each panel has its own expected frequencies ------
d <- panel_data(base() + geom_mosaic(expected = fit_by_sex) +
                  facet_wrap(~ Sex))[[1]]
n_by_panel <- tapply(d$.n, d$PANEL, sum)
e_by_panel <- tapply(d$.expected, d$PANEL, sum)
stopifnot(
  isTRUE(all.equal(as.vector(n_by_panel), c(279, 313))),
  isTRUE(all.equal(as.vector(e_by_panel), as.vector(n_by_panel)))
)

# ... equal to what an independence model fitted in each panel gives
d_model <- panel_data(base() + geom_mosaic(expected = "independence") +
                        facet_wrap(~ Sex))[[1]]
key <- function(d) d[order(d$PANEL, d$.mosaic_x1, d$.mosaic_x2), ]
d <- key(d)
d_model <- key(d_model)
stopifnot(
  isTRUE(all.equal(d$.expected, d_model$.expected)),
  isTRUE(all.equal(d$.residual, d_model$.residual))
)

# a data frame with Freq works too, and so does facet_grid
d_df <- panel_data(base() + geom_mosaic(expected = as.data.frame(fit_by_sex)) +
                     facet_grid(Sex ~ .))[[1]]
stopifnot(isTRUE(all.equal(
  as.vector(tapply(d_df$.expected, d_df$PANEL, sum)), c(279, 313)
)))

# the pooled fit (Hair + Eye + Sex independence): panels no longer share one
# pooled total, they each get the sex-specific slice of the table
d3 <- panel_data(base() + geom_mosaic(expected = fit3) + facet_wrap(~ Sex))[[1]]
stopifnot(isTRUE(all.equal(
  as.vector(tapply(d3$.expected, d3$PANEL, sum)),
  c(sum(fit3[, , "Male"]), sum(fit3[, , "Female"]))
)))

# expected inherited from mosaic_settings() is sliced too
d_set <- panel_data(base() + mosaic_settings(expected = fit_by_sex) +
                      geom_mosaic() + facet_wrap(~ Sex))[[1]]
stopifnot(isTRUE(all.equal(
  as.vector(tapply(d_set$.expected, d_set$PANEL, sum)), c(279, 313)
)))

# no facets: unchanged (the table is summed over dimensions not in the mosaic)
d0 <- panel_data(base() + geom_mosaic(expected = fit3))[[1]]
stopifnot(isTRUE(all.equal(sum(d0$.expected), sum(HairEyeColor))))

# ---- a facet variable missing from the table -------------------------------
fit2 <- fitted(MASS::loglm(~ Hair + Eye, margin.table(HairEyeColor, 1:2),
                           fitted = TRUE))
msg <- err(ggplot_build(base() + geom_mosaic(expected = fit2) +
                          facet_wrap(~ Sex)))
stopifnot(
  grepl("needs a dimension for each facet variable", msg, fixed = TRUE),
  grepl("'Sex'", msg, fixed = TRUE),
  grepl("Hair, Eye", msg, fixed = TRUE)
)
# a facet level that the table lacks
short <- fit_by_sex[, , "Male", drop = FALSE]
msg <- err(ggplot_build(base() + geom_mosaic(expected = short) +
                          facet_wrap(~ Sex)))
stopifnot(grepl("no level 'Female' for the facet variable 'Sex'", msg,
                fixed = TRUE))
# models fitted per panel are unaffected by facets
stopifnot(is.na(err(ggplot_build(
  base() + geom_mosaic(expected = ~ Hair + Eye) + facet_wrap(~ Sex)))))

# ---- a facet variable that is also a mosaic variable -----------------------
by_sex <- ggplot(hec, aes(x = product(Hair, Sex), weight = Freq)) +
  geom_mosaic(expected = fit3) + facet_wrap(~ Eye)
d <- panel_data(by_sex)[[1]]
eye_n <- apply(HairEyeColor, 2, sum)
eye_e <- apply(fit3, 2, sum)
stopifnot(
  isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), as.vector(eye_n))),
  isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                   as.vector(eye_e)))
)
same <- ggplot(hec, aes(x = product(Hair, Sex), weight = Freq)) +
  geom_mosaic(expected = fit3) + facet_wrap(~ Sex)
d <- panel_data(same)[[1]]
stopifnot(isTRUE(all.equal(
  as.vector(tapply(d$.expected, d$PANEL, sum)),
  c(sum(fit3[, , "Male"]), sum(fit3[, , "Female"]))
)))

# ---- geom_mosaic_jitter and geom_mosaic_text -------------------------------
dj <- ggplot_build(
  base() + geom_mosaic_jitter(expected = fit_by_sex, seed = 1) +
    facet_wrap(~ Sex)
)$data[[1]]
# one point per observation; expected frequencies by cell of each panel
stopifnot(
  all(c(".expected", ".residual") %in% names(dj)),
  isTRUE(all.equal(
    as.vector(tapply(dj$.expected[!duplicated(dj[c("PANEL", "label")])],
                     dj$PANEL[!duplicated(dj[c("PANEL", "label")])], sum)),
    c(279, 313)
  )),
  nrow(dj) == sum(hec$Freq),
  as.vector(table(dj$PANEL)) == c(279, 313)
)
dt <- panel_data(base() + geom_mosaic_text(expected = fit_by_sex) +
                   facet_wrap(~ Sex))[[1]]
stopifnot(isTRUE(all.equal(
  as.vector(tapply(dt$.expected, dt$PANEL, sum)), c(279, 313)
)))
dt2 <- panel_data(base() + mosaic_settings(expected = fit_by_sex) +
                    geom_mosaic() + geom_mosaic_text() + facet_wrap(~ Sex))
stopifnot(all(vapply(dt2, function(l) {
  isTRUE(all.equal(as.vector(tapply(l$.expected, l$PANEL, sum)), c(279, 313)))
}, logical(1))))

# ---- a level of the data that the table lacks ------------------------------
msg <- err(ggplot_build(
  base() + geom_mosaic(expected = fit2[c("Black", "Brown", "Red"), ])
))
stopifnot(
  grepl("The `expected` table has no level 'Blond' for 'Hair'", msg,
        fixed = TRUE),
  !grepl("subscript", msg)
)
msg <- err(ggplot_build(
  base() + geom_mosaic(expected = fit2[c("Black", "Brown", "Red"),
                                       c("Brown", "Blue")])
))
stopifnot(
  grepl("no level 'Blond' for 'Hair'", msg, fixed = TRUE),
  grepl("no level 'Hazel', 'Green' for 'Eye'", msg, fixed = TRUE)
)
# NA in the table
na_table <- fit2
na_table["Red", "Blue"] <- NA
msg <- err(ggplot_build(base() + geom_mosaic(expected = na_table)))
stopifnot(grepl("has NA for cell(s): Red, Blue", msg, fixed = TRUE))
# NA category in the data
hec_na <- hec
hec_na$Hair[1] <- NA
msg <- err(ggplot_build(ggplot(hec_na,
  aes(x = product(Hair, Eye), weight = Freq)) + geom_mosaic(expected = fit2)))
stopifnot(grepl("missing values (NA) in 'Hair'", msg, fixed = TRUE))

# ---- a fixed fill with `expected`: no residual scale or legend -------------
fixed <- base() + geom_mosaic(expected = "independence", fill = "white")
b <- ggplot_build(fixed)
l <- b$data[[1]]
stopifnot(
  is.null(b$plot$scales$get_scales("fill")),
  all(l$fill == "white"),
  ".residual" %in% names(l),
  all(l$colour %in% c("black", "darkblue", "darkred")),
  any(l$colour == "darkblue"), any(l$colour == "darkred"),
  !any(l$linetype[l$colour == "darkred"] != "dashed")
)
# the plot object itself is untouched and still draws
invisible(ggplotGrob(fixed))
# residual shading with no fill is unchanged: automatic scale
auto <- ggplot_build(base() + geom_mosaic(expected = "independence"))
stopifnot(!is.null(auto$plot$scales$get_scales("fill")),
          is.numeric(auto$data[[1]]$.residual))
# a mapped fill is unchanged: the mapped variable, no residual scale
mapped <- ggplot_build(base() + geom_mosaic(aes(fill = Hair),
                                            expected = "independence"))
stopifnot(
  inherits(mapped$plot$scales$get_scales("fill"), "ScaleDiscrete"),
  !any(grepl("residual", class(mapped$plot$scales$get_scales("fill")),
             ignore.case = TRUE))
)
# a user's own fill scale still wins without a fixed fill
own <- ggplot_build(base() + geom_mosaic(expected = "independence") +
                      scale_fill_gradient2())
stopifnot(inherits(own$plot$scales$get_scales("fill"), "ScaleContinuous"))


# ---- a layer whose own data lacks the facet variable (B1) ------------------
# ggplot2 repeats such a layer's data in every panel, so the table is compared
# as a whole (summed over the facet variable), as without facets.
hec2 <- aggregate(Freq ~ Hair + Eye, hec, sum)
d <- panel_data(base() + geom_mosaic(data = hec2, expected = HairEyeColor) +
                  facet_wrap(~ Sex))[[1]]
stopifnot(
  isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), c(592, 592))),
  isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)), c(592, 592))),
  max(abs(d$.residual)) < 1e-8      # saturated: expected = observed
)
d <- panel_data(base() + geom_mosaic(data = hec2,
                                     expected = margin.table(HairEyeColor, 1:2)) +
                  facet_wrap(~ Sex))[[1]]
stopifnot(max(abs(d$.residual)) < 1e-8)
# a layer that has the facet variable, next to one that has not
two <- panel_data(base() + geom_mosaic(data = hec2, expected = HairEyeColor) +
                    geom_mosaic(expected = fit_by_sex) + facet_wrap(~ Sex))
stopifnot(
  isTRUE(all.equal(as.vector(tapply(two[[1]]$.expected, two[[1]]$PANEL, sum)),
                   c(592, 592))),
  isTRUE(all.equal(as.vector(tapply(two[[2]]$.expected, two[[2]]$PANEL, sum)),
                   c(279, 313)))
)

# ---- facet_grid(margins = TRUE): the "(all)" panels use every level (B2) ----
d <- panel_data(base() + geom_mosaic(expected = fit_by_sex) +
                  facet_grid(Sex ~ ., margins = TRUE))[[1]]
stopifnot(
  isTRUE(all.equal(sort(as.vector(tapply(d$.n, d$PANEL, sum))), c(279, 313, 592))),
  isTRUE(all.equal(sort(as.vector(tapply(d$.expected, d$PANEL, sum))),
                   c(279, 313, 592)))
)

# ---- renamed facets: vars(group = Sex) (B3) --------------------------------
d <- panel_data(base() + geom_mosaic(expected = fit_by_sex) +
                  facet_wrap(ggplot2::vars(group = Sex)))[[1]]
stopifnot(isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                           c(279, 313))))

# ---- only the panels that have data in the layer are used (B4) -------------
male <- subset(hec, Sex == "Male")
msg <- err(ggplot_build(
  base() + geom_mosaic(expected = fit_by_sex) +
    geom_mosaic(data = male, expected = HairEyeColor[, , "Male", drop = FALSE]) +
    facet_wrap(~ Sex)
))
stopifnot(is.na(msg))
b <- ggplot_build(
  base() + geom_mosaic(data = male,
                       expected = HairEyeColor[, , "Male", drop = FALSE]) +
    facet_wrap(~ Sex)
)$data[[1]]
stopifnot(unique(as.character(b$PANEL)) == "1",
          isTRUE(all.equal(sum(b$.expected[b$level == max(b$level)]), 279)))

# ---- the panel tables are made when needed, not all kept (B5) --------------
big <- array(runif(10 * 10 * 100) + 1, c(10, 10, 100),
             dimnames = list(A = letters[1:10], B = LETTERS[1:10], C = 1:100))
fake_layout <- list(layout = data.frame(PANEL = factor(1:100), C = 1:100))
pe <- ggmosaic2:::expected_by_panel(big, fake_layout,
                                    data.frame(PANEL = factor(1:100)))
stopifnot(
  inherits(pe, "ggmosaic_panel_expected"),
  as.numeric(object.size(pe)) < 1.5 * as.numeric(object.size(big))
)
p7 <- ggmosaic2:::panel_expected(pe, data.frame(PANEL = factor(7, levels = 1:100)))
stopifnot(
  isTRUE(all.equal(sum(p7), sum(big[, , "7"]))),
  isTRUE(all.equal(as.vector(apply(p7, 1, sum)),
                   as.vector(apply(big[, , "7"], 1, sum))))
)

# ---- a fixed fill trains no fill scale (B6) --------------------------------
# (ggplot2 warns about a manual scale that no data uses; that is expected)
manual <- suppressWarnings(ggplot_build(
  base() + geom_mosaic(expected = "independence", fill = "white") +
    scale_fill_manual(values = c(a = "red"))))
stopifnot(all(manual$data[[1]]$fill == "white"),
          is.null(manual$plot$scales$get_scales("fill")$range$range))
grad <- ggplot_build(base() + geom_mosaic(expected = "independence",
                                          fill = "white") +
                       scale_fill_gradient2())
stopifnot(all(grad$data[[1]]$fill == "white"),
          is.null(grad$plot$scales$get_scales("fill")$range$range),
          ".residual" %in% names(grad$data[[1]]))

# ---- a fixed fill with mosaic text labels (B7) -----------------------------
labelled <- ggplot_build(
  base() + geom_mosaic(expected = "independence", fill = "white") +
    geom_mosaic_text(expected = "independence")
)
txt <- labelled$data[[2]]
stopifnot(
  is.null(labelled$plot$scales$get_scales("fill")),
  all(txt$fill == "white"),
  all(txt$colour == "black")      # contrast against the white tiles
)
# the same through mosaic_settings()
labelled <- ggplot_build(
  base() + mosaic_settings(expected = "independence") +
    geom_mosaic(fill = "white") + geom_mosaic_text()
)
stopifnot(is.null(labelled$plot$scales$get_scales("fill")),
          all(labelled$data[[2]]$colour == "black"))
# a dark fixed fill gets white text
dark <- ggplot_build(
  base() + geom_mosaic(expected = "independence", fill = "navy") +
    geom_mosaic_text(expected = "independence")
)
stopifnot(all(dark$data[[2]]$colour == "white"),
          is.null(dark$plot$scales$get_scales("fill")))
# a user's fill scale is not trained on the text layer's fill
dark_manual <- suppressWarnings(ggplot_build(
  base() + geom_mosaic(expected = "independence", fill = "navy") +
    geom_mosaic_text(expected = "independence") +
    scale_fill_manual(values = c(a = "red"))
))
stopifnot(is.null(dark_manual$plot$scales$get_scales("fill")$range$range))
# without a fixed fill, the residual scale is still added by text-only layers
resid <- ggplot_build(base() + geom_mosaic(expected = "independence") +
                        geom_mosaic_text(expected = "independence"))
stopifnot(!is.null(resid$plot$scales$get_scales("fill")))
# the fixed fill of the plot's mosaic layers does not leak into a later build
unfixed <- ggplot_build(base() + geom_mosaic_text(expected = "independence"))
stopifnot(!is.null(unfixed$plot$scales$get_scales("fill")))

# ---- a factor with an unused level that the table lacks (B11) --------------
hec_unused <- hec
hec_unused$Hair <- factor(hec_unused$Hair, levels = c(levels(hec$Hair), "Grey"))
d <- panel_data(ggplot(hec_unused, aes(x = product(Hair, Eye), weight = Freq)) +
                  geom_mosaic(expected = fit2))[[1]]
grey <- d[d$.mosaic_x1 == "Grey", ]
stopifnot(
  nrow(grey) > 0, all(grey$.n == 0), all(grey$.expected == 0),
  all(grey$.residual == 0),
  isTRUE(all.equal(sum(d$.expected), sum(HairEyeColor)))
)
# but a level that has observations still needs expected frequencies
hec_grey <- rbind(hec_unused, data.frame(Hair = "Grey", Eye = "Blue",
                                         Sex = "Male", Freq = 3))
msg <- err(ggplot_build(ggplot(hec_grey,
  aes(x = product(Hair, Eye), weight = Freq)) + geom_mosaic(expected = fit2)))
stopifnot(grepl("no level 'Grey' for 'Hair'", msg, fixed = TRUE))


# ---- facet variables are columns of the data, not other objects (C1) -------
# A global object called like the facet variable must not make ggplot2's
# facet variable look present in a layer whose data lacks it.
for (value in list(c("Male", "Female"), 1, "x")) {
  assign("Sex", value, envir = globalenv())
  for (facet in list(facet_wrap(~ Sex), facet_grid(rows = vars(Sex)),
                     facet_wrap(vars(group = Sex)))) {
    d <- panel_data(base() + geom_mosaic(data = hec2, expected = HairEyeColor) +
                      facet)[[1]]
    stopifnot(isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                               c(592, 592))))
    d <- panel_data(base() + geom_mosaic(
      data = hec2, expected = margin.table(HairEyeColor, 1:2)) + facet)[[1]]
    stopifnot(max(abs(d$.residual)) < 1e-8)
  }
}
rm("Sex", envir = globalenv())
# the facet variables of an expression are columns of the data too
stopifnot(
  identical(ggmosaic2:::facet_vars_in_data(facet_wrap(~ factor(Sex)),
                                           hec[c("Hair", "Eye")], names(hec)),
            character()),
  identical(ggmosaic2:::facet_vars_in_data(facet_wrap(~ factor(Sex)), hec),
            "factor(Sex)"),
  identical(ggmosaic2:::facet_vars_in_data(facet_wrap(vars(.data$Sex)),
                                           hec[c("Hair", "Eye")], names(hec)),
            character())
)

# ---- renamed facets with the .data pronoun (C2) ----------------------------
for (facet in list(facet_wrap(vars(group = .data$Sex)),
                   facet_wrap(vars(group = .data[["Sex"]])),
                   facet_wrap(vars(.data$Sex)))) {
  d <- panel_data(base() + geom_mosaic(expected = fit_by_sex) + facet)[[1]]
  stopifnot(isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                             c(279, 313))))
}

# ---- "(all)" is a margin only when the facet has margins (C3) --------------
hec_all <- hec
levels(hec_all$Sex)[levels(hec_all$Sex) == "Male"] <- "(all)"
msg <- err(ggplot_build(
  ggplot(hec_all, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(expected = HairEyeColor) + facet_wrap(~ Sex)
))
stopifnot(grepl("no level '(all)' for the facet variable 'Sex'", msg, fixed = TRUE))
# ... and a table that has a real "(all)" level does not break real margins
with_all <- array(0, c(4, 4, 3), dimnames = c(dimnames(HairEyeColor)[1:2],
                                              list(Sex = c("Male", "Female", "(all)"))))
with_all[, , 1:2] <- fit_by_sex
d <- panel_data(base() + geom_mosaic(expected = with_all) +
                  facet_grid(Sex ~ ., margins = TRUE))[[1]]
stopifnot(isTRUE(all.equal(sort(as.vector(tapply(d$.expected, d$PANEL, sum))),
                           c(279, 313, 592))))
# a partial margin: Brown eyes over both sexes uses 220, only the corner 592
grid <- base() + geom_mosaic(expected = fit_by_sex) +
  facet_grid(Sex ~ Eye, margins = TRUE)
d <- panel_data(grid)[[1]]
totals <- tapply(d$.expected, d$PANEL, sum)
layout <- ggplot_build(grid)$layout$layout
# each panel's total is that of the observed counts it covers
want <- vapply(seq_len(nrow(layout)), function(i) {
  sex <- as.character(layout$Sex[i])
  eye <- as.character(layout$Eye[i])
  sum(HairEyeColor[, if (eye == "(all)") TRUE else eye,
                   if (sex == "(all)") TRUE else sex])
}, numeric(1))
stopifnot(
  isTRUE(all.equal(as.vector(totals[as.character(layout$PANEL)]), want)),
  any(want == 220), sum(want == 592) == 1
)

# ---- a facet level with no observations needs no level in the table (C4) ---
hec_nofemale <- hec
hec_nofemale$Freq[hec_nofemale$Sex == "Female"] <- 0
# (the empty panel has nothing to scale: max() warns)
d <- suppressWarnings(panel_data(
  ggplot(hec_nofemale, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(expected = HairEyeColor[, , "Male", drop = FALSE]) +
    facet_wrap(~ Sex)))[[1]]
stopifnot(
  isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), c(279, 0))),
  isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)), c(279, 0)))
)
# with observations it is still an error
msg <- err(ggplot_build(base() + geom_mosaic(
  expected = HairEyeColor[, , "Male", drop = FALSE]) + facet_wrap(~ Sex)))
stopifnot(grepl("no level 'Female' for the facet variable 'Sex'", msg, fixed = TRUE))

# ---- the text colour follows the tiles, whatever fill scales exist (C5) ----
text_colour <- function(p) ggplot_build(p)$data[[2]]$colour
navy <- function(...) {
  base() + geom_mosaic(expected = "independence", fill = "navy", ...) +
    geom_mosaic_text(expected = "independence")
}
stopifnot(
  all(text_colour(navy()) == "white"),
  all(text_colour(navy() + scale_fill_residual()) == "white"),
  all(text_colour(navy() + scale_fill_gradient2()) == "white"),
  all(suppressWarnings(text_colour(
    navy() + scale_fill_manual(values = c(a = "red")))) == "white"),
  # a faint tile shows the page: black text, as the tile alpha says
  all(text_colour(navy(alpha = 0.1)) == "black"),
  all(text_colour(navy(alpha = 0.1) + scale_fill_residual()) == "black"),
  all(text_colour(base() + geom_mosaic(expected = "independence",
                                       fill = "white") +
                    geom_mosaic_text(expected = "independence")) == "black")
)
# a fill mapped by another layer: the text still sits on the navy tiles
other <- navy() +
  geom_point(data = data.frame(x = 0.5, y = 0.5, Sex = c("a", "b")),
             aes(x, y, fill = Sex), shape = 21, inherit.aes = FALSE)
stopifnot(all(text_colour(other) == "white"))
# without a fixed fill, the contrast is against the residual colours as before
res_text <- ggplot_build(base() + geom_mosaic(expected = "independence") +
                           geom_mosaic_text(expected = "independence"))$data[[2]]
stopifnot(all(res_text$colour %in% c("black", "white")),
          any(res_text$colour == "white"))

# ---- fixed fills that differ by panel (C6) ---------------------------------
two_fills <- function(...) {
  base() +
    geom_mosaic(data = subset(hec, Sex == "Male"), expected = ~ Hair + Eye,
                fill = "white") +
    geom_mosaic(data = subset(hec, Sex == "Female"), expected = ~ Hair + Eye,
                fill = "navy") +
    geom_mosaic_text(expected = ~ Hair + Eye, ...) + facet_wrap(~ Sex)
}
b <- ggplot_build(two_fills())
txt <- b$data[[3]]
stopifnot(
  is.null(b$plot$scales$get_scales("fill")),
  all(txt$colour[txt$PANEL == levels(txt$PANEL)[1]] == "black"),
  all(txt$colour[txt$PANEL == levels(txt$PANEL)[2]] == "white")
)
invisible(ggplotGrob(two_fills()))
# an explicit fill mapping on the text layer still works
mapped_text <- ggplot_build(
  base() + geom_mosaic(expected = "independence", fill = "white") +
    geom_mosaic_text(aes(fill = Hair), expected = "independence")
)
stopifnot(inherits(mapped_text$plot$scales$get_scales("fill"), "ScaleDiscrete"),
          all(mapped_text$data[[2]]$fill %in% scales::hue_pal()(4)))


# ---- computed facets that use objects outside the data (D1) ----------------
by_group <- fit_by_sex
names(dimnames(by_group))[3] <- "group"
assign("levs", c("Male", "Female"), envir = globalenv())
assign("lvl", "Male", envir = globalenv())
for (facet in list(
  facet_wrap(vars(group = factor(Sex, levels = .env$levs))),
  facet_wrap(vars(group = factor(Sex, levels = levs))),
  facet_wrap(vars(group = factor(.data$Sex, levels = levs)))
)) {
  d <- panel_data(base() + geom_mosaic(expected = by_group) + facet)[[1]]
  stopifnot(isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), c(279, 313))),
            isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                             c(279, 313))))
}
# a facet with a variable of the data (here, compared with an object) needs
# a dimension, just as the literal does
for (facet in list(facet_wrap(~ Sex == lvl), facet_wrap(~ Sex == "Male"))) {
  msg <- err(ggplot_build(base() + geom_mosaic(expected = fit_by_sex) + facet))
  stopifnot(grepl("needs a dimension for each facet variable", msg, fixed = TRUE))
}
# ... but a layer without Sex still ignores a computed facet of it
d <- panel_data(base() + geom_mosaic(data = hec2, expected = HairEyeColor) +
                  facet_wrap(~ Sex == lvl))[[1]]
stopifnot(isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                           c(592, 592))))
rm(list = c("levs", "lvl"), envir = globalenv())

# ---- margins of nested variables, and NA facet values (D4, D5) -------------
nested <- function(margins) {
  p <- base() + geom_mosaic(expected = fit_by_sex) +
    facet_grid(rows = vars(Sex, Eye), margins = margins)
  d <- panel_data(p)[[1]]
  layout <- ggplot_build(p)$layout$layout
  want <- vapply(seq_len(nrow(layout)), function(i) {
    sex <- as.character(layout$Sex[i])
    eye <- as.character(layout$Eye[i])
    sum(HairEyeColor[, if (eye == "(all)") TRUE else eye,
                     if (sex == "(all)") TRUE else sex])
  }, numeric(1))
  totals <- tapply(d$.expected, d$PANEL, sum)
  list(ok = isTRUE(all.equal(as.vector(totals[as.character(layout$PANEL)]), want)),
       n = nrow(layout), layout = layout)
}
for (margins in list("Sex", "Eye", TRUE, c("Sex", "Eye"))) {
  r <- nested(margins)
  stopifnot(r$ok)
}
# Sex also marginalises Eye, which is nested in it: an (all), (all) panel
stopifnot(any(nested("Sex")$layout$Sex == "(all)" &
                nested("Sex")$layout$Eye == "(all)"))
hec_na_sex <- hec
hec_na_sex$Sex <- as.character(hec_na_sex$Sex)
hec_na_sex$Sex[hec_na_sex$Sex == "Male"] <- NA
msg <- err(ggplot_build(
  ggplot(hec_na_sex, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(expected = fit_by_sex) + facet_grid(~ Sex, margins = TRUE)
))
stopifnot(grepl("no level", msg, fixed = TRUE), !grepl("TRUE/FALSE", msg, fixed = TRUE))

# ---- a seed state with NA, and seeds before the RNG is used (D2, D3) -------
set.seed(1871310537)
stopifnot(anyNA(.Random.seed))     # a valid state with an NA_integer_ in it
seed_na <- geom_mosaic(jitter = TRUE)$geom_params$seed
stopifnot(!is.na(seed_na), seed_na >= 1)
invisible(ggplotGrob(base() + geom_mosaic(jitter = TRUE)))
if (exists(".Random.seed", envir = globalenv())) {
  rm(".Random.seed", envir = globalenv())
}
seeds <- vapply(1:250, function(i) geom_mosaic(jitter = TRUE)$geom_params$seed,
                numeric(1))
stopifnot(length(unique(seeds)) == 250,
          !exists(".Random.seed", envir = globalenv(), inherits = FALSE))

# ---- empty panels have residuals of exactly 0 (D10) ------------------------
e <- suppressWarnings(panel_data(
  ggplot(hec_nofemale, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(expected = HairEyeColor[, , "Male", drop = FALSE]) +
    facet_wrap(~ Sex)))[[1]]
stopifnot(".residual" %in% names(e))
empty <- e$.residual[e$PANEL == levels(e$PANEL)[2]]
stopifnot(length(empty) > 0, all(empty == 0))

# ---- residual-shaded and fixed-fill tiles together (D6, D7, D8) ------------
male <- subset(hec, Sex == "Male")
female <- subset(hec, Sex == "Female")
mixed <- function(text = TRUE) {
  p <- base() +
    geom_mosaic(data = male, expected = "independence") +
    geom_mosaic(data = female, expected = "independence", fill = "navy")
  if (text) p <- p + geom_mosaic_text(expected = ~ .)
  p + facet_wrap(~ Sex)
}
fill_range <- function(p) ggplot_build(p)$plot$scales$get_scales("fill")$range$range
stopifnot(isTRUE(all.equal(fill_range(mixed(TRUE)), fill_range(mixed(FALSE)))))
txt <- ggplot_build(mixed(TRUE))$data[[3]]
stopifnot(all(txt$colour[txt$PANEL == levels(txt$PANEL)[2]] == "white"),
          !all(txt$colour[txt$PANEL == levels(txt$PANEL)[1]] == "white"))

text_on <- function(...) {
  b <- ggplot_build(Reduce(`+`, c(list(...),
                                  list(geom_mosaic_text(expected = "independence"))),
                           base()))
  list(plot = b$plot, text = b$data[[length(b$data)]])
}
# opaque navy tiles over white ones: navy, and no residual scale
r <- text_on(geom_mosaic(expected = "independence", fill = "white"),
             geom_mosaic(expected = "independence", fill = "navy", alpha = 1))
stopifnot(is.null(r$plot$scales$get_scales("fill")),
          all(r$text$colour == "white"))
# translucent fixed fills are blended, in drawing order: navy over white is
# mostly navy, white over navy mostly white
r <- text_on(geom_mosaic(expected = "independence", fill = "white"),
             geom_mosaic(expected = "independence", fill = "navy"))
stopifnot(is.null(r$plot$scales$get_scales("fill")),
          all(r$text$colour == "white"))
r <- text_on(geom_mosaic(expected = "independence", fill = "navy"),
             geom_mosaic(expected = "independence", fill = "white"))
stopifnot(is.null(r$plot$scales$get_scales("fill")),
          all(r$text$colour == "black"))
# transparent tiles (fill NA, alpha 0) are ignored
r <- text_on(geom_mosaic(expected = "independence", fill = NA))
stopifnot(is.null(r$plot$scales$get_scales("fill")), all(r$text$colour == "black"))
r <- text_on(geom_mosaic(expected = "independence", fill = "navy"),
             geom_mosaic(expected = "independence", fill = "white", alpha = 0))
stopifnot(is.null(r$plot$scales$get_scales("fill")), all(r$text$colour == "white"))
# a text-only plot is unchanged: it adds the residual scale
stopifnot(!is.null(text_on()$plot$scales$get_scales("fill")))

# labels (boxes) take the tile colour, with or without other fill scales
label_data <- function(extra = NULL) {
  p <- base() + geom_mosaic(expected = "independence", fill = "navy") +
    geom_mosaic_text(expected = "independence", as.label = TRUE)
  if (!is.null(extra)) p <- p + extra
  ggplot_build(p)$data[[2]]
}
point <- geom_point(data = data.frame(x = 0.5, y = 0.5, k = c("a", "b")),
                    aes(x, y, fill = k), shape = 21, inherit.aes = FALSE)
for (l in list(label_data(), label_data(point), label_data(scale_fill_residual()))) {
  # (navy at the default alpha, over white, is #333399)
  stopifnot(all(l$fill == "#333399"), all(l$colour == "white"))
}
# a label's own fill wins
own <- ggplot_build(base() + geom_mosaic(expected = "independence", fill = "navy") +
  geom_mosaic_text(expected = "independence", as.label = TRUE,
                   fill = "yellow"))$data[[2]]
stopifnot(all(own$fill == "yellow"))


# ---- computed facets mixing columns the layer has and lacks (E1) -----------
hec_tag <- hec
hec_tag$tag <- "a"
tab_g <- HairEyeColor
names(dimnames(tab_g))[3] <- "g"
dimnames(tab_g)[[3]] <- paste(dimnames(tab_g)[[3]], "a")
tab_g2 <- margin.table(tab_g, 1:2)
no_sex <- subset(hec_tag, select = -Sex)  # has `tag`, lacks `Sex`
mixed_facet <- facet_wrap(vars(g = paste(Sex, tag)))
for (table in list(tab_g, tab_g2)) {
  # the layer lacks Sex: ggplot2 repeats its data in both panels
  d <- panel_data(
    ggplot(hec_tag, aes(x = product(Hair, Eye), weight = Freq)) +
      geom_mosaic(data = no_sex, expected = table) + mixed_facet
  )[[1]]
  stopifnot(isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), c(592, 592))),
            isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                             c(592, 592))))
}
# a layer with both columns is sliced
d <- panel_data(
  ggplot(hec_tag, aes(x = product(Hair, Eye), weight = Freq)) +
    geom_mosaic(expected = tab_g) + mixed_facet
)[[1]]
stopifnot(isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                           c(sum(HairEyeColor[, , "Female"]),   # "Female a" sorts first
                             sum(HairEyeColor[, , "Male"])))))

# ---- overlapping tile layers behind the text (E2) --------------------------
text_after <- function(...) {
  b <- ggplot_build(Reduce(`+`, c(list(...),
                                  list(geom_mosaic_text(expected = "independence"))),
                           base()))
  list(plot = b$plot, text = b$data[[length(b$data)]])
}
# mapped fill, then opaque navy on top: builds, navy background, white labels
r <- text_after(geom_mosaic(aes(fill = Hair), expected = "independence"),
                geom_mosaic(expected = "independence", fill = "navy", alpha = 1))
stopifnot(inherits(r$plot$scales$get_scales("fill"), "ScaleDiscrete"),
          all(r$text$colour == "white"))
# residual shading below opaque navy
r <- text_after(geom_mosaic(expected = "independence"),
                geom_mosaic(expected = "independence", fill = "navy", alpha = 1))
stopifnot(all(r$text$colour == "white"))
# opaque white, then navy at alpha .99: effectively navy
r <- text_after(geom_mosaic(expected = "independence", fill = "white", alpha = 1),
                geom_mosaic(expected = "independence", fill = "navy", alpha = 0.99))
stopifnot(all(r$text$colour == "white"))
# opaque navy, then white at alpha .99: effectively white
r <- text_after(geom_mosaic(expected = "independence", fill = "navy", alpha = 1),
                geom_mosaic(expected = "independence", fill = "white", alpha = 0.99))
stopifnot(all(r$text$colour == "black"))
# residual tiles drawn above an opaque fixed layer are not known: residual fill
r <- text_after(geom_mosaic(expected = "independence", fill = "navy", alpha = 1),
                geom_mosaic(expected = "independence"))
plain <- text_after(geom_mosaic(expected = "independence"))
stopifnot(!is.null(r$plot$scales$get_scales("fill")), nrow(r$text) == 16,
          is.character(r$text$fill), !anyNA(r$text$fill),
          identical(r$text$colour, plain$text$colour),
          identical(r$text$fill, plain$text$fill))
# only tiles below the text count: tiles drawn after it do not
b <- ggplot_build(base() +
  geom_mosaic(expected = "independence", fill = "white") +
  geom_mosaic_text(expected = "independence", as.label = TRUE) +
  geom_mosaic(expected = "independence", fill = "navy", alpha = 1))
lab <- b$data[[2]]
stopifnot(nrow(lab) == 16, all(c("fill", "colour") %in% names(lab)),
          all(lab$fill == "#FFFFFF"), all(lab$colour == "black"))

# ---- facets are decided as ggplot2 does, by evaluation (F1, F2) ------------
tab_g <- HairEyeColor
names(dimnames(tab_g))[3] <- "g"
blank_tag <- geom_blank(data = transform(hec, tag = "unused"), inherit.aes = FALSE)
obj <- list(tag = c("Male", "Female"))
for (facet in list(
  facet_wrap(vars(g = factor(Sex, levels = obj$tag))),   # `tag` is a member name
  facet_wrap(vars(g = if (TRUE) Sex else tag))           # `tag` is not evaluated
)) {
  d <- panel_data(base() + geom_mosaic(expected = tab_g) + blank_tag + facet)[[1]]
  stopifnot(isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), c(279, 313))),
            isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                             c(279, 313))))
}
# data functions are read once, and are not read again to decide on facets
calls <- 0
count_calls <- function(d) { calls <<- calls + 1; d }
invisible(ggplot_build(base() + geom_mosaic(expected = tab_g) +
  geom_mosaic(expected = tab_g) +
  geom_blank(data = count_calls, inherit.aes = FALSE) +
  facet_wrap(vars(g = factor(Sex)))))
stopifnot(calls == 1)
# (a data function that works only once, as in `once` here, still builds)
calls <- 0
once <- function(d) {
  calls <<- calls + 1
  if (calls > 1) stop("data read twice")
  transform(d, Sex = hec$Sex[1:nrow(d)])
}
d <- panel_data(base() + geom_mosaic(expected = tab_g) +
                  geom_blank(data = once, inherit.aes = FALSE) +
                  facet_wrap(vars(g = factor(Sex))))[[1]]
stopifnot(calls == 1, nrow(d) > 0)

# ---- text over tiles of a mapped fill, and drawn alpha (F3, F4) ------------
txt_of <- function(...) {
  b <- ggplot_build(Reduce(`+`, c(list(...),
                                  list(geom_mosaic_text(expected = ~ Hair + Eye))),
                           base()))
  b$data[[length(b$data)]]
}
t_mapped <- function(...) geom_mosaic(expected = ~ Hair + Eye, ...)
# opaque white, then mapped fill: builds (the fill scale is discrete)
r <- txt_of(t_mapped(fill = "white", alpha = 1), t_mapped(aes(fill = Hair)))
stopifnot(nrow(r) == 16, all(r$colour == "black"))
# mapped fill under translucent navy: builds (what is under is unknown, so the
# labels are not shaded by residuals, and take the default colour)
r <- txt_of(t_mapped(aes(fill = Hair)), t_mapped(fill = "navy", alpha = 0.99))
stopifnot(nrow(r) == 16, all(r$colour == "black"))
# a colour with its own alpha: fully transparent #00000000 (alpha NA) is skipped
r <- txt_of(t_mapped(fill = "white", alpha = 1),
            t_mapped(fill = "#00000000", alpha = NA_real_))
stopifnot(nrow(r) == 16, all(r$colour == "black"))
r <- txt_of(t_mapped(fill = "#00000000", alpha = NA_real_))
stopifnot(nrow(r) == 16, all(r$colour == "black"))
# an alpha of 1 replaces the colour's own alpha: opaque black
r <- txt_of(t_mapped(fill = "#00000000", alpha = 1))
stopifnot(nrow(r) == 16, all(r$colour == "white"))
# a mapped alpha on navy tiles, mapped on the text too: seen per row
alphas <- scale_alpha_manual(values = c(Black = 1, Brown = 0.02, Red = 0.9,
                                        Blond = 0.05))
b <- ggplot_build(base() +
  geom_mosaic(aes(alpha = Hair), expected = ~ Hair + Eye, fill = "white", alpha = 1) +
  geom_mosaic(aes(alpha = Hair), expected = ~ Hair + Eye, fill = "navy") +
  geom_mosaic_text(aes(alpha = Hair), expected = ~ Hair + Eye) + alphas)
r <- b$data[[3]]
stopifnot(nrow(r) == 16, any(r$alpha >= 0.9), any(r$alpha <= 0.05),
          all(r$colour[r$alpha >= 0.9] == "white"),
          all(r$colour[r$alpha <= 0.05] == "black"))
# an invalid colour makes the background unknown, not the build fail
bad <- tryCatch(
  ggplot_build(base() + geom_mosaic(expected = ~ Hair + Eye, fill = "notacolour") +
                 geom_mosaic_text(expected = ~ Hair + Eye)),
  error = function(e) e)
stopifnot(!inherits(bad, "error"), nrow(bad$data[[2]]) == 16)

# ---- one text layer object used at two stacking positions (F5) -------------
lab <- geom_mosaic_text(expected = ~ Hair + Eye, as.label = TRUE)
b <- ggplot_build(base() +
  geom_mosaic(expected = ~ Hair + Eye, fill = "white", alpha = 1) + lab +
  geom_mosaic(expected = ~ Hair + Eye, fill = "navy", alpha = 1) + lab)
first <- b$data[[2]]
second <- b$data[[4]]
stopifnot(nrow(first) == 16, nrow(second) == 16,
          all(c("fill", "colour") %in% names(first)),
          all(c("fill", "colour") %in% names(second)),
          all(first$fill == "#FFFFFF"), all(first$colour == "black"),
          all(second$fill == "#000080"), all(second$colour == "white"))

# ---- the layer setting of ggplot2 (layout = "fixed" ...) (G1) --------------
# ggplot2 repeats the data of such a layer in every panel (or along the rows
# or columns of facet_grid()), so the table is not sliced by those facets: a
# table equal to the data then has residuals of 0 everywhere.
for (lay in c("fixed", "fixed_rows", "fixed_cols")) {
  d <- panel_data(base() + geom_mosaic(expected = HairEyeColor, layout = lay) +
                    facet_grid(Sex ~ Eye))[[1]]
  stopifnot(".residual" %in% names(d), nrow(d) > 0, max(abs(d$.residual)) < 1e-8)
}
for (table in list(HairEyeColor, margin.table(HairEyeColor, 1:2))) {
  d <- panel_data(base() + geom_mosaic(expected = table, layout = "fixed") +
                    facet_wrap(~ Sex))[[1]]
  stopifnot(isTRUE(all.equal(as.vector(tapply(d$.n, d$PANEL, sum)), c(592, 592))),
            isTRUE(all.equal(as.vector(tapply(d$.expected, d$PANEL, sum)),
                             c(592, 592))))
}
# an integer layout keeps the data in some panels only
for (panel in 1:2) {
  d <- panel_data(base() + geom_mosaic(expected = fit_by_sex, layout = panel) +
                    facet_wrap(~ Sex))[[1]]
  stopifnot(identical(unique(as.character(d$PANEL)), as.character(panel)),
            isTRUE(all.equal(sum(d$.expected), c(279, 313)[panel])),
            isTRUE(all.equal(sum(d$.n), c(279, 313)[panel])))
}

# ---- facet errors that are not a missing column are not swallowed (G2) -----
calls <- 0
limit <- Inf
facet_fn <- function(x) {
  calls <<- calls + 1
  if (calls > limit) stop("facet function failed")
  factor(x)
}
invisible(ggplot_build(base() + geom_mosaic() + facet_wrap(vars(g = facet_fn(Sex)))))
limit <- calls
calls <- 0
failed <- tryCatch(
  ggplot_build(base() + geom_mosaic(expected = tab_g) +
                 facet_wrap(vars(g = facet_fn(Sex)))),
  error = function(e) conditionMessage(e)
)
stopifnot(is.character(failed), grepl("facet function failed", failed, fixed = TRUE))

# ---- residual tiles need a continuous fill scale (G3) ----------------------
for (scale in list(scale_fill_brewer(), scale_fill_manual(values = "red"))) {
  msg <- err(ggplot_build(base() + geom_mosaic(expected = "independence") + scale))
  stopifnot(grepl("continuous fill scale", msg, fixed = TRUE))
}
msg <- err(ggplot_build(base() + geom_mosaic(aes(fill = Hair)) +
                          geom_mosaic(expected = "independence")))
stopifnot(grepl("continuous fill scale", msg, fixed = TRUE))
# ... a continuous one is fine, and so is a fixed fill
stopifnot(is.na(err(ggplot_build(
  base() + geom_mosaic(expected = "independence") + scale_fill_gradient2()))))
stopifnot(is.na(err(ggplot_build(
  base() + geom_mosaic(expected = "independence", fill = "white") +
    scale_fill_brewer()))))

# ---- a built plot can be built again (G4) ----------------------------------
stacked <- base() +
  geom_mosaic(expected = ~ Hair + Eye, fill = "white", alpha = 1) +
  geom_mosaic_text(expected = ~ Hair + Eye, as.label = TRUE) +
  geom_mosaic(expected = ~ Hair + Eye, fill = "navy", alpha = 1) +
  geom_mosaic_text(expected = ~ Hair + Eye, as.label = TRUE)
b1 <- ggplot_build(stacked)
b2 <- ggplot_build(b1$plot)
b3 <- ggplot_build(stacked)
stopifnot(all(b1$data[[2]]$fill == "#FFFFFF"), all(b1$data[[4]]$fill == "#000080"),
          identical(b1$data[[2]]$colour, b2$data[[2]]$colour),
          identical(b1$data[[4]]$colour, b2$data[[4]]$colour),
          identical(b1$data[[4]]$colour, b3$data[[4]]$colour),
          all(b2$data[[2]]$fill == "#FFFFFF"), all(b2$data[[4]]$fill == "#000080"))

# ---- the layer does not keep its data (G5) ---------------------------------
big_data <- function(d) {
  d$payload <- replicate(nrow(d), raw(65536), simplify = FALSE)
  d
}
faceted <- base() + geom_mosaic(data = big_data(hec), expected = tab_g) +
  facet_wrap(vars(g = factor(Sex)))
invisible(ggplot_build(faceted))
stopifnot(length(faceted$layers[[1]]$mosaic_facet_queue) == 0)
# not on an error either
failing <- base() + geom_mosaic(expected = fit2) + facet_wrap(~ Sex)
invisible(tryCatch(ggplot_build(failing), error = function(e) NULL))
stopifnot(length(failing$layers[[1]]$mosaic_facet_queue) == 0)

# ---- mapped alpha, as drawn (G6) -------------------------------------------
mapped_alpha <- function(top_fill, values, label = FALSE, under = geom_mosaic(
    expected = ~ Hair + Eye, fill = "white", alpha = 1)) {
  b <- ggplot_build(base() + under +
    geom_mosaic(aes(alpha = Hair), expected = ~ Hair + Eye, fill = top_fill) +
    geom_mosaic_text(aes(alpha = Hair), expected = ~ Hair + Eye, as.label = label) +
    scale_alpha_manual(values = values))
  list(tiles = b$data[[2]], text = b$data[[3]])
}
# (a) an NA alpha keeps the colour's own alpha: transparent; an alpha of 0 too
r <- mapped_alpha("#00000000",
                  c(Black = NA_real_, Brown = 1, Red = 0, Blond = 1))$text
stopifnot(nrow(r) == 16, "alpha" %in% names(r),
          any(is.na(r$alpha)), any(!is.na(r$alpha) & r$alpha == 1),
          all(r$colour[is.na(r$alpha) | r$alpha == 0] == "black"),
          all(r$colour[!is.na(r$alpha) & r$alpha == 1] == "white"))
# (b) opaque navy on residual tiles: navy wherever alpha is 1
r <- mapped_alpha("navy", rep(1, 4),
                  under = geom_mosaic(expected = ~ Hair + Eye))$text
stopifnot(nrow(r) == 16, all(r$colour == "white"))
# (c) label boxes: the opaque black that is seen, not the colour's own alpha
r <- mapped_alpha("#00000000", rep(1, 4), label = TRUE)$text
stopifnot(nrow(r) == 16, all(c("fill", "colour") %in% names(r)),
          all(r$fill == "#000000"), all(r$colour == "white"))
# partly transparent: boxes show what is under the tile
r <- mapped_alpha("#00000000", c(Black = 1, Brown = 0, Red = 1, Blond = 0),
                  label = TRUE)$text
stopifnot(all(r$fill[r$alpha == 1] == "#000000"),
          all(r$fill[r$alpha == 0] == "#FFFFFF"),
          all(r$colour[r$alpha == 1] == "white"),
          all(r$colour[r$alpha == 0] == "black"))

# ---- a layer object used twice keeps its own facet state (H1) --------------
total_by_panel <- function(d, column) as.vector(tapply(d[[column]], d$PANEL, sum))
once_twice <- panel_data(base() + {L <- geom_mosaic(expected = HairEyeColor, layout = "fixed")} +
                           L + facet_wrap(~ Sex))
stopifnot(isTRUE(all.equal(total_by_panel(once_twice[[1]], ".expected"), c(592, 592))),
          isTRUE(all.equal(total_by_panel(once_twice[[2]], ".expected"), c(592, 592))))
Lh <- geom_mosaic(data = hec2, expected = HairEyeColor)
once_twice <- panel_data(base() + Lh + Lh + facet_wrap(~ Sex))
stopifnot(isTRUE(all.equal(total_by_panel(once_twice[[2]], ".expected"), c(592, 592))))
Ls <- geom_mosaic(expected = fit_by_sex)
once_twice <- panel_data(base() + Ls + Ls + facet_wrap(~ Sex))
stopifnot(isTRUE(all.equal(total_by_panel(once_twice[[1]], ".expected"), c(279, 313))),
          isTRUE(all.equal(total_by_panel(once_twice[[2]], ".expected"), c(279, 313))))

# ---- a partial fixed layout with margins and a table (H2) ------------------
for (lay in c("fixed_rows", "fixed_cols")) {
  msg <- err(ggplot_build(base() + geom_mosaic(expected = HairEyeColor, layout = lay) +
                            facet_grid(Sex ~ Eye, margins = TRUE)))
  stopifnot(grepl("margins", msg, fixed = TRUE), grepl(lay, msg, fixed = TRUE))
  # a model is fine, and so is no margins
  stopifnot(is.na(err(ggplot_build(
    base() + geom_mosaic(expected = "independence", layout = lay) +
      facet_grid(Sex ~ Eye, margins = TRUE)))))
  stopifnot(is.na(err(ggplot_build(
    base() + geom_mosaic(expected = HairEyeColor, layout = lay) +
      facet_grid(Sex ~ Eye)))))
}
stopifnot(is.na(err(ggplot_build(
  base() + geom_mosaic(expected = HairEyeColor, layout = "fixed") +
    facet_grid(Sex ~ Eye, margins = TRUE)))))

# ---- a missing-column condition wrapped by case_when() (H3) ----------------
cw <- facet_wrap(vars(g = dplyr::case_when(Sex == "Male" ~ "Male", TRUE ~ "Female")))
d <- panel_data(base() + geom_mosaic(data = hec2, expected = HairEyeColor) + cw)[[1]]
stopifnot(isTRUE(all.equal(total_by_panel(d, ".expected"), c(592, 592))))
d <- panel_data(base() + geom_mosaic(expected = tab_g) + cw)[[1]]
stopifnot(isTRUE(all.equal(total_by_panel(d, ".expected"), c(313, 279))))  # Female first

# ---- tiles of mapped alpha: the same mapping, opaque rows, no training (H4, H5) ----
all_one <- scale_alpha_manual(values = rep(1, 8))
# (one mapping object: the same expression in the same environment)
a_hair <- aes(alpha = Hair)
a_eye <- aes(alpha = Eye)
tiles_over <- function(text_alpha, scale = all_one, text = TRUE, under_fixed = FALSE) {
  p <- base() +
    (if (under_fixed) {
      list(geom_mosaic(a_hair, expected = ~ Hair + Eye, fill = "white"))
    } else {
      list(geom_mosaic(expected = ~ Hair + Eye))
    }) +
    geom_mosaic(a_hair, expected = ~ Hair + Eye, fill = "navy")
  if (text) {
    p <- p + geom_mosaic_text(text_alpha, expected = ~ Hair + Eye, as.label = TRUE)
  }
  ggplot_build(p + scale)
}
# (a) over residual tiles
with_text <- tiles_over(a_hair)
without_text <- tiles_over(NULL, text = FALSE)
r <- with_text$data[[3]]
stopifnot(isTRUE(all.equal(with_text$plot$scales$get_scales("fill")$range$range,
                           without_text$plot$scales$get_scales("fill")$range$range)),
          nrow(r) == 16, all(c("fill", "colour") %in% names(r)),
          all(r$colour == "white"), all(r$fill == "#000080"))
# ... where some rows are transparent: unknown, black text on a white box
fade <- scale_alpha_manual(values = c(Black = 1, Brown = 0.3, Red = 1, Blond = 0.3))
r <- tiles_over(a_hair, fade)$data[[3]]
stopifnot(nrow(r) == 16, any(r$alpha == 1), any(r$alpha == 0.3),
          all(r$colour[r$alpha == 1] == "white"),
          all(r$fill[r$alpha == 1] == "#000080"),
          all(r$colour[r$alpha == 0.3] == "black"),
          all(r$fill[r$alpha == 0.3] == "white"))
stopifnot(isTRUE(all.equal(
  tiles_over(a_hair, fade)$plot$scales$get_scales("fill")$range$range,
  tiles_over(NULL, fade, text = FALSE)$plot$scales$get_scales("fill")$range$range)))
# (b) two fixed layers that both map alpha: the top one, opaque, is navy
r <- tiles_over(a_hair, under_fixed = TRUE)$data[[3]]
stopifnot(nrow(r) == 16, all(r$colour == "white"), all(r$fill == "#000080"))
# (c) the text maps another alpha: the tiles are not known
r <- tiles_over(a_eye)$data[[3]]
stopifnot(nrow(r) == 16, all(c("fill", "colour") %in% names(r)),
          all(r$colour == "black"), all(r$fill == "white"))
r <- tiles_over(NULL)$data[[3]]   # and no alpha mapping in the text at all
stopifnot(nrow(r) == 16, all(r$colour == "black"))

# ---- the queue of a layer: emptied by a build, reset by the next (H6, J1) --
heavy <- geom_mosaic(data = big_data(hec), expected = tab_g)
failed_build <- base() + geom_mosaic(expected = fit2) + heavy +
  facet_wrap(vars(g = factor(Sex)))
msg <- err(ggplot_build(failed_build))
stopifnot(grepl("needs a dimension", msg, fixed = TRUE))
# (the data wait in the queue, for a layer that did not get its turn ...)
stopifnot(length(heavy$mosaic_facet_queue) == 1)
# ... until the next build starts afresh
fixed_build <- base() + geom_mosaic(expected = tab_g) + heavy +
  facet_wrap(vars(g = factor(Sex)))
invisible(ggplot_build(fixed_build))
stopifnot(length(heavy$mosaic_facet_queue) == 0)

# ---- facets that reach columns by name strings (I1) ------------------------
for (value in list("none", NULL)) {
  assign("Sex", value, envir = globalenv())
  d <- panel_data(base() + geom_mosaic(expected = tab_g) +
                    facet_wrap(vars(g = get("Sex"))))[[1]]
  stopifnot(isTRUE(all.equal(total_by_panel(d, ".n"), c(279, 313))),
            isTRUE(all.equal(total_by_panel(d, ".expected"), c(279, 313))))
  rm("Sex", envir = globalenv())
}
d <- panel_data(base() + geom_mosaic(expected = tab_g) +
                  facet_wrap(vars(g = get("Sex"))))[[1]]   # no global at all
stopifnot(isTRUE(all.equal(total_by_panel(d, ".expected"), c(279, 313))))
var_name <- "Sex"   # (rlang resolves `.data[[var_name]]` to the column name)
d <- panel_data(base() + geom_mosaic(expected = fit_by_sex) +
                  facet_wrap(vars(.data[[var_name]])))[[1]]
stopifnot(isTRUE(all.equal(total_by_panel(d, ".expected"), c(279, 313))))
# a function that looks a column up by name, or one that reads the caller's frame
lookup <- base::get
assign("Sex", NULL, envir = globalenv())
by_key <- function(key) get(key, envir = parent.frame())
for (facet in list(facet_wrap(vars(g = lookup("Sex"))),
                   facet_wrap(vars(g = by_key("Sex"))))) {
  d <- panel_data(base() + geom_mosaic(expected = tab_g) + facet)[[1]]
  stopifnot(isTRUE(all.equal(total_by_panel(d, ".n"), c(279, 313))),
            isTRUE(all.equal(total_by_panel(d, ".expected"), c(279, 313))))
}
rm("Sex", envir = globalenv())

# ---- a formula-style facet by `.data[[nm]]` (J2) ---------------------------
nm <- "Sex"
d <- panel_data(base() + geom_mosaic(expected = HairEyeColor) +
                  facet_wrap(~ .data[[nm]]))[[1]]
stopifnot(isTRUE(all.equal(total_by_panel(d, ".expected"), c(279, 313))))

# ---- the same alpha mapping over different data (J3) -----------------------
opacity_aes <- aes(alpha = opacity)
clear_data <- transform(hec, opacity = "clear")
solid_data <- transform(hec, opacity = "solid")
clear_solid <- scale_alpha_manual(values = c(clear = 0, solid = 1))
b <- ggplot_build(ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(opacity_aes, data = clear_data, expected = ~ Hair + Eye, fill = "navy") +
  geom_mosaic_text(opacity_aes, data = solid_data, expected = ~ Hair + Eye,
                   as.label = TRUE) + clear_solid)
r <- b$data[[2]]
stopifnot(nrow(r) == 16, all(c("fill", "colour") %in% names(r)),
          all(r$colour == "black"), all(r$fill == "white"))
# with the very same data, the mapping is shared: transparent tiles, black text
b <- ggplot_build(ggplot(hec, aes(x = product(Hair, Eye), weight = Freq)) +
  geom_mosaic(opacity_aes, data = clear_data, expected = ~ Hair + Eye, fill = "navy") +
  geom_mosaic_text(opacity_aes, data = clear_data, expected = ~ Hair + Eye,
                   as.label = TRUE) + clear_solid)
stopifnot(all(b$data[[2]]$fill == "#FFFFFF"), all(b$data[[2]]$colour == "black"))

# ---- fixed and mapped alpha compose to the same colour (J4) ----------------
fixed_half <- ggplot_build(base() +
  geom_mosaic(expected = ~ Hair + Eye, fill = "black", alpha = 0.5) +
  geom_mosaic_text(expected = ~ Hair + Eye, as.label = TRUE))$data[[2]]
half <- scale_alpha_manual(values = rep(0.5, 4))
mapped_half <- ggplot_build(base() +
  geom_mosaic(a_hair, expected = ~ Hair + Eye, fill = "black") +
  geom_mosaic_text(a_hair, expected = ~ Hair + Eye, as.label = TRUE) +
  half)$data[[2]]
stopifnot(length(unique(fixed_half$fill)) == 1,
          identical(unique(fixed_half$fill), unique(mapped_half$fill)))

# ---- label boxes show the colour that is drawn (I2) ------------------------
box_of <- function(fill) {
  ggplot_build(base() + geom_mosaic(expected = ~ Hair + Eye, fill = fill, alpha = 0.15) +
    geom_mosaic_text(expected = ~ Hair + Eye, as.label = TRUE))$data[[2]]
}
b_black <- box_of("black")
b_alpha <- box_of("#00000080")
stopifnot(all(b_black$fill == "#D9D9D9"), all(b_alpha$fill == "#D9D9D9"),
          all(b_black$colour == "black"), all(b_alpha$colour == "black"))

# ---- a tile layer object used twice has panels for each occurrence (I3) ----
calls <- 0
by_call <- function(d) {
  calls <<- calls + 1
  subset(d, Sex == c("Male", "Female")[calls])
}
tile <- geom_mosaic(data = by_call, expected = ~ Hair + Eye, fill = "navy")
labels <- geom_mosaic_text(expected = ~ Hair + Eye, as.label = TRUE)
b <- suppressWarnings(ggplot_build(base() + tile + labels + tile + labels +
                                     facet_wrap(~ Sex)))
first <- b$data[[2]]
second <- b$data[[4]]
male <- levels(first$PANEL)[1]
female <- levels(first$PANEL)[2]
stopifnot(all(first$fill[first$PANEL == male] == "#333399"),
          all(first$fill[first$PANEL == female] != "#333399"),
          all(second$fill == "#333399"), all(second$colour == "white"))

# ---- the same alpha mapping needs the same environment (I4) ----------------
mk_aes <- function(v) aes(alpha = v)
off <- mk_aes("off")
on <- mk_aes("on")
levels_alpha <- scale_alpha_manual(values = c(off = 0, on = 1))
navy_text <- function(tile_aes, text_aes) {
  ggplot_build(base() +
    geom_mosaic(tile_aes, expected = ~ Hair + Eye, fill = "navy") +
    geom_mosaic_text(text_aes, expected = ~ Hair + Eye) +
    levels_alpha)$data[[2]]
}
different <- navy_text(off, on)           # same expression, other variable
stopifnot(nrow(different) == 16, all(different$colour == "black"))
same <- navy_text(on, on)
stopifnot(nrow(same) == 16, all(same$colour == "white"))

# ---- the random-number stream is left alone --------------------------------
set.seed(1)
a <- runif(1)
set.seed(1)
invisible(geom_mosaic(jitter = TRUE))
stopifnot(identical(a, runif(1)))
# no draws, no change, even when a layer is made with `seed = NA` explicitly
set.seed(1)
invisible(geom_mosaic(jitter = TRUE, seed = NA))
stopifnot(identical(a, runif(1)))
# no seed has been set at all: creating the layer does not create one
if (exists(".Random.seed", envir = globalenv())) {
  rm(".Random.seed", envir = globalenv())
}
invisible(geom_mosaic(jitter = TRUE))
stopifnot(!exists(".Random.seed", envir = globalenv(), inherits = FALSE))

# reproducible after set.seed(), and the points do not move on redraw
layer_seed <- function() {
  geom_mosaic(jitter = TRUE)$geom_params$seed
}
set.seed(42)
s1 <- layer_seed()
set.seed(42)
s2 <- layer_seed()
stopifnot(is.numeric(s1), !is.na(s1), identical(s1, s2))

collect_grobs <- function(grob) {
  result <- list(grob)
  for (children in list(grob$grobs, grob$children)) {
    if (!is.null(children)) {
      result <- c(result, unlist(lapply(children, collect_grobs), recursive = FALSE))
    }
  }
  result
}
point_xy <- function(plot) {
  g <- Filter(function(g) inherits(g, "points"), collect_grobs(ggplotGrob(plot)))
  stopifnot(length(g) == 1)
  list(x = as.numeric(g[[1]]$x), y = as.numeric(g[[1]]$y))
}
set.seed(7)
jittered <- base() + geom_mosaic(jitter = TRUE)
first <- point_xy(jittered)
runif(10)  # the user's random numbers between draws change nothing
second <- point_xy(jittered)
stopifnot(identical(first, second), length(first$x) == sum(hec$Freq))

# Box-Muller keeps a cached normal that .Random.seed does not hold: no draw at
# all may be made (C7)
box_muller <- function(with_layer) {
  set.seed(123, normal.kind = "Box-Muller")
  rnorm(1)   # an odd number of draws: a normal is cached
  if (with_layer) invisible(geom_mosaic(jitter = TRUE))
  rnorm(1)
}
bm_plain <- box_muller(FALSE)
bm_layer <- box_muller(TRUE)
RNGkind("Mersenne-Twister", "Inversion", "Rejection")
stopifnot(identical(bm_plain, bm_layer))
# the seed follows set.seed(), and differs for different seeds
seed_after <- function(n) {
  set.seed(n)
  geom_mosaic(jitter = TRUE)$geom_params$seed
}
stopifnot(identical(seed_after(1), seed_after(1)),
          !identical(seed_after(1), seed_after(2)),
          seed_after(1) >= 1)
# without .Random.seed: not created, and a valid seed
if (exists(".Random.seed", envir = globalenv())) {
  rm(".Random.seed", envir = globalenv())
}
no_state <- geom_mosaic(jitter = TRUE)$geom_params$seed
stopifnot(!exists(".Random.seed", envir = globalenv(), inherits = FALSE),
          is.numeric(no_state), !is.na(no_state), no_state >= 1)

cat("expected-table-facets: all checks passed\n")
