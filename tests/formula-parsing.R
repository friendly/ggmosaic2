library(ggmosaic2)
library(ggplot2)

# Formulas for `expected`: numbers are variable positions and `.` is all the
# variables, as in MASS::loglm(); computed variables are left alone.

same <- function(a, b) isTRUE(all.equal(a, b, check.attributes = FALSE))
fit_of <- function(plot) {
  d <- layer_data(plot)
  d[order(d$ymin, d$xmin), c(".expected", ".residual")]
}

# ---- numbers inside computed variables are not variable positions ----------
indep <- ggplot(mtcars, aes(x = product(cut(mpg, 3), gear))) +
  geom_mosaic(expected = "independence")
cut_model <- ggplot(mtcars, aes(x = product(cut(mpg, 3), gear))) +
  geom_mosaic(expected = ~ cut(mpg, 3) + gear)
stopifnot(same(fit_of(cut_model), fit_of(indep)))

indep <- ggplot(mtcars, aes(x = product(factor(cyl == 4), gear))) +
  geom_mosaic(expected = "independence")
cmp_model <- ggplot(mtcars, aes(x = product(factor(cyl == 4), gear))) +
  geom_mosaic(expected = ~ factor(cyl == 4) + gear)
stopifnot(same(fit_of(cmp_model), fit_of(indep)))

# ... and positions still work next to them
by_position <- ggplot(mtcars, aes(x = product(cut(mpg, 3), gear))) +
  geom_mosaic(expected = ~ 1 + 2)
stopifnot(same(fit_of(by_position), fit_of(cut_model)))

# ---- positional formulas equal their named versions in a layer ---------------
hec <- as.data.frame(HairEyeColor)
base <- ggplot(hec, aes(x = product(Hair, Eye, Sex), weight = Freq))
layer_fit <- function(expected) fit_of(base + geom_mosaic(expected = expected))
stopifnot(
  same(layer_fit(~ 1 + 2 + 3), layer_fit(~ Hair + Eye + Sex)),
  same(layer_fit(~ 1 * 2 + 3), layer_fit(~ Hair * Eye + Sex)),
  same(layer_fit(~ (1 + 2 + 3)^2), layer_fit(~ (Hair + Eye + Sex)^2)),
  same(layer_fit(~ 1), layer_fit(~ Hair)),
  same(layer_fit(~ 1:2 + 3), layer_fit(~ Hair:Eye + Sex)),
  # an exponent is never a variable position
  same(layer_fit(~ (1 + 2 + 3)^3), layer_fit("saturated"))
)

# Out-of-range positions are an error (reported as a warning by the layer)
msg <- tryCatch(layer_data(base + geom_mosaic(expected = ~ 1 + 4)),
                warning = function(w) conditionMessage(w))
stopifnot(is.character(msg),
          grepl("variable 4, but the mosaic has 3 variables", msg, fixed = TRUE))

# ---- `.` in a layer ---------------------------------------------------------
stopifnot(
  same(layer_fit(~ .^2), layer_fit(~ (Hair + Eye + Sex)^2)),
  same(layer_fit(~ .^1), layer_fit("independence")),
  same(layer_fit(~ .), layer_fit("independence")),
  same(layer_fit(~ .^3), layer_fit("saturated")),
  same(layer_fit(~ .^3 - 1:2:3), layer_fit(~ (Hair + Eye + Sex)^2)),
  # `. - 1` drops the first variable's main effect (position 1 is Hair)
  same(layer_fit(~ . - 1), layer_fit(~ Eye + Sex)),
  # subtraction by name cancels the terms that `.` and positions expand to
  same(layer_fit(~ . - Hair), layer_fit(~ Eye + Sex)),
  same(layer_fit(~ . - Hair), layer_fit(~ . - 1)),
  same(layer_fit(~ .^2 - Hair:Eye),
       layer_fit(~ Hair + Eye + Sex + Hair:Sex + Eye:Sex)),
  same(layer_fit(~ .^2 - 1:2), layer_fit(~ .^2 - Hair:Eye)),
  same(layer_fit(~ 1*2*3 - Hair:Eye:Sex), layer_fit(~ .^2)),
  # a mix of names, positions and `.`
  same(layer_fit(~ . + Hair:2), layer_fit(~ Hair + Eye + Sex + Hair:Eye)),
  same(layer_fit(~ 1:Eye + .), layer_fit(~ Hair + Eye + Sex + Hair:Eye)),
  same(layer_fit(~ .^2 - 1:Eye + Sex:3), layer_fit(~ Hair + Eye + Sex +
                                                      Hair:Sex + Eye:Sex))
)
# `. - Hair` is not the same model as `.`
stopifnot(!same(layer_fit(~ . - Hair), layer_fit(~ .)))

# ---- qualified computed variables (`::` is not a term separator) ----------
indep <- ggplot(mtcars, aes(x = product(base::factor(cyl == 4), gear))) +
  geom_mosaic(expected = "independence")
