# ggmosaic2: fixes to the expected-area and IPF changes

Dec 4, 2026 · Claude (Gavin)

## Summary

Your 15 commits from 4 December (a576d7f..a759c09) on expected-area mosaics, jittered points and `ipf_steps()` now have fixes for every bug a review found.

- **Eight bugs fixed:** one is a regression in formulas that used to work; another gave wrong residuals with facets; the rest are smaller.
- **About 40 further edge cases** turned up while the fixes were being checked, and were fixed too, mostly around facets and label colours.
- **State:** all 15 test files pass, and `R CMD check --no-manual` gives Status OK with no warnings or notes. NEWS and the help pages describe the changes.
- **Merged with your later commits** (edaebc1..9481edf). Your own fixes for X² with zero margins, the formula error message and the prefix regex were kept, and the review's versions were dropped where they overlapped.

## The eight bugs fixed

Each row is a problem in the reviewed commits, what it did, and how it is fixed now.

| Problem | What happened | Fix |
| --- | --- | --- |
| Numbers inside function calls in `expected` (regression) | `expected = ~ cut(mpg, 3) + gear` failed with "refers to variable 3"; it worked before these commits | Numbers are read as variable positions only where they are terms of the formula, never inside calls such as `cut()` or `factor()` |
| Facets with an `expected` table | Each panel was compared with the pooled table (panels of 279 and 313 observations each expected 592) | Each panel uses its own slice of the table; a table without a dimension for a facet variable gives a clear error |
| Table missing a level in the data | Cryptic "subscript out of bounds" | Error naming the variable and level, e.g. "no level 'Blond' for 'Hair'" |
| `geom_mosaic_text` help page | The `area` text was inserted inside the `expected` text | The two are separate entries again |
| X² in `ipf_steps()` | NaN once a fitted cell was 0 | Already fixed in your edaebc1; one more test added |
| Jitter seed | `geom_mosaic(jitter = TRUE)` used up a random number when the layer was created | The seed is derived from the random-number state without drawing from it, so it still follows `set.seed()` |
| `.` in formulas | `~ .` and `~ .^2` failed | `.` means all the variables, as in `glm()`: `~ .` is independence, `~ .^2` all two-way terms; works in layers and in `ipf_steps()` |
| Fixed fill with `expected` | `geom_mosaic(expected = ..., fill = "white")` still added a residual scale and legend | The fixed fill wins, with no residual scale or legend; residual outlines stay |

## Further fixes found during checking

Two independent reviewers re-checked every round of fixes, and the main problems they found are fixed:

- **Facets and tables.** A layer is sliced by a facet only when ggplot2 actually splits that layer by it. Its data may lack the facet variable, and its `layout` setting may repeat it in every panel; the check evaluates the facet the way ggplot2 does. `facet_grid(margins = TRUE)` margin panels use the table summed over the margin variables. A layer object used twice in one plot keeps separate state for each copy.
- **Text labels over fixed-fill tiles.** With `geom_mosaic(fill = "navy")` plus `geom_mosaic_text(expected = ...)`, labels now pick black or white against the tile colour actually drawn, including tile transparency, overlapping tile layers and fills that differ by panel. Text no longer brings back the residual legend or changes the residual colours of other tiles.
- **Formulas.** Named terms can be subtracted after `.` (`~ . - Hair`), and parentheses can wrap a computed variable (`product((cut(mpg, 3)), gear)`). Column names containing `...`, and qualified calls such as `base::factor(cyl == 4)`, work by name.
- **Seed.** The seed works for every valid random-number state, including one that contains an `NA` integer, and differs between calls made before the generator has been used.
- **Discrete fill scale.** Residual tiles under a discrete fill scale give a clear error instead of an obscure ggplot2 one.

## Decisions to confirm

These choices go beyond fixing a bug, so they deserve a look:

**All six confirmed by Michael, 2026-12-05.** For 5, the label box takes the drawn tile colour, so a fixed fill wins over residual colours in the labels too.

1. **`.` means main effects, as in `glm()` and `loglm(Freq ~ ., data)`.** So `~ .` is independence and, for three variables, `~ .^3` is saturated. `loglm()` itself rejects `.` for a table, so this is a choice, not a copy.
2. **Long computed variables are referred to by position.** When rlang abbreviates a variable's name (e.g. `factor(...)`), naming it in a formula gives an error that suggests positions, rather than risking a match to the wrong variable.
3. **Unobserved levels.** A level the table lacks is allowed when it has no observations in the data; those cells get expected 0 and residual 0.
4. **The default jitter seed follows `set.seed()`.** Two `jitter = TRUE` layers made with no random draws in between get the same seed, and so the same relative point positions.
5. **Label boxes take the drawn tile colour.** With `as.label = TRUE` over fixed-fill tiles, the box is the colour the tile shows (navy at the default alpha 0.8 is `#333399`), not the residual scale colour.
6. **Unsupported combination.** A table `expected` with `layout = "fixed_rows"` or `"fixed_cols"` in a `facet_grid()` with margins is an error; a formula model works there.

