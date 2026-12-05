library(ggmosaic2)

# ipf_steps() reaches the same fit as loglin()/loglm(), with the same margins
# (loglm order) and number of cycles
models <- list(~ Hair + Eye + Sex, ~ Hair * Eye + Sex, ~ Hair * Sex + Eye * Sex,
               ~ (Hair + Eye + Sex)^2, ~ (1 + 2 + 3)^2, ~ Hair * Eye * Sex)
for (m in models) {
  s <- ipf_steps(HairEyeColor, m)
  ref <- MASS::loglm(m, HairEyeColor, fitted = TRUE)
  final <- s$fits[[length(s$fits)]]
  stopifnot(
    inherits(s, "ipf_steps"), s$converged,
    max(abs(final - fitted(ref))) < 1e-8,
    abs(s$steps$G2[nrow(s$steps)] - ref$lrt) < 1e-8,
    nrow(s$steps) == 1 + s$cycles * length(s$margins),
    length(s$fits) == nrow(s$steps)
  )
}

s <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
stopifnot(
  identical(s$margins, list(c("Hair", "Eye"), c("Hair", "Sex"), c("Eye", "Sex"))),
  identical(s$steps$margin[2:4], c("Hair:Eye", "Hair:Sex", "Eye:Sex")),
  # step 0: all cells equal, same total
  all(s$fits[[1]] == sum(HairEyeColor) / 32),
  # after step 1 the Hair x Eye margin is fitted exactly
  max(abs(margin.table(s$fits[[2]], 1:2) - margin.table(HairEyeColor, 1:2))) < 1e-8,
  # G2 never increases
  all(diff(s$steps$G2) <= 1e-8),
  ggmosaic2:::ipf_visible_cycles(s) == 2L,
  # fits keep the table's dimnames, so geom_mosaic(expected = ) can use them
  identical(dimnames(s$fits[[5]]), dimnames(HairEyeColor))
)

# margins as a list, as for loglin(); names or numbers
s2 <- ipf_steps(HairEyeColor, list(c("Hair", "Eye"), c(1, 3), c(2, 3)))
stopifnot(isTRUE(all.equal(s2$fits[[length(s2$fits)]], s$fits[[length(s$fits)]])))

# equal-probability model: start only
s0 <- ipf_steps(HairEyeColor, list())
stopifnot(nrow(s0$steps) == 1, s0$converged)

# errors
stopifnot(inherits(try(ipf_steps(HairEyeColor, ~ Hair + Colour), silent = TRUE), "try-error"),
          inherits(try(ipf_steps(unname(matrix(1:4, 2)), ~ 1 + 2), silent = TRUE), "try-error"))

# a step drawn with geom_mosaic(): tile areas follow the step's fit
hec <- as.data.frame(HairEyeColor)
d <- layer_data(ggplot(hec, aes(x = product(Sex, Hair, Eye), weight = Freq)) +
                  geom_mosaic(expected = s$fits[[2]], area = "expected"))
stopifnot(isTRUE(all.equal(sum(d$.expected), sum(HairEyeColor))),
          isTRUE(all.equal(sort(d$.expected), sort(as.vector(s$fits[[2]])))))

# a zero margin: cells fitted as 0 add nothing to X2 (no 0/0), and the fit
# still matches loglm(). (loglm()'s own Pearson statistic is NaN here, so
# compare with X2 summed over the cells it fits as nonzero.)
tz <- HairEyeColor; tz["Red", , ] <- 0
sz <- ipf_steps(tz, ~ Hair * Eye + Sex)
refz <- MASS::loglm(~ Hair * Eye + Sex, tz, fitted = TRUE)
fz <- fitted(refz)
stopifnot(
  all(is.finite(sz$steps$X2)), all(is.finite(sz$steps$G2)),
  max(abs(sz$fits[[length(sz$fits)]] - fz)) < 1e-8,
  abs(sz$steps$X2[nrow(sz$steps)] - sum(((tz - fz)^2 / fz)[fz > 0])) < 1e-8,
  abs(sz$steps$G2[nrow(sz$steps)] - refz$lrt) < 1e-8
)

# data frames and two-sided formulas give the same fit as the table
ref <- ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)
same_fit <- function(s) {
  isTRUE(all.equal(s$fits[[length(s$fits)]], ref$fits[[length(ref$fits)]])) &&
    identical(s$steps$margin, ref$steps$margin)
}
hec <- as.data.frame(HairEyeColor)
cases <- hec[rep(seq_len(nrow(hec)), hec$Freq), c("Hair", "Eye", "Sex")]
counts <- setNames(hec, c("Hair", "Eye", "Sex", "n"))
stopifnot(
  same_fit(ipf_steps(HairEyeColor, Freq ~ (Hair + Eye + Sex)^2)),  # response ignored
  same_fit(ipf_steps(hec, ~ (Hair + Eye + Sex)^2)),                # Freq column
  same_fit(ipf_steps(hec, Freq ~ (Hair + Eye + Sex)^2)),
  same_fit(ipf_steps(hec, ~ (1 + 2 + 3)^2)),                       # positions
  same_fit(ipf_steps(counts, n ~ (Hair + Eye + Sex)^2)),           # named counts
  same_fit(ipf_steps(cases, ~ (Hair + Eye + Sex)^2)),              # case form
  same_fit(ipf_steps(hec, list(c("Hair", "Eye"), c("Hair", "Sex"), c("Eye", "Sex")))),
  identical(class(ipf_steps(hec, ~ Hair + Eye)$table), "table")
)

# errors name ipf_steps()'s own arguments
err <- function(expr) tryCatch({expr; ""}, error = conditionMessage)
stopifnot(
  grepl("`formula` refers to variable 0", err(ipf_steps(HairEyeColor, ~ 0))),
  grepl("formula = list()", err(ipf_steps(HairEyeColor, ~ 4)), fixed = TRUE),
  grepl("column of counts", err(ipf_steps(hec, Count ~ Hair + Eye)))
)

# old-style internal names lose their whole prefix
stopifnot(identical(
  ggmosaic2:::strip_mosaic_prefix(c("x__Hair", "x__fill__Hair", "x__alpha__Eye", "conds1__Sex")),
  c("Hair", "Hair", "Eye", "Sex")
))

# a zero in an observed margin gives zero fitted cells: X2 is computed over
# the cells with a positive fit (as G2 is), not NaN
t2 <- HairEyeColor
t2["Blond", , ] <- 0
sz <- ipf_steps(t2, ~ Hair + Eye + Sex)
last <- sz$fits[[length(sz$fits)]]
stopifnot(
  any(last == 0),
  all(is.finite(sz$steps$X2)), all(is.finite(sz$steps$G2)),
  isTRUE(all.equal(sz$steps$X2[nrow(sz$steps)],
                   sum((t2[last > 0] - last[last > 0])^2 / last[last > 0])))
)