qualified <- ggplot(mtcars, aes(x = product(base::factor(cyl == 4), gear))) +
  geom_mosaic(expected = ~ base::factor(cyl == 4) + gear)
stopifnot(same(fit_of(qualified), fit_of(indep)))
qualified_dot <- ggplot(mtcars, aes(x = product(base::factor(cyl == 4), gear))) +
  geom_mosaic(expected = ~ . - gear)
stopifnot(same(fit_of(qualified_dot),
               fit_of(ggplot(mtcars, aes(x = product(base::factor(cyl == 4), gear))) +
                        geom_mosaic(expected = ~ 1))))

# An unknown variable is reported
msg <- tryCatch(layer_data(base + geom_mosaic(expected = ~ Hair + Colour)),
                warning = function(w) conditionMessage(w))
stopifnot(is.character(msg), grepl("Variable 'Colour' in formula not found",
                                   msg, fixed = TRUE))

# ---- numbers and `.` in ipf_steps() -------------------------------------------
ipf_same <- function(a, b) {
  same(a$fits, b$fits) && identical(a$margins, b$margins) &&
    same(a$steps, b$steps)
}
stopifnot(
  ipf_same(ipf_steps(HairEyeColor, ~ 1 * 2 + 3),
           ipf_steps(HairEyeColor, ~ Hair * Eye + Sex)),
  ipf_same(ipf_steps(HairEyeColor, ~ (1 + 2 + 3)^2),
           ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)),
  ipf_same(ipf_steps(HairEyeColor, ~ .^2),
           ipf_steps(HairEyeColor, ~ (Hair + Eye + Sex)^2)),
  ipf_same(ipf_steps(HairEyeColor, ~ .),
           ipf_steps(HairEyeColor, ~ Hair + Eye + Sex)),
  ipf_same(ipf_steps(HairEyeColor, ~ .^3),
           ipf_steps(HairEyeColor, ~ Hair * Eye * Sex))
)
stopifnot(identical(ipf_steps(HairEyeColor, ~ .)$margins,
                    list("Hair", "Eye", "Sex")),
          identical(ipf_steps(HairEyeColor, ~ .^3)$margins,
                    list(c("Hair", "Eye", "Sex"))))

# Dimension names that are not syntactic
tab <- HairEyeColor
names(dimnames(tab)) <- c("Hair Colour", "Eye", "Sex")
stopifnot(
  identical(ipf_steps(tab, ~ .^2)$margins,
            list(c("Hair Colour", "Eye"), c("Hair Colour", "Sex"),
                 c("Eye", "Sex"))),
  ipf_same(ipf_steps(tab, ~ .^2), ipf_steps(tab, ~ 1:2 + 1:3 + 2:3))
)

# The error message fits the caller
err <- try(ipf_steps(HairEyeColor, ~ 1 + 4), silent = TRUE)
stopifnot(inherits(err, "try-error"),
          grepl("table has 3 dimensions", err, fixed = TRUE),
          !grepl("expected = ", err, fixed = TRUE))

# ---- long expressions that share an abbreviated label ----------------------
# rlang::as_label() cuts long calls to "factor(...)": two such variables have
# the same label, so a formula must not guess which one is meant.
long_expr <- function(v) {
  substitute(
    factor(cyl == V, labels = c("this is a long label for a negative response",
                                "this is a long label for a positive response")),
    list(V = v)
  )
}
x4 <- long_expr(4)
x6 <- long_expr(6)
stopifnot(identical(rlang::as_label(x4), rlang::as_label(x6)))
long_plot <- ggplot(mtcars, aes(x = product(!!x4, !!x6)))
long_fit <- function(expected) fit_of(long_plot + geom_mosaic(expected = expected))

# Named: an error, not a silent choice of the first variable
for (e in list(x4, x6)) {
  msg <- tryCatch(long_fit(rlang::new_formula(NULL, e)),
                  warning = function(w) conditionMessage(w))
  stopifnot(is.character(msg), grepl("by position", msg, fixed = TRUE))
}
msg <- tryCatch(long_fit(rlang::new_formula(NULL, call("-", quote(.), x6))),
                warning = function(w) conditionMessage(w))
stopifnot(is.character(msg), grepl("by position", msg, fixed = TRUE))

# By position (and with `.`): the right variable
mt <- mtcars
mt$a <- eval(x4, mt)
mt$b <- eval(x6, mt)
short_fit <- function(expected) {
  fit_of(ggplot(mt, aes(x = product(a, b))) + geom_mosaic(expected = expected))
}
stopifnot(
  same(long_fit(~ 1), short_fit(~ a)),
  same(long_fit(~ 2), short_fit(~ b)),
  !same(long_fit(~ 1), long_fit(~ 2)),
  same(long_fit(~ . - 1), short_fit(~ b)),
  same(long_fit(~ 1 + 2), short_fit("independence"))
)

