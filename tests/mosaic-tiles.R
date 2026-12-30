library(ggmosaic2)

ti <- as.data.frame(Titanic)
same <- function(a, b) isTRUE(all.equal(unname(a), unname(b)))
fails <- function(expr, pattern) {
  msg <- tryCatch({ expr; "" }, error = conditionMessage)
  grepl(pattern, msg, fixed = TRUE)
}
position <- c("xmin", "xmax", "ymin", "ymax", "x", "y")
counts <- c(".n", ".proportion", ".joint")

p <- ggplot(ti, aes(x = product(Survived, Class), weight = Freq, fill = Survived))

# names, and agreement with what is drawn
plot <- p + mosaic_settings(divider = mosaic("v"), offset = 0.02) + geom_mosaic()
tiles <- mosaic_tiles(plot)
drawn <- layer_data(plot)
stopifnot(
  identical(names(tiles), c("Survived", "Class", position, counts)),
  nrow(tiles) == 8,
  same(tiles[position[1:4]], drawn[position[1:4]]),
  same(tiles$x, (drawn$xmin + drawn$xmax) / 2),
  same(tiles$.n, drawn$.n),
  identical(levels(tiles$Class), c("1st", "2nd", "3rd", "Crew"))
)

# a model adds expected frequencies and residuals
m <- mosaic_tiles(p + geom_mosaic(expected = "independence"))
chi <- chisq.test(margin.table(Titanic, c("Survived", "Class")))
at <- cbind(as.character(m$Survived), as.character(m$Class))
stopifnot(
  identical(names(m), c("Survived", "Class", position, counts, ".expected", ".residual")),
  same(m$.expected, chi$expected[at]),
  isTRUE(all.equal(m$.residual, unname(chi$residuals[at]), tolerance = 1e-5))
)

# facets and conds
f <- mosaic_tiles(p + geom_mosaic(aes(conds = product(Age))) +
                    facet_mosaic_grid(cols = vars(Sex)))
cells <- merge(f, ti, by = c("Sex", "Survived", "Class", "Age"))
stopifnot(
  identical(names(f)[1:4], c("Sex", "Survived", "Class", "Age")),
  nrow(cells) == 32, same(cells$.n, cells$Freq)
)
w <- mosaic_tiles(p + geom_mosaic() + facet_wrap(~ Sex + Age))
stopifnot(identical(names(w)[1:4], c("Sex", "Age", "Survived", "Class")),
          nrow(w) == 32)

# expressions keep their text; names in use get a suffix
e <- mosaic_tiles(ggplot(mtcars, aes(x = product(factor(gear)), fill = factor(cyl))) +
                    geom_mosaic())
stopifnot(all(c("factor(gear)", "factor(cyl)") %in% names(e)), sum(e$.n) == 32)
named_x <- setNames(ti, c("x", "Sex", "Age", "Survived", "Freq"))
n <- mosaic_tiles(ggplot(named_x, aes(x = product(Survived, x), weight = Freq)) +
                    geom_mosaic())
stopifnot(identical(names(n)[1:2], c("Survived", "x.1")), is.numeric(n$x),
          !anyDuplicated(names(n)))

# choice of layer
two <- p + geom_mosaic_jitter() + geom_mosaic() +
  geom_mosaic(aes(x = product(Survived, Sex)))
stopifnot(
  "Class" %in% names(mosaic_tiles(two)),
  "Sex" %in% names(mosaic_tiles(two, layer = 3)),
  fails(mosaic_tiles(two, layer = 1), "Tile layers: 2, 3"),
  fails(mosaic_tiles(two, layer = 4), "one of the plot's 3 layers"),
  fails(mosaic_tiles(ggplot(ti, aes(Class)) + geom_bar()), "no mosaic tile layer"),
  fails(mosaic_tiles(ti), "must be a ggplot")
)

# usable as the data of another layer, in a faceted plot, which is unchanged
faceted <- p + geom_mosaic() + facet_mosaic_grid(cols = vars(Sex))
ft <- mosaic_tiles(faceted)
labelled <- faceted + geom_text(aes(x = x, y = y, label = .n), data = ft,
                                inherit.aes = FALSE)
stopifnot(
  same(layer_data(labelled, 2)$x, ft$x),
  identical(as.integer(layer_data(labelled, 2)$PANEL), as.integer(ft$Sex)),
  length(faceted$layers) == 1
)
