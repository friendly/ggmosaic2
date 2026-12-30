# Get the tiles of a mosaic plot as a data frame

Returns the tiles that a mosaic layer draws, one row per tile, with the
variables under their own names, the position of the tile, its count and
proportions, and, with a model, its expected frequency and residual. Use
it to look up the numbers behind a plot, or as the `data` of another
layer, such as `ggfittext::geom_fit_text()` or
[`ggrepel::geom_text_repel()`](https://ggrepel.slowkow.com/reference/geom_text_repel.html).

## Usage

``` r
mosaic_tiles(plot, layer = NULL)
```

## Arguments

- plot:

  A ggplot with a tile layer:
  [`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md),
  [`stat_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
  or
  [`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md).

- layer:

  Number of the layer to use, counting all the layers of the plot in the
  order they were added. By default, the first tile layer.

## Value

A data frame with one row per tile, including empty ones, and the
columns:

- Facet variables:

  if the plot has facets.

- Mosaic variables:

  in the order innermost to outermost, as in
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md):
  those of
  [`product()`](https://friendly.github.io/ggmosaic2/reference/product.md),
  any mapped only to `fill`, `alpha` or `color`, and `conds`. An
  expression is named by its text, such as `factor(gear)`. A name that
  is also used by a column below gets a suffix, as in `x.1`.

- `xmin`, `xmax`, `ymin`, `ymax`:

  the edges of the tile.

- `x`, `y`:

  its center.

- `.n`:

  the observed count (sum of the weights).

- `.proportion`:

  the observed proportion within the parent tile: of the innermost
  variable, given all the others. `NA` if the parent is empty.

- `.joint`:

  the observed proportion of the panel total.

- `.expected`, `.residual`:

  the expected frequency and the residual (of the type
  `residuals_type`), if the layer has a model.

## Details

The tiles are computed by building the plot, so they agree with what is
drawn: the divider, gaps, facets, model and
[`mosaic_settings()`](https://friendly.github.io/ggmosaic2/reference/mosaic_settings.md)
are all taken into account.

Positions are those before any
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html),
as other layers need them. In a layer that uses the result, set
`inherit.aes = FALSE`, since the plot's own mapping has
[`product()`](https://friendly.github.io/ggmosaic2/reference/product.md),
which only the mosaic layers understand.

## See also

[`geom_mosaic_text()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic_text.md)
to label the tiles with these values directly.

## Examples

``` r
data(titanic)
p <- ggplot(titanic, aes(x = product(Survived, Class), fill = Survived)) +
  geom_mosaic(expected = "independence")
mosaic_tiles(p)
#>   Survived Class      xmin      xmax      ymin      ymax          x         y
#> 1       No   1st 0.0000000 0.1410154 0.0000000 0.3716308 0.07050772 0.1858154
#> 2      Yes   1st 0.0000000 0.1410154 0.3816308 1.0000000 0.07050772 0.6908154
#> 3       No   2nd 0.1560154 0.2796751 0.0000000 0.5801053 0.21784530 0.2900526
#> 4      Yes   2nd 0.1560154 0.2796751 0.5901053 1.0000000 0.21784530 0.7950526
#> 5       No   3rd 0.2946751 0.6010041 0.0000000 0.7403966 0.44783962 0.3701983
#> 6      Yes   3rd 0.2946751 0.6010041 0.7503966 1.0000000 0.44783962 0.8751983
#> 7       No  Crew 0.6160041 1.0000000 0.0000000 0.7528475 0.80800204 0.3764237
#> 8      Yes  Crew 0.6160041 1.0000000 0.7628475 1.0000000 0.80800204 0.8814237
#>    .n .proportion     .joint .expected .residual
#> 1 122   0.3753846 0.05542935 220.01363 -6.607873
#> 2 203   0.6246154 0.09223080 104.98637  9.565772
#> 3 167   0.5859649 0.07587460 192.93503 -1.867159
#> 4 118   0.4140351 0.05361199  92.06497  2.702959
#> 5 528   0.7478754 0.23989096 477.93730  2.289965
#> 6 178   0.2521246 0.08087233 228.06270 -3.315027
#> 7 673   0.7604520 0.30577010 599.11404  3.018611
#> 8 212   0.2395480 0.09631985 285.88596 -4.369840

# Mark the tiles with large residuals
tiles <- mosaic_tiles(p)
p + geom_label(aes(x = x, y = y, label = round(.residual, 1)),
               data = subset(tiles, abs(.residual) > 4), inherit.aes = FALSE)
```
