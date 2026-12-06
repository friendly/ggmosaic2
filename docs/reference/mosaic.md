# Template for a mosaic plot

A mosaic plot is composed of spines in alternating directions.

## Usage

``` r
mosaic(direction = "h")
```

## Arguments

- direction:

  direction of first split

## Value

A function of one argument, the number of splits `n`, that returns a
character vector of divider function names (`"hspine"`/`"vspine"`) to
apply at each split – suitable for the `divider` argument of
[`geom_mosaic()`](https://friendly.github.io/ggmosaic2/reference/geom_mosaic.md)
and related layers.

## Details

The vcd package also has a function `mosaic()`, which draws a whole
mosaic plot. If vcd is attached after ggmosaic2, `mosaic()` finds vcd's
version, and `geom_mosaic(divider = mosaic("v"))` fails; write
`ggmosaic2::mosaic("v")` then. The default `divider` of the mosaic
layers, and a divider given by name (`divider = c("vspine", "hspine")`),
are not affected.

## Examples

``` r
data(titanic)
ggplot(data = titanic, aes(x = product(Class, Sex))) +
  geom_mosaic(divider = mosaic("v"))
```
