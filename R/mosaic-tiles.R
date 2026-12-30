#' Get the tiles of a mosaic plot as a data frame
#'
#' Returns the tiles that a mosaic layer draws, one row per tile, with the
#' variables under their own names, the position of the tile, its count and
#' proportions, and, with a model, its expected frequency and residual. Use it
#' to look up the numbers behind a plot, or as the `data` of another layer, such
#' as `ggfittext::geom_fit_text()` or `ggrepel::geom_text_repel()`.
#'
#' The tiles are computed by building the plot, so they agree with what is
#' drawn: the divider, gaps, facets, model and [mosaic_settings()] are all taken
#' into account.
#'
#' Positions are those before any `coord_flip()`, as other layers need them. In
#' a layer that uses the result, set `inherit.aes = FALSE`, since the plot's own
#' mapping has `product()`, which only the mosaic layers understand.
#'
#' @param plot A ggplot with a tile layer: [geom_mosaic()], [stat_mosaic()] or
#'   [geom_mosaic_text()].
#' @param layer Number of the layer to use, counting all the layers of the plot
#'   in the order they were added. By default, the first tile layer.
#' @return A data frame with one row per tile, including empty ones, and the
#'   columns:
#' \describe{
#'   \item{Facet variables}{if the plot has facets.}
#'   \item{Mosaic variables}{in the order innermost to outermost, as in
#'     [product()]: those of `product()`, any mapped only to `fill`, `alpha` or
#'     `color`, and `conds`. An expression is named by its text, such as
#'     `factor(gear)`. A name that is also used by a column below gets a suffix,
#'     as in `x.1`.}
#'   \item{`xmin`, `xmax`, `ymin`, `ymax`}{the edges of the tile.}
#'   \item{`x`, `y`}{its center.}
#'   \item{`.n`}{the observed count (sum of the weights).}
#'   \item{`.proportion`}{the observed proportion within the parent tile: of the
#'     innermost variable, given all the others. `NA` if the parent is empty.}
#'   \item{`.joint`}{the observed proportion of the panel total.}
#'   \item{`.expected`, `.residual`}{the expected frequency and the residual (of
#'     the type `residuals_type`), if the layer has a model.}
#' }
#' @seealso [geom_mosaic_text()] to label the tiles with these values directly.
#' @export
#' @examples
#' data(titanic)
#' p <- ggplot(titanic, aes(x = product(Survived, Class), fill = Survived)) +
#'   geom_mosaic(expected = "independence")
#' mosaic_tiles(p)
#'
#' # Mark the tiles with large residuals
#' tiles <- mosaic_tiles(p)
#' p + geom_label(aes(x = x, y = y, label = round(.residual, 1)),
#'                data = subset(tiles, abs(.residual) > 4), inherit.aes = FALSE)
mosaic_tiles <- function(plot, layer = NULL) {
  if (!ggplot2::is_ggplot(plot)) {
    stop("`plot` must be a ggplot.", call. = FALSE)
  }
  is_tiles <- vapply(plot$layers, function(l) inherits(l$stat, "StatMosaic"),
                     logical(1))
  if (!any(is_tiles)) {
    stop("`plot` has no mosaic tile layer, such as geom_mosaic().", call. = FALSE)
  }
  if (is.null(layer)) {
    layer <- which(is_tiles)[1]
  } else if (!is.numeric(layer) || length(layer) != 1 ||
             !layer %in% seq_along(is_tiles)) {
    stop("`layer` must be the number of one of the plot's ", length(is_tiles),
         " layers.", call. = FALSE)
  } else if (!is_tiles[layer]) {
    stop("Layer ", layer, " is not a mosaic tile layer. Tile layers: ",
         paste(which(is_tiles), collapse = ", "), ".", call. = FALSE)
  }

  built <- ggplot2::ggplot_build(plot)
  data <- built$data[[layer]]
  spec <- built$plot$layers[[layer]]$mosaic_computed_spec

  tiles <- data.frame(
    data[c("xmin", "xmax", "ymin", "ymax")],
    x = (data$xmin + data$xmax) / 2,
    y = (data$ymin + data$ymax) / 2,
    data[intersect(c(".n", ".proportion", ".joint", ".expected", ".residual"),
                   names(data))]
  )

  # The mosaic variables, under the names the user gave them
  columns <- c(spec$marg, spec$cond)
  vars <- data[columns]
  names(vars) <- unname(spec$labels[columns])

  # The facet variables, from the panel of each tile
  panels <- built$layout$layout
  facets <- setdiff(names(panels),
                    c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y", "COORD",
                      names(vars)))
  facets <- panels[match(data$PANEL, panels$PANEL), facets, drop = FALSE]

  vars <- c(as.list(facets), as.list(vars))
  taken <- c(names(tiles), names(vars))
  names(vars) <- make.unique(taken)[-seq_along(tiles)]

  out <- data.frame(vars, tiles, check.names = FALSE)
  rownames(out) <- NULL
  out
}
