# Fitting and visualizing loglinear models with ggmosaic2

``` r

library(vcdExtra)
library(ggmosaic2)
theme_set(theme_mosaic(base_size = 11))
```

## Fit, look, revise

The vignette [ggmosaic and Loglinear
Models](https://friendly.github.io/ggmosaic2/articles/loglinear-models.md)
shows how to shade a mosaic by the residuals from a model. This assumes
you already have one that you want to visualize in a mosaic plot. But,
where did that model come from? How can you revise it to make it fit
better?

This vignette is about the process of using such plots in an *analysis*,
where there is seldom just one model. You specify a model, fit it,
compare it with others, look at what it fails to explain, and revise.
However loglinear models require a different set of tools than models
fit using [`lm()`](https://rdrr.io/r/stats/lm.html), so it may be useful
to see how the ones for frequency tables can be used collectively.

![Diagram of the steps in an analysis. Specify leads to Fit, and Fit to
Compare or directly to Look. Compare leads to Look, asking where the
model fails, or back to Specify, to add or drop a term. Look leads back
to Specify, asking what is missing.](fig/analysis-cycle.png)

As the diagram shows, this is not a fixed sequence. You might look at
the residuals in a table as soon as you have fitted a model, or go
straight from a comparison to adding or dropping a term. The path in red
is the one followed most often here: see where a model fails, and let
that suggest what is missing.

Test statistics and mosaics do different jobs in this cycle. The
likelihood-ratio statistic, G², says *whether* a model fits. The mosaic
shows *where* it does not, and often suggests what to try next.

The work is divided between packages that make this work easier:

| Task | Tools |
|:---|:---|
| Specify | formulas; [`joint()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html), [`conditional()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html), [`mutual()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html) and others in `vcdExtra` |
| Fit | [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html), `glm(family = poisson)` |
| Compare | [`glmlist()`](https://friendly.github.io/vcdExtra/reference/glmlist.html) and [`LRstats()`](https://friendly.github.io/vcdExtra/reference/LRstats.html) in `vcdExtra`; [`anova()`](https://rdrr.io/r/stats/anova.html) |
| Look | `geom_mosaic(expected = )` in `ggmosaic2` |

The main point is that **any model for frequencies that R can fit can be
drawn**. The `expected` argument takes a formula, but it also takes a
*fitted model*, from [`glm()`](https://rdrr.io/r/stats/glm.html),
[`gnm()`](https://rdrr.io/pkg/gnm/man/gnm.html) or `loglm()`, or just a
*table of fitted frequencies*, wherever they came from. For the
statistical theory, see Michael Friendly & Meyer
([2016](#ref-FriendlyMeyer:2016:DDAR)) or Agresti
([2013](#ref-Agresti:2013)).

## Specifying models

A hierarchical loglinear model is named by its highest-order terms. In
bracket notation, \[AB\]\[C\] is the model that allows A and B to be
associated, with C independent of both. These are the standard models
for three variables, as formulas and as the functions in `vcdExtra` that
generate them:

| Model | Brackets | Formula | `vcdExtra` |
|:---|:---|:---|:---|
| Mutual independence | \[A\]\[B\]\[C\] | `~ A + B + C` | [`mutual()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html) |
| Joint independence | \[AB\]\[C\] | `~ A*B + C` | [`joint()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html) |
| Conditional independence | \[AC\]\[BC\] | `~ A*C + B*C` | [`conditional()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html) |
| No three-way association | \[AB\]\[AC\]\[BC\] | `~ (A + B + C)^2` |  |
| Saturated | \[ABC\] | `~ A*B*C` | [`saturated()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html) |

Any of these formulas can be given directly to `expected`, which reads
them as [`MASS::loglm()`](https://rdrr.io/pkg/MASS/man/loglm.html) does.
For common cases there are shortcuts: `"independence"`, `"conditional"`
(with `conds`), `"saturated"` and `"equal"`.

The `vcdExtra` functions return a list of margins, in the style of
[`loglin()`](https://rdrr.io/r/stats/loglin.html). Turn it into a
formula with
[`loglin2formula()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html).
For example, for the Titanic data (discussed below), we can specify a
model of joint independence among Class, Sex, Survived using the
`vcdExtra` shorthand
[`joint()`](https://friendly.github.io/vcdExtra/reference/loglin-utilities.html):

``` r

(margins <- joint(3, factors = c("Class", "Sex", "Survived")))
#> $term1
#> [1] "Class" "Sex"  
#> 
#> $term2
#> [1] "Survived"
loglin2string(margins)
#> [1] "[Class,Sex] [Survived]"
print(loglin2formula(margins), showEnv = FALSE)
#> ~Class:Sex + Survived
```

The result can be used as
`geom_mosaic(expected = loglin2formula(margins))`. This saves little
typing for three variables, but is useful when you generate a whole
series of models in code.

## Comparing a set of models

Who survived on the *Titanic*? Here we ignore age, and treat survival as
the response.

``` r

titanic3 <- as.data.frame(margin.table(Titanic, c("Class", "Sex", "Survived")))
head(titanic3, 4)
#>   Class  Sex Survived Freq
#> 1   1st Male       No  118
#> 2   2nd Male       No  154
#> 3   3rd Male       No  422
#> 4  Crew Male       No  670
```

When one variable is a response, every sensible model includes the
association among the explanatory variables, here \[Class Sex\]. It is a
fact about who was on board, not about who survived. The baseline model
is then joint independence, \[Class Sex\]\[Survived\], and the others
add associations with survival.

[`vcdExtra::glmlist()`](https://friendly.github.io/vcdExtra/reference/glmlist.html)
lets you fit all of these together and keep them as a single, named list
of models. Functions such as
[`LRstats()`](https://friendly.github.io/vcdExtra/reference/LRstats.html)
then work on the whole set, giving one line of fit statistics for each
model, so they are easy to compare:

``` r

fit <- function(formula) glm(formula, family = poisson, data = titanic3)
titanic_mods <- glmlist(
  "Baseline"       = fit(Freq ~ Class * Sex + Survived),
  "+ Class"        = fit(Freq ~ Class * Sex + Class * Survived),
  "+ Sex"          = fit(Freq ~ Class * Sex + Sex * Survived),
  "+ Class + Sex"  = fit(Freq ~ (Class + Sex + Survived)^2)
)
LRstats(titanic_mods)
#> Likelihood summary table:
#>                  AIC    BIC LR Chisq Df Pr(>Chisq)    
#> Baseline      719.40 726.35   605.72  7  < 2.2e-16 ***
#> + Class       544.50 553.77   424.82  4  < 2.2e-16 ***
#> + Sex         286.93 294.66   171.25  6  < 2.2e-16 ***
#> + Class + Sex 186.86 196.90    65.18  3  4.591e-14 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

Sex matters more than class, and both are needed. But even the last
model, which has every two-way association, does not fit. The table
cannot say why.

### Small multiples over models

To see all of the models at once, use the model as a facet. Stack one
copy of the data for each model, with its fitted frequencies, and
cross-tabulate those into a single `expected` table that has `model` as
a dimension. Each panel then uses its own slice of that table. This
function does the stacking, and puts the fit statistics in the panel
labels:

``` r

stack_models <- function(models, data) {
  stats <- LRstats(models)
  labels <- sprintf("%s:  G² = %.1f on %d df",
                    names(models), stats[["LR Chisq"]], as.integer(stats$Df))
  stacked <- lapply(seq_along(models), function(i) {
    data$model <- factor(labels[i], levels = labels)
    data$fit <- as.vector(fitted(models[[i]]))
    data
  })
  do.call(rbind, stacked)
}
```

``` r

titanic_fits <- stack_models(titanic_mods, titanic3)
expected <- xtabs(fit ~ Class + Sex + Survived + model, data = titanic_fits)

ggplot(titanic_fits, aes(x = product(Survived, Sex, Class), weight = Freq)) +
  geom_mosaic(expected = expected) +
  scale_fill_residual(limits = c(-4, 4)) +
  facet_wrap(~ model) +
  theme_mosaic(base_size = 10) +
  theme(legend.position = "bottom")
```

![Four mosaics of the Titanic data, one for each model, with lighter
residual shading as terms are
added.](fitting-loglinear-models_files/figure-html/titanic-facets-1.png)

The tiles are the same in every panel, because they show the data. Only
the shading changes. Within each class and sex, the left tile is those
who died and the right tile those who survived.

- **Baseline**: women survived far more often than this model allows,
  and men, except in first class, less often.
- **+ Class** hardly helps, because the contrast between men and women
  is still there in every class.
- **+ Sex** removes most of it. What is left is mainly a class
  difference among women: too many deaths in third class, and too few in
  first.
- **+ Class + Sex** leaves a pattern in third class that runs opposite
  to that in the first two.

### Revising the model

The last model says that the advantage of women over men was the same in
every class. The odds ratios show how wrong that is:

``` r

odds_ratio <- function(x) {
  (x["Female", "Yes"] / x["Female", "No"]) / (x["Male", "Yes"] / x["Male", "No"])
}
tab <- margin.table(Titanic, c("Class", "Sex", "Survived"))
round(apply(tab, "Class", odds_ratio), 1)
#>  1st  2nd  3rd Crew 
#> 67.1 44.1  4.1 23.3
```

Third class stands apart, as it does in the mosaic. So we add *one*
parameter, which lets the women in third class have their own odds of
survival. This is not a hierarchical loglinear model, and there is no
`loglm()` formula for it, but
[`glm()`](https://rdrr.io/r/stats/glm.html) can fit it:

``` r

all_two_way <- titanic_mods[["+ Class + Sex"]]
third_women <- update(all_two_way, . ~ . +
  I(Class == "3rd" & Sex == "Female" & Survived == "Yes"))
LRstats(glmlist("All two-way" = all_two_way, "+ Third-class women" = third_women))
#> Likelihood summary table:
#>                        AIC    BIC LR Chisq Df Pr(>Chisq)    
#> All two-way         186.86 196.90   65.180  3  4.591e-14 ***
#> + Third-class women 125.26 136.08    1.583  2     0.4531    
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

One degree of freedom takes G² from 65.2 to 1.6. To draw this model,
give it to `expected`:

``` r

ggplot(titanic3, aes(x = product(Survived, Sex, Class), weight = Freq)) +
  geom_mosaic(expected = third_women) +
  scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4)) +
  labs(title = "All two-way associations + third-class women")
```

![Mosaic of the Titanic data for the revised model, with almost no
shading.](fitting-loglinear-models_files/figure-html/titanic-revised-plot-1.png)

Nothing of note is left. A term suggested by the residuals will
naturally reduce them, so its *p*-value should not be taken at face
value. As a description, though, it is hard to beat: “women first” held
in every class, but much less so in third.

## Which residuals?

The `residuals_type` argument offers three kinds. Writing *n* for an
observed frequency and *m* for the fitted one:

- **`"pearson"`** (the default): $`(n - m) / \sqrt{m}`$. Their squares
  sum to the Pearson X².
- **`"deviance"`**: the signed square root of each cell’s contribution
  to G², so their squares sum to G².
- **`"rstandard"`**: standardized Pearson residuals, also called
  *adjusted* residuals, which divide the Pearson residual by
  $`\sqrt{1 - h}`$, where *h* is the leverage of the cell. They need the
  model itself, so they are available when `expected` is a formula, a
  shortcut or a [`glm()`](https://rdrr.io/r/stats/glm.html), but not
  when it is a table.

The leverage matters because Pearson and deviance residuals have a
variance *less* than 1. In a model with many parameters for the number
of cells they can be a good deal smaller than a standard normal deviate,
so the usual yardsticks of ±2 and ±4 are conservative. Standardized
residuals correct for this ([Haberman, 1973](#ref-vcd:Haberman:1973)).
Here is the model of independence for hair color and eye color:

``` r

hair_eye <- as.data.frame(margin.table(HairEyeColor, c("Hair", "Eye")))

residual_plot <- function(type) {
  ggplot(hair_eye, aes(x = product(Hair, Eye), weight = Freq)) +
    mosaic_settings(expected = "independence", residuals_type = type) +
    geom_mosaic() +
    geom_mosaic_text(display_values = "residual", format_digits = 1, size = 2.8) +
    scale_fill_residual(limits = c(-4, 4)) +
    labs(title = type) +
    theme_mosaic(base_size = 9) +
    theme(legend.position = "none")
}
gridExtra::grid.arrange(
  grobs = lapply(c("pearson", "deviance", "rstandard"), residual_plot), nrow = 1
)
```

![Three mosaics of hair color by eye color, shaded by Pearson, deviance
and standardized
residuals.](fitting-loglinear-models_files/figure-html/residual-types-1.png)

All three tell the same story: too many blue-eyed blonds and dark-eyed
people with black hair, and too few brown-eyed blonds. The standardized
residuals are the largest, and they change the reading of some cells.
Brown hair with blue eyes is just short of −2 by the Pearson residual,
and well beyond it when standardized.

`geom_mosaic_text(display_values = "residual")` writes the values in the
cells;
[`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md)
passes the same model and type of residual to both layers.

Whichever you choose, a plot invites you to inspect many cells at once,
and some will exceed ±2 by chance. Take ±2 as “worth a look” and ±4 as
“explain this”, and give more weight to a *pattern* of signs than to any
one cell.

## Beyond hierarchical models

When the categories are ordered, or when rows and columns have the same
categories, there are useful models between independence and the
saturated model. They are not given by a set of margins, but once fitted
they can be drawn like any others.

### Ordered categories

`Mental` classifies 1660 young New Yorkers by their mental health and
their parents’ socioeconomic status, from 1 (high) to 6 (low). Both
variables are ordered ([Haberman, 1979](#ref-Haberman:79)). Independence
uses none of that information. The model of **linear-by-linear
association** adds a single parameter, for the product of the row and
column scores:

``` r

mental <- as.data.frame(Mental)
independence <- glm(Freq ~ ses + mental, family = poisson, data = mental)
linear <- update(independence, . ~ . + as.numeric(ses):as.numeric(mental))
mental_mods <- glmlist("Independence" = independence, "Linear-by-linear" = linear)
LRstats(mental_mods)
#> Likelihood summary table:
#>                     AIC    BIC LR Chisq Df Pr(>Chisq)    
#> Independence     209.59 220.19   47.418 15  3.155e-05 ***
#> Linear-by-linear 174.07 185.85    9.895 14     0.7698    
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

``` r

mental_fits <- stack_models(mental_mods, mental)

ggplot(mental_fits, aes(x = product(mental, ses), weight = Freq)) +
  geom_mosaic(expected = xtabs(fit ~ mental + ses + model, data = mental_fits)) +
  scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4)) +
  facet_wrap(~ model) +
  labs(x = "Parents' SES (1 = high)", y = "Mental health")
```

![Two mosaics of mental health by parents' SES. Under independence,
opposite corners have opposite colors; under linear-by-linear
association the shading is nearly
gone.](fitting-loglinear-models_files/figure-html/mental-plot-1.png)

No single residual from independence is dramatic, but the *pattern* is
unmistakable: opposite corners have opposite signs. This is the
signature of an association between ordered variables, and the reason to
try the second model. It removes the pattern, at a cost of 1 df. The
estimate is easy to interpret, too. For each step down in SES, the odds
of being one category worse in mental health are multiplied by
exp(0.091) = 1.09.

### Square tables

`Hauser79` cross-classifies the first occupations of 19,912 American men
by those of their fathers ([Hauser, 1980](#ref-Hauser:79)), in five
categories, from upper non-manual to farm. Sons often follow their
fathers, so independence is bound to fail on the diagonal. The more
interesting question is what happens to those who *move*. Two models
address it:

- **quasi-independence** fits the diagonal cells exactly, and asks
  whether origin and destination are independent for the rest;
- **quasi-symmetry** allows an association off the diagonal, but one
  that is the same in both directions, from *i* to *j* as from *j* to
  *i*, after allowing for the margins.

[`Diag()`](https://rdrr.io/pkg/gnm/man/Diag.html) and
[`Symm()`](https://rdrr.io/pkg/gnm/man/Symm.html) construct the terms
needed. They come from the `gnm` package, which is loaded with
`vcdExtra`, and work in [`glm()`](https://rdrr.io/r/stats/glm.html) too.

``` r

independence <- glm(Freq ~ Father + Son, family = poisson, data = Hauser79)
hauser_mods <- glmlist(
  "Independence"       = independence,
  "Quasi-independence" = update(independence, . ~ . + Diag(Father, Son)),
  "Quasi-symmetry"     = update(independence, . ~ . + Symm(Father, Son))
)
LRstats(hauser_mods)
#> Likelihood summary table:
#>                       AIC    BIC LR Chisq Df Pr(>Chisq)    
#> Independence       6390.8 6401.8   6170.1 16  < 2.2e-16 ***
#> Quasi-independence  914.1  931.1    683.3 11  < 2.2e-16 ***
#> Quasi-symmetry      268.2  291.3     27.4  6  0.0001193 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

``` r

hauser_fits <- stack_models(hauser_mods, Hauser79)

ggplot(hauser_fits, aes(x = product(Son, Father), weight = Freq)) +
  geom_mosaic(expected = xtabs(fit ~ Son + Father + model, data = hauser_fits)) +
  scale_fill_residual(limits = c(-4, 4)) +
  facet_wrap(~ model) +
  labs(x = "Father's occupation", y = "Son's occupation") +
  theme_mosaic(base_size = 9) +
  theme(legend.position = "none")
```

![Three mosaics of son's by father's occupation for independence,
quasi-independence and quasi-symmetry, with progressively less
shading.](fitting-loglinear-models_files/figure-html/hauser-plot-1.png)

The colors are on the same scale as before, darkest at ±4 and beyond.
Under independence the large residuals on the diagonal dominate
everything. With the diagonal fitted exactly (the white tiles in the
second panel), the rest becomes clear: those who move do not go far.
There are too many moves within the non-manual categories, and between
lower manual and farm, and too few between the two ends of the scale.
Quasi-symmetry accounts for nearly all of this. It is still rejected,
but with almost 20,000 men even slight departures are significant, and
no residual is much larger than 2.

The same approach works for models fitted with
[`gnm()`](https://rdrr.io/pkg/gnm/man/gnm.html), such as Goodman’s RC
models, where the scores for the categories are estimated rather than
assumed. See Michael Friendly & Meyer
([2016](#ref-FriendlyMeyer:2016:DDAR)), chapter 10.

## Zero cells

A zero may be an accident of sampling, or it may be a combination that
*cannot* occur. The difference matters for the model, and no plot can
decide it for you. The *Titanic* again has a good example, if we look at
class and age:

``` r

class_age <- as.data.frame(margin.table(Titanic, c("Class", "Age")))
xtabs(Freq ~ Age + Class, data = class_age)
#>        Class
#> Age     1st 2nd 3rd Crew
#>   Child   6  24  79    0
#>   Adult 319 261 627  885
```

There were no children in the crew, nor could there be. That is a
**structural zero**. Independence of class and age knows nothing of
this, and so it expects 44 children among the crew. The remedy is to
leave that cell out of the fit, and ask whether class and age are
independent in the cells that are possible:

``` r

possible <- !(class_age$Class == "Crew" & class_age$Age == "Child")
all_cells <- glm(Freq ~ Class + Age, family = poisson, data = class_age)
possible_cells <- update(all_cells, subset = possible)

fit_stats <- function(m) c(G2 = deviance(m), df = df.residual(m))
round(rbind("All cells" = fit_stats(all_cells),
            "Possible cells" = fit_stats(possible_cells)), 1)
#>                   G2 df
#> All cells      148.3  3
#> Possible cells  32.4  2
```

``` r

zeros_plot <- function(model, title) {
  ggplot(class_age, aes(x = product(Age, Class), weight = Freq)) +
    geom_mosaic(expected = model, area = "expected") +
    scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4)) +
    labs(title = title) +
    theme(legend.position = "none")
}
gridExtra::grid.arrange(
  zeros_plot(all_cells, "All cells"),
  zeros_plot(possible_cells, "Possible cells"), nrow = 1
)
```

![Two expected-area mosaics of age by class: one with a large empty tile
for children in the crew, and one without
it.](fitting-loglinear-models_files/figure-html/zeros-plot-1.png)

These are *expected-area* mosaics: with `area = "expected"` the tiles
have the size that the model predicts. In an ordinary mosaic an empty
cell has no area, so its residual is all but invisible, however large.
In the first plot, the children missing from the crew are the dark red
tile at the lower right. In the second, where the cell is excluded, that
tile has shrunk to a line.

The exclusion also changes the conclusion about the passengers. With all
cells, the largest surplus of children, by far, is in third class. Among
the possible cells, third class has a smaller surplus and the clearest
finding is the *shortage* in first. The model still does not fit, but
for a better reason.

Cells that were left out of a
[`glm()`](https://rdrr.io/r/stats/glm.html) are taken as fitted exactly,
so a structural zero has an expected frequency of 0. It has no residual,
and no area in either kind of mosaic. Note also that the degrees of
freedom are right only if the cell is left out of the fit.

## Conditional views

Admissions to graduate school at Berkeley in 1973 are the classic
warning about collapsing a table ([Bickel, Hammel, & O’Connell,
1975](#ref-vcd:Bickel+Hammel+O'Connell:1975)). Over the six largest
departments, men were admitted more often than women:

``` r

ucb <- as.data.frame(UCBAdmissions)
ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence") +
  scale_fill_residual(limits = c(-4, 4)) +
  labs(title = "All departments")
```

![Mosaic of admission by gender, with more men and fewer women admitted
than under
independence.](fitting-loglinear-models_files/figure-html/ucb-marginal-1.png)

The relevant question is whether admission is related to gender *within*
departments. The model that says it is not is conditional independence,
\[Admit Dept\]\[Gender Dept\]. In facets by department, with
`expected = "independence"`, the model is fitted separately in each
panel, and the six tests add up to the test of conditional independence:

``` r

dept_g2 <- sapply(split(ucb, ucb$Dept), function(d)
  deviance(glm(Freq ~ Admit + Gender, family = poisson, data = d)))
round(c(dept_g2, Total = sum(dept_g2)), 2)
#>     A     B     C     D     E     F Total 
#> 19.05  0.26  0.75  0.30  0.99  0.38 21.74

panel <- function(depts) {
  ggplot(subset(ucb, Dept %in% depts),
         aes(x = product(Admit, Gender), weight = Freq)) +
    geom_mosaic(expected = "independence") +
    scale_fill_residual(limits = c(-4, 4), breaks = c(-4, -2, 0, 2, 4)) +
    facet_mosaic_grid(cols = vars(Dept), labeller = label_both) +
    theme_mosaic(base_size = 9) +
    theme(legend.position = "none")
}
gridExtra::grid.arrange(panel(c("A", "B", "C")), panel(c("D", "E", "F")), nrow = 2)
```

![Six mosaics of admission by gender, one for each department. Only
Department A has any notable
shading.](fitting-loglinear-models_files/figure-html/ucb-facets-1.png)

In five of the six departments there is nothing to explain. The
exception is Department A, where *women* were admitted more often than
men. As for the *Titanic*, one parameter is enough to say so:

``` r

conditional <- glm(Freq ~ Dept * (Admit + Gender), family = poisson, data = ucb)
dept_A <- update(conditional, . ~ . +
  I(Dept == "A" & Gender == "Female" & Admit == "Admitted"))
LRstats(glmlist("Conditional independence" = conditional, "+ Women in Dept A" = dept_A))
#> Likelihood summary table:
#>                             AIC    BIC LR Chisq Df Pr(>Chisq)   
#> Conditional independence 216.79 238.00  21.7355  6   0.001352 **
#> + Women in Dept A        199.74 222.12   2.6815  5   0.748947   
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

The overall difference arises because women applied more often to the
departments that admitted few applicants of either gender. The panels
show that as well: compare the widths of the columns, and the heights of
the “Admitted” tiles, in A and B with those in C to F.

Two notes on the mechanics:

- Use
  [`facet_mosaic_grid()`](https://friendly.github.io/ggmosaic2/reference/facet_mosaic_grid.md)
  when the panels hold *different data*, as here. The tiles then differ
  from panel to panel, and each panel needs its own axis labels. In the
  plots over models above, the tiles are the same in all panels, and
  [`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
  is enough.
- All of the departments can also be put in one mosaic, with
  `product(Admit, Gender, Dept)` and
  `expected = ~ Dept*Admit + Dept*Gender`. That shows the sizes of the
  departments too, but the comparison within each is harder to see.

A third way is to let the departments follow one another in time:

``` r

p <- ggplot(ucb, aes(x = product(Admit, Gender), weight = Freq)) +
  geom_mosaic(expected = "independence")
mosaic_animate(p, by = Dept, file = "ucb.gif")
```

This also works for a sequence of models. With `titanic_fits` and
`expected` from above, use `by = model`.

## Seeing lack of fit as pressure

Shading is one way to show lack of fit. Expected-area mosaics offer
another, which needs no color scale. Give each cell the area that the
model predicts, and put one point in it for each observation ([M.
Friendly, 1995](#ref-Friendly:95)). If the model fits, the density of
points is the same everywhere.

``` r

pressure_plot <- function(model, title) {
  ggplot(mental, aes(x = product(mental, ses), weight = Freq)) +
    geom_mosaic(expected = model, area = "expected", jitter = TRUE,
                jitter_shape = 16, jitter_size = 0.7, seed = 1995) +
    scale_fill_residual(limits = c(-4, 4)) +
    labs(title = title, x = "Parents' SES (1 = high)", y = "Mental health") +
    theme(legend.position = "none")
}
gridExtra::grid.arrange(
  pressure_plot(mental_mods[["Independence"]], "Independence"),
  pressure_plot(linear, "Linear-by-linear"), nrow = 1
)
```

![Two expected-area mosaics of mental health by SES with one point per
person. The point density is uneven under independence and nearly even
under linear-by-linear
association.](fitting-loglinear-models_files/figure-html/pressure-1.png)

The partitions show what each model is *able* to say. Under independence
the rows line up across all columns. Under linear-by-linear association
they shift steadily from left to right, and the observations spread out
evenly. [Visualizing loglinear models: the pressure
model](https://friendly.github.io/ggmosaic2/articles/pressure-model.md)
develops this idea, and shows how iterative proportional fitting arrives
at the fitted frequencies.

## Summary

- Fit a *set* of models, and compare them with
  [`LRstats()`](https://friendly.github.io/vcdExtra/reference/LRstats.html).
- Draw them side by side, with one `expected` table that has `model` as
  a dimension.
- Read the pattern of the residuals, and let it suggest the next model.
  In three of the examples here, a single well-chosen parameter was
  enough.
- If a model is not hierarchical, fit it with
  [`glm()`](https://rdrr.io/r/stats/glm.html) or
  [`gnm()`](https://rdrr.io/pkg/gnm/man/gnm.html), and give the result
  to `expected`.

## References

Agresti, A. (2013). *Categorical data analysis* (Third). New York:
Wiley-Interscience \[John Wiley & Sons\].

Bickel, P. J., Hammel, E. A., & O’Connell, J. W. (1975). Sex bias in
graduate admissions: Data from Berkeley. *Science*, *187*, 398–403.

Friendly, M. (1995). Conceptual and visual models for categorical data.
*The American Statistician*, *49*, 153–160.
http://doi.org/[10.1080/00031305.1995.10476134](https://doi.org/10.1080/00031305.1995.10476134)

Friendly, Michael, & Meyer, D. (2016). *Discrete data analysis with R:
Visualization and modeling techniques for categorical and count data*.
Boca Raton, FL: Chapman & Hall/CRC.
http://doi.org/[10.1201/b19022](https://doi.org/10.1201/b19022)

Haberman, S. J. (1973). The analysis of residuals in cross-classified
tables. *Biometrics*, *29*, 205–220.

Haberman, S. J. (1979). *The analysis of qualitative data: New
developments* (Vol. II). New York: Academic Press.

Hauser, R. M. (1980). Some exploratory methods for modeling mobility
tables and other cross-classified data. In K. F. Schuessler (Ed.),
*Sociological methodology 1980* (pp. 413–458). San Francisco:
Jossey-Bass.
