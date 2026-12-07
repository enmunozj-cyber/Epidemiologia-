# =============================================================================
# 07b_riesgo_continuo.R — Fase 7: mapa continuo de idoneidad conjunta (presente)
#
# Complementa el mapa categórico de 07_riesgo.R: muestra un gradiente de idoneidad en lugar de binarios.
# Usa la idoneidad cloglog (mediana de las réplicas) de M. roreri (M1) y T. cacao (Mtc), clima actual.
#   - Mínimo de las dos idoneidades (principal): la especie menos idónea limita el riesgo; queda en la
#     misma escala 0-1 que cada modelo.
#   - Producto (alternativa): idoneidad conjunta si las dos se tratan como independientes; penaliza más.
# Criterio propio (pendiente de revisión del autor): el método del mapa continuo y las clases de la tabla.
#
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/07b_riesgo_continuo.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(sf)
  library(dplyr)
  library(readr)
  library(ggplot2)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
dir.create("outputs/rasters/riesgo", recursive = TRUE, showWarnings = FALSE)
DIR <- "outputs/figs/finales"

mr <- rast("outputs/rasters/mroreri/M1/presente.tif")[["mediana_cloglog"]]
tc <- rast("outputs/rasters/tcacao/Mtc/presente.tif")[["mediana_cloglog"]]
conj <- c(min(mr, tc), mr * tc); names(conj) <- c("minimo", "producto")
writeRaster(conj, "outputs/rasters/riesgo/riesgo_continuo_presente.tif", overwrite = TRUE, gdal = "COMPRESS=DEFLATE")

# Área por clase de idoneidad conjunta: Neotrópico y Colombia
col <- terra::aggregate(geodata::gadm("COL", level = 1, path = "data/raw"))
area <- cellSize(conj, unit = "km")
CORTES <- c(0, 0.25, 0.5, 0.75, 1)
tabla <- function(r, a, zona) {
  cl <- classify(r, cbind(CORTES[-5], CORTES[-1], 1:4), include.lowest = TRUE)
  z <- zonal(a, cl, fun = "sum", na.rm = TRUE); names(z) <- c("clase", "area_km2")
  mutate(z, zona = zona, metodo = names(r), .before = 1)
}
tab <- bind_rows(lapply(names(conj), function(m) bind_rows(
  tabla(conj[[m]], area, "Neotropico"),
  tabla(mask(crop(conj[[m]], col), col), mask(crop(area, col), col), "Colombia")))) |>
  mutate(clase = c("0-0.25", "0.25-0.50", "0.50-0.75", "0.75-1")[clase]) |>
  group_by(zona, metodo) |> mutate(pct = 100 * area_km2 / sum(area_km2)) |> ungroup()
write_csv(tab, "outputs/tables/riesgo_continuo_areas.csv")

# Figura: filas = método, columnas = Neotrópico y Colombia
CAJA <- c(-120, -30, -25, 25)
paises <- st_as_sf(crop(geodata::world(resolution = 3, level = 0, path = "data/raw"), ext(CAJA)))
col_sf <- st_as_sf(col)
a_df <- function(r, fact) as.data.frame(aggregate(r, fact = fact, fun = "mean", na.rm = TRUE), xy = TRUE, na.rm = TRUE)
ETQ <- c(minimo = "Mínimo de las idoneidades (principal)", producto = "Producto de las idoneidades")
panel <- function(m, zona) {
  r <- if (zona == "Colombia") mask(crop(conj[[m]], col), col) else conj[[m]]
  d <- a_df(r, if (zona == "Colombia") 1 else 2); names(d)[3] <- "v"
  lim <- if (zona == "Colombia") st_bbox(col_sf)[c(1, 3, 2, 4)] + c(-0.3, 0.3, -0.3, 0.3) else CAJA
  ggplot(d) + geom_raster(aes(x, y, fill = v)) +
    geom_sf(data = if (zona == "Colombia") col_sf else paises, fill = NA, colour = "grey30", linewidth = 0.15) +
    coord_sf(xlim = lim[1:2], ylim = lim[3:4], expand = FALSE) +
    scale_fill_viridis_c(option = "inferno", limits = c(0, 1), name = "Idoneidad conjunta", direction = -1) +
    labs(subtitle = paste0(ETQ[[m]], " — ", if (zona == "Colombia") "Colombia" else "Neotrópico"), x = NULL, y = NULL) +
    theme_bw(base_size = 8) + theme(axis.text = element_text(size = 5), legend.position = "none")
}
pp <- list(panel("minimo", "Neotropico"), panel("minimo", "Colombia"),
           panel("producto", "Neotropico"), panel("producto", "Colombia"))
g <- patchwork::wrap_plots(pp, ncol = 2, widths = c(2, 1), guides = "collect") +
  patchwork::plot_annotation(
    title = "Idoneidad climática conjunta de M. roreri y T. cacao (clima actual)",
    caption = paste0("Idoneidad cloglog (mediana de 10 réplicas bootstrap) de M. roreri (M1) y T. cacao (Mtc). ",
                     "Mínimo: la especie menos idónea limita el riesgo; producto: idoneidad conjunta\nsi las dos son ",
                     "independientes. Complementa el mapa categórico (fig9): indica idoneidad climática, no presencia ",
                     "de la enfermedad. Método: criterio propio."),
    theme = theme(plot.title = element_text(face = "bold", size = 10), plot.caption = element_text(hjust = 0, size = 6.5))) &
  theme(legend.position = "bottom")
ggsave(file.path(DIR, "fig10_riesgo_continuo.png"), g, width = 9, height = 7.5, dpi = 300)

options(width = 200)
cat("\n===== Área por clase de idoneidad conjunta =====\n")
print(as.data.frame(tab), row.names = FALSE, digits = 4)