## Left as they were

These problems were already there before your commits and are unchanged:

- `geom_mosaic_jitter(seed = NA)` still draws its seed when the plot is built, so it uses up a random number and its points move between builds.
- A fill mapped in `geom_mosaic()` plus `geom_mosaic_text(expected = ...)` gives black labels, because the text layer can't see the tile colours. Mapping fill in `ggplot()` avoids this.
- `geom_mosaic_text(colour = NA)` draws the text in its cell's fill colour, so it is hard to see.
- Over fixed-fill tiles, a text layer without its own `expected` model (e.g. `geom_mosaic(fill = "navy") + geom_mosaic_text()`) gives black labels, because it can't see the tile colour. Giving the text layer the same `expected` model fixes it.
- `ggplotly()` drops jittered points and mosaic text.

One sentence in your pressure-model vignette is affected by the seed fix and was left for you. It says the points "differ between two calls of `geom_mosaic()`", which now holds only if random numbers are drawn between the calls.

Package size: the built tarball is 5.0 MB, close to CRAN's 5 MB limit. The new vignette's HTML is 1.8 MB of that, although the GIF is already left out of the build. `issues/TASKS.md` still says 2.4 MB.

## How it was checked, and files changed

Two Claude Sonnet agents wrote the fixes, with Claude Opus coordinating. After each round, a Claude Opus agent and GPT 6.2 Astra checked the code independently. They reproduced every problem in R, compared plots with the code before the fixes, and ran `R CMD check`. Plots that don't use these features come out the same as before the fixes. The loop ran ten rounds and stopped once the remaining findings were contrived.

After the rebase onto your later commits, both reviewers checked the branch again. Neither found anything of yours lost or changed: `ipf_steps()` with data frames, case-form data and two-sided formulas, `strip_mosaic_prefix()`, jitter rounding and MASS in Imports all give the same results as on `master`, and your error wording for `ipf_steps()` is kept. The vignette, README, pkgdown files and `TASKS.md` are identical to `master`. For 19 common plots, `ggplot_build()` gives the same data as on `master`; text layers carry three extra internal columns (`.tile_fill`, `.tile_alpha`, `.tile_under`).

| File | What changed |
| --- | --- |
| `R/loglinear.R` | Formula reading: positions, `.`, names, parentheses |
| `R/expected-table.R` (new) | Expected tables: lookup, missing levels, facet slicing (moved out of `loglinear.R`) |
| `R/utilities.R` | Facets in layers, fixed fill, label background, seed |
| `R/ipf.R` | `.` in formulas; non-syntactic dimension names |
| `R/geom-mosaic.r`, `R/geom-mosaic-text.R` | Seed and label contrast; help text |
| `R/stat-mosaic.r`, `R/stat-mosaic-jitter.r` | Each panel picks its slice of the table |
| `tests/formula-parsing.R`, `tests/expected-table-facets.R` (new), `tests/ipf.R` | Regression tests |
| `NEWS.md`, `man/*.Rd` | Docs updated |

## Smaller bugs also fixed

These are fixed too but not covered above. Problems introduced and fixed during the review itself are left out.

- A fixed fill with `expected` plus a discrete fill scale (e.g. `scale_fill_manual()`) crashed with "Continuous value supplied to a discrete scale"; it now builds. This was already there before your commits.
- A fixed fill with `expected` no longer trains a continuous fill scale the user added (such as `scale_fill_gradient2()`) on the residual range.
- Tiles with a mapped fill plus `geom_mosaic_text(expected = ...)` crashed with "Continuous value supplied to a discrete scale"; they now build. This was already there before your commits.
- Two long computed variables whose names rlang shortens to the same text (e.g. `factor(...)`) made a formula that named the second one silently fit the first; it now stops with an error suggesting positions.
- Backticked computed variables in a formula, such as ``~ `factor(cyl)` + `factor(am)` ``, failed with "not found"; they now work.
- `ipf_steps()` rejected a table whose dimension names aren't syntactic (e.g. "Hair Colour") as "not in the table"; such names now work by name and by position.
- With an `expected` table, cells with observed and expected both 0 got a residual of about -1.5e-8 instead of exactly 0.
