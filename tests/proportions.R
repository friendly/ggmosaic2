library(ggmosaic2)

ti <- as.data.frame(Titanic)
same <- function(a, b) isTRUE(all.equal(unname(a), unname(b)))

# prodcalc(): two variables, against prop.table() -------------------------
tab <- margin.table(Titanic, c("Survived", "Class"))
res <- prodcalc(ti, Freq ~ Survived + Class)
inner <- subset(res, level == 2)
at <- cbind(as.character(inner$Survived), as.character(inner$Class))
stopifnot(
  same(inner$.proportion, prop.table(tab, 2)[at]),
  same(inner$.joint, prop.table(tab)[at]),
  # the outer levels have none
  all(is.na(subset(res, level == 1)[c(".proportion", ".joint")]))
)

# one variable: both are proportions of the total
one <- prodcalc(ti, Freq ~ Class)
stopifnot(same(one$.proportion, one$.joint), same(sum(one$.joint), 1))

# three variables, and conds: the innermost given all the others. Parents with
# no observations (children in the crew) give NA, not NaN.
tab3 <- margin.table(Titanic, c("Survived", "Class", "Age"))
for (f in list(Freq ~ Survived + Class + Age, Freq ~ Survived + Class | Age)) {
  r3 <- prodcalc(ti, f)
  r3 <- r3[r3$level == max(r3$level), ]
  at <- cbind(as.character(r3$Survived), as.character(r3$Class), as.character(r3$Age))
  expected <- prop.table(tab3, 2:3)[at]
  empty <- r3$Class == "Crew" & r3$Age == "Child"
  stopifnot(
    sum(empty) == 2,
    all(is.na(r3$.proportion[empty])), !any(is.nan(r3$.proportion)),
    same(r3$.proportion[!empty], expected[!empty]),
    same(r3$.joint, prop.table(tab3)[at])
  )
}

# observed proportions, whatever the areas show
ex <- prodcalc(ti, Freq ~ Survived + Class, expected = "independence",
               area = "expected")
ex <- subset(ex, level == 2)
at <- cbind(as.character(ex$Survived), as.character(ex$Class))
stopifnot(same(ex$.proportion, prop.table(tab, 2)[at]))

# missing categories count in the totals only if they are drawn
miss <- data.frame(A = c("x", "x", "y", NA), B = c("u", "v", "u", "u"), n = 1:4)
keep <- subset(prodcalc(miss, n ~ A + B), level == 2)
drop <- subset(prodcalc(miss, n ~ A + B, na.rm = TRUE), level == 2)
xu <- function(d) d[d$A %in% "x" & d$B == "u", ]
stopifnot(
  same(xu(keep)$.proportion, 1 / 8), same(xu(keep)$.joint, 1 / 10),
  same(xu(drop)$.proportion, 1 / 4), same(xu(drop)$.joint, 1 / 6),
  same(sum(drop$.joint), 1),
  all(is.na(subset(prodcalc(miss, n ~ A + B), level == 1)$.proportion))
)

# In plots: per panel, and usable in after_stat() -------------------------
p <- ggplot(ti, aes(x = product(Survived, Class), weight = Freq, fill = Survived))
d <- layer_data(p + geom_mosaic() + facet_mosaic_grid(cols = vars(Sex)))
stopifnot(same(as.vector(tapply(d$.joint, d$PANEL, sum)), c(1, 1)))

a <- layer_data(p + geom_mosaic(aes(alpha = after_stat(.proportion))) +
                  scale_alpha_identity())
stopifnot(nrow(a) == 8, same(as.numeric(a$alpha), a$.proportion))

# after_stat() and after_scale() do not split the tiles, for any aesthetic
base <- ggplot(ti, aes(x = product(Survived, Class), weight = Freq))
s <- layer_data(base + geom_mosaic(aes(fill = after_stat(.proportion))))
stopifnot(nrow(s) == 8, length(unique(s$fill)) == 8)
o <- layer_data(p + geom_mosaic(aes(colour = after_scale(fill))))
stopifnot(nrow(o) == 8, identical(o$colour, o$fill))
# with a model, a computed colour replaces the residual outline colours
r <- layer_data(base + geom_mosaic(
  aes(colour = after_stat(ifelse(abs(.residual) > 4, "red", "grey"))),
  expected = "independence") + scale_colour_identity() + scale_fill_residual())
stopifnot(identical(r$colour, ifelse(abs(r$.residual) > 4, "red", "grey")),
          !".outline_colour" %in% names(r))

# a variable mapped only to fill is the innermost split
fill_only <- layer_data(ggplot(ti, aes(x = product(Class), weight = Freq,
                                       fill = Survived)) + geom_mosaic())
stopifnot(same(sort(fill_only$.proportion), sort(as.vector(prop.table(tab, 2)))))

# Labels -------------------------------------------------------------------
labels_of <- function(plot) {
  found <- character()
  walk <- function(g) {
    if (inherits(g, "text")) found <<- c(found, as.character(g$label))
    for (child in g$children) walk(child)
  }
  walk(layer_grob(plot, 2)[[1]])
  sort(found)
}
text <- function(...) labels_of(p + geom_mosaic() + geom_mosaic_text(...))
cond <- as.vector(prop.table(tab, 2))
joint <- as.vector(prop.table(tab))
stopifnot(
  identical(text(display_values = "proportion"), sort(sprintf("%.1f%%", 100 * cond))),
  identical(text(display_values = "joint"), sort(sprintf("%.1f%%", 100 * joint))),
  identical(text(display_values = "proportion", format_digits = 0),
            sort(sprintf("%.0f%%", 100 * cond))),
  identical(text(display_values = "proportion", percent = FALSE),
            sort(sprintf("%.3f", cond))),
  identical(text(display_values = "proportion", percent = FALSE, format_digits = 0),
            sort(sprintf("%.2f", cond))),
  identical(ggmosaic2:::format_proportion(c(0.5, NA)), c("50.0%", ""))
)
bad <- tryCatch(geom_mosaic_text(percent = NA), error = conditionMessage)
stopifnot(identical(bad, "`percent` must be TRUE or FALSE."))
