# A better default color scale for residuals

Plan, 2026-12-17. Task in `issues/TASKS.md`.

**Outcome (2026-12-17):** MF chose D8. It is now the default, `shading = "graded"`, in
`scale_fill_residual()`, with a slightly stronger blue at 4 (`#1F50AA`); E is `shading = "friendly"`, and the
old colors are `shading = "gradient"`. The pages in `dev/residual-colors/` were drawn *before* this
change, with the development version of that day, and are kept for reference. Run again now, the script
would not give the same pages: for alternative 0, use `scale_fill_residual(shading = "gradient")`.

## The problem

With `scale_fill_residual()`, shades of red and blue are often hard to tell apart: the white section
in the middle is very narrow, and there is not much range in the lighter shades. The default is
`scale_fill_gradient2()` from `darkred` through `white` to `darkblue`, linear in the residual.

There seem to be three separate causes, which need different cures.

**1. The meaning of a color depends on the data.** With no `limits`, the scale is stretched to the
largest |residual|. The fill for a residual of +2, and its distance from white (Delta E, CIE76):

| Largest abs. residual | Fill for +2 | Delta E from white |
|---:|:---|---:|
| 4 | `#977DC6` | 60 |
| 8 | `#CCBCE3` | 30 |
| 20 | `#EAE4F4` | 12 |

So one large cell makes all the others pale, and in a model that fits well, trivial residuals get the
darkest colors.

**2. With `limits = c(-4, 4)`, color starts too soon.** A residual of +1 is already at Delta E 30, and
-1 at 24, though neither is of any interest. Only a sliver around 0 looks white.

**3. The end colors are very dark, and the hues drift.** `darkblue` has lightness L = 15 and `darkred`
L = 28, so the strongest shades run together, and text on them is hard to read. The two sides are
unbalanced (Delta E from white 121 and 97). Between the ends, the blues turn lavender (`#977DC6`) and
the reds tan (`#D18978`).

## What residuals look like

Number of cells by size of the Pearson residual, for models used in the docs:

| Data, model | Min | Max | < 1 | 1-2 | 2-4 | >= 4 |
|:---|---:|---:|---:|---:|---:|---:|
| Hair, Eye: independence | -5.9 | 7.0 | 5 | 5 | 3 | 3 |
| HairEyeColor: mutual | -4.2 | 8.0 | 13 | 12 | 4 | 3 |
| HairEyeColor: [Hair Eye][Sex] | -2.1 | 2.0 | 26 | 4 | 2 | 0 |
| Titanic Class, Sex: independence | -12.1 | 9.1 | 0 | 1 | 2 | 5 |
| Titanic: [Class Sex][Survived] | -9.5 | 13.8 | 2 | 0 | 5 | 9 |
| UCB: [Dept Gender][Admit] | -10.2 | 10.7 | 3 | 7 | 3 | 11 |
| UCB: [Dept Gender][Dept Admit] | -3.1 | 2.3 | 21 | 1 | 2 | 0 |

These cover a good fit, a moderate one and a very poor one, so they make a fair test set. A default
has to work for all three.

## Alternatives to try

- **0. Current default**, with and without `limits = c(-4, 4)`, for reference.
- **A. Fixed limits.** Current colors, but the default is `limits = c(-4, 4)`, whatever the data.
  Cures (1) only. Cost: everything beyond 4 looks the same (11 of 24 cells for the UCB joint model).
- **B. Lighter, balanced end colors.** A, with `low = "#B2182B"`, `high = "#2166AC"` (from ColorBrewer
  RdBu). At +4, L = 42 rather than 15; the reds and blues stay red and blue. Cures (1) and (3).
- **C. Wider white, by a curve.** B, with color following sign(r) |r/4|^p, for p = 1.5 and 2. Cures
  all three, but the shades between are hard to describe in words.
- **D. Wider white, by anchors.** B, with colors set at 0, 1, 2 and 4 and interpolated between them:
  almost white to 1, clearly tinted at 2, full color at 4. Cures all three, and easy to document.
- **E. Steps.** A few flat shades, with cuts at 2 and 4, as in `vcd::shading_Friendly()`; perhaps also
  at 1. Easiest to read from the legend, but 1.9 and 2.1 look quite different.

**Best guess: D as the default, and E as an option**, but decide from the pictures.

Beyond 4, try D with a slightly darker shade at 8, so very poor fits do not go flat.

## How to compare them

1. Write `dev/residual-colors/residual-colors.R` (done, 2026-12-17), with each alternative as a function returning a ggplot2 scale. No
   changes in `R/` at this stage.
2. Draw the seven models above under each alternative, as one page of small multiples per
   alternative, and one page per model with the alternatives side by side.
3. For each alternative, tabulate Delta E between residuals of 0, 1, 2, 3, 4. Aim for: 0 and 1 nearly
   alike; 1, 2 and 4 clearly different; red and blue equally strong.
4. Check them for color-vision deficiency (`colorspace::simulate_cvd()`), in grayscale, at the size of
   a vignette figure, and with `geom_mosaic_text()` labels. The solid and dashed outlines still show the
   sign in grayscale.
5. MF picks one; then implement.

## Seen in the pictures (2026-12-17)

- Tiles are paler than the legend, because `geom_mosaic()` has `alpha = 0.8` and the legend does not
  allow for it. This is so for every alternative, and in the current release.
- In B to E the red is stronger than the blue (Delta E from white at 4: 91 and 72), so "balanced" is not
  yet right; a slightly darker blue would help.
- With D, the legend needs labels at -2 and +2, where the color changes pace.
- In B to E the automatic cell labels are black on the full blue, where contrast is only fair.

## To watch when implementing

- `low`, `mid`, `high`, `midpoint`, `limits` and `breaks` must still work as documented. With D, work out
  how `low`/`high` and user `limits` move the anchors.
- If the default limits become fixed, users need a way back to limits from the data.
- The legend (`GuideResidual`) gets its colors from `scale$map()`, so it should follow the new scale, but
  its labels at -4, 0, 4 and the observed extremes need checking. Steps (E) would need more work there.
- The outline colors `darkred` and `darkblue` are hard-coded in `R/stat-mosaic.R` and in the legend code
  in `R/scale-residual.R`. Keep them darker than the fills.
- Every residual plot changes: redraw the README figures and the IPF GIF, reread vignette text that
  describes the colors, and say so prominently in NEWS.
- Afterwards, many `limits = c(-4, 4)` calls in the vignettes may be unnecessary.