# A long expression that is not shared is still abbreviated, so it is read by
# position too
single <- ggplot(mtcars, aes(x = product(!!x4, gear)))
msg <- tryCatch(layer_data(single + geom_mosaic(expected = rlang::new_formula(NULL, call("+", x4, quote(gear))))),
                warning = function(w) conditionMessage(w))
stopifnot(is.character(msg), grepl("by position", msg, fixed = TRUE))
single_fit <- fit_of(single + geom_mosaic(expected = ~ 1 + 2))
stopifnot(same(single_fit,
               fit_of(single + geom_mosaic(expected = "independence"))))

# ---- names that contain dots are not abbreviations ----------------------------
# (read.csv() turns "Eye - colour" into Eye...colour)
dotted <- hec
names(dotted)[names(dotted) == "Eye"] <- "Eye...colour"
dotted_plot <- ggplot(dotted, aes(x = product(Hair, Eye...colour), weight = Freq))
dotted_fit <- function(expected) {
  fit_of(dotted_plot + geom_mosaic(expected = expected))
}
stopifnot(
  same(dotted_fit(~ Hair + Eye...colour), dotted_fit("independence")),
  same(dotted_fit(~ Hair * Eye...colour), dotted_fit("saturated")),
  same(dotted_fit(~ . - Eye...colour), dotted_fit(~ Hair))
)
dotted2 <- hec
names(dotted2)[names(dotted2) == "Hair"] <- "hair...type"
dotted2_plot <- ggplot(dotted2, aes(x = product(hair...type, Eye), weight = Freq))
stopifnot(
  same(fit_of(dotted2_plot + geom_mosaic(expected = ~ hair...type + Eye)),
       fit_of(dotted2_plot + geom_mosaic(expected = "independence")))
)

# ---- redundant parentheses around a variable ----------------------------------
paren_fit <- function(x, expected) {
  fit_of(ggplot(mtcars, aes(x = product(!!x, gear))) +
           geom_mosaic(expected = expected))
}
paren_cut <- quote((cut(mpg, 3)))
indep_cut <- paren_fit(quote(cut(mpg, 3)), "independence")
stopifnot(
  # parentheses in the mapping, in the formula, or in both
  same(paren_fit(paren_cut, ~ (cut(mpg, 3)) + gear), indep_cut),
  same(paren_fit(paren_cut, ~ cut(mpg, 3) + gear), indep_cut),
  same(paren_fit(quote(cut(mpg, 3)), ~ (cut(mpg, 3)) + gear), indep_cut),
  same(paren_fit(quote(((cut(mpg, 3)))), ~ (((cut(mpg, 3)))) + (gear)), indep_cut),
  same(paren_fit(paren_cut, ~ . - gear), paren_fit(paren_cut, ~ 1)),
  same(paren_fit(paren_cut, ~ . - (cut(mpg, 3))), paren_fit(paren_cut, ~ gear)),
  # I() is a call to I, matched as the variable when it is the whole label
  same(paren_fit(quote(I(cyl == 4)), ~ I(cyl == 4) + gear),
       paren_fit(quote(I(cyl == 4)), "independence")),
  same(paren_fit(quote((I(cyl == 4))), ~ I(cyl == 4) + gear),
       paren_fit(quote(I(cyl == 4)), "independence")),
  same(paren_fit(quote(I(cyl == 4)), ~ (I(cyl == 4)) + gear),
       paren_fit(quote(I(cyl == 4)), "independence"))
)

# ---- a column whose name is itself parenthesised ----------------------------
# The label of a backticked name "(Hair)" looks like a wrapped symbol, but it
# is the column's name: it must be matched as it is, and `Hair` is not it.
paren_col <- hec
names(paren_col)[names(paren_col) == "Hair"] <- "(Hair)"
paren_col_plot <- ggplot(paren_col, aes(x = product(`(Hair)`, Eye), weight = Freq))
paren_col_data <- function(expected) {
  tryCatch(fit_of(paren_col_plot + geom_mosaic(expected = expected)),
           warning = function(w) conditionMessage(w))
}
stopifnot(
  same(paren_col_data(~ `(Hair)` + Eye), paren_col_data("independence")),
  same(paren_col_data(~ `(Hair)` * Eye), paren_col_data("saturated")),
  same(paren_col_data(~ . - Eye), paren_col_data(~ 1))
)
msg <- paren_col_data(~ Hair + Eye)
stopifnot(is.character(msg), grepl("Variable 'Hair' in formula not found", msg,
                                   fixed = TRUE))

# A parenthesised symbol in the mapping is labelled "(cyl)": it is matched by
# that exact text, which `(cyl)` in the formula gives
cyl_fit <- function(expected) {
  fit_of(ggplot(mtcars, aes(x = product((cyl), gear))) +
           geom_mosaic(expected = expected))
}
stopifnot(same(cyl_fit(~ (cyl) + gear), cyl_fit("independence")),
          same(cyl_fit(~ 1 + 2), cyl_fit("independence")))

cat("formula-parsing: all tests passed\n")
