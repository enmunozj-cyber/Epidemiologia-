# =============================================================================
# 07_riesgo.R — Fase 7: mapa de riesgo por suma de mapas binarios (adaptado de Ramírez-Gil et al. 2021, Fig. 4)
#
# Binarios con el umbral de 5 % de omisión de cada especie (Fase 5). M. roreri: modelo de M1 (principal);
# T. cacao: modelo de su M. En los futuros, la idoneidad de cada especie es la mediana de los 3 GCM
# (plan del autor) y se binariza con el umbral del presente de esa especie.
# Categorías (CLAUDE.md, Fase 7; criterio propio adaptado de Ramírez-Gil et al. 2021, Fig. 4;
# decisión del autor 2026-12-06). El hospedero es siempre el del escenario.
#   Presente:
#     0 sin hospedero       T. cacao no apto
#     1 riesgo bajo         T. cacao apto, M. roreri no apto
#     2 riesgo actual       T. cacao apto y M. roreri apto
#   Futuro (cada escenario):
#     0 sin hospedero       T. cacao no apto en el escenario
#     1 riesgo bajo         cacao apto; M. roreri no apto ni en el presente ni en el futuro
#     2 riesgo persistente  cacao apto; M. roreri apto en el presente y en el futuro
#     3 riesgo nuevo        cacao apto; M. roreri apto solo en el futuro
#     4 riesgo en retroceso cacao apto; M. roreri apto en el presente pero no en el futuro
#
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/07_riesgo.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(readr)
  library(ggplot2)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
dir.create("outputs/rasters/riesgo", recursive = TRUE, showWarnings = FALSE)

D_MR <- "outputs/rasters/mroreri/M1"; D_TC <- "outputs/rasters/tcacao/Mtc"
u_mr <- read_csv("outputs/tables/proyecciones_mroreri_M1.csv", show_col_types = FALSE)$umbral[1]
u_tc <- read_csv("outputs/tables/proyecciones_tcacao_Mtc.csv", show_col_types = FALSE)$umbral[1]
GCM <- c("IPSL-CM6A-LR", "MIROC6", "MPI-ESM1-2-HR")
ESC <- expand.grid(ssp = c("ssp245", "ssp585"), periodo = c("2041-2060", "2061-2080"), stringsAsFactors = FALSE)

idon <- function(d, esc) rast(file.path(d, paste0(esc, ".tif")))[["mediana_cloglog"]]
idon_fut <- function(d, ssp, per) median(rast(lapply(GCM, function(g) idon(d, sprintf("%s_%s_%s", g, ssp, per)))))

mr0 <- idon(D_MR, "presente") >= u_mr
tc0 <- idon(D_TC, "presente") >= u_tc
codigo <- function(tc, mr_esc) {
  r <- ifel(!tc, 0, ifel(mr0 & mr_esc, 2, ifel(mr_esc, 3, ifel(mr0, 4, 1))))
  names(r) <- "riesgo"; r
}
mapas <- list(presente = codigo(tc0, mr0))  # en el presente mr_esc = mr0: solo códigos 0-2
for (i in seq_len(nrow(ESC))) {
  s <- ESC$ssp[i]; p <- ESC$periodo[i]
  mapas[[sprintf("%s_%s", s, p)]] <- codigo(idon_fut(D_TC, s, p) >= u_tc, idon_fut(D_MR, s, p) >= u_mr)
}
for (n in names(mapas)) writeRaster(mapas[[n]], sprintf("outputs/rasters/riesgo/riesgo_%s.tif", n),
                                    overwrite = TRUE, datatype = "INT1U", gdal = "COMPRESS=DEFLATE")

# Áreas por categoría: total (Neotrópico, extensión de las capas) y Colombia
col <- terra::aggregate(geodata::gadm("COL", level = 1, path = "data/raw"))
area <- cellSize(mapas$presente, unit = "km")
cats <- c(`0` = "sin hospedero", `1` = "riesgo bajo", `2` = "riesgo persistente", `3` = "riesgo nuevo",
          `4` = "riesgo en retroceso")
tab <- bind_rows(lapply(names(mapas), function(n) {
  r <- mapas[[n]]
  tot <- zonal(area, r, fun = "sum", na.rm = TRUE); names(tot) <- c("codigo", "area_km2")
  rc <- mask(crop(r, col), col); ac <- mask(crop(area, col), col)
  co <- zonal(ac, rc, fun = "sum", na.rm = TRUE); names(co) <- c("codigo", "area_colombia_km2")
  full_join(tot, co, by = "codigo") |> mutate(escenario = n, .before = 1)
})) |>
  mutate(categoria = ifelse(escenario == "presente" & codigo == 2, "riesgo actual", cats[as.character(codigo)]),
         .after = codigo) |>
  group_by(escenario) |>
  mutate(pct = 100 * area_km2 / sum(area_km2, na.rm = TRUE),
         pct_colombia = 100 * area_colombia_km2 / sum(area_colombia_km2, na.rm = TRUE)) |> ungroup()
write_csv(tab, "outputs/tables/riesgo_areas.csv")

# Figura: presente y 4 escenarios
paises <- geodata::world(resolution = 3, level = 0, path = "data/raw")
paises <- crop(paises, ext(-120, -30, -25, 25))
ley <- c(`0` = "0 sin hospedero", `1` = "1 riesgo bajo", `2` = "2 riesgo actual (presente) o persistente (futuro)",
         `3` = "3 riesgo nuevo", `4` = "4 riesgo en retroceso")
df <- bind_rows(lapply(names(mapas), function(n) {
  a <- as.data.frame(aggregate(mapas[[n]], fact = 2, fun = "modal", na.rm = TRUE), xy = TRUE, na.rm = TRUE)
  mutate(a, escenario = n)
})) |>
  mutate(categoria = factor(ley[as.character(riesgo)], levels = ley),
         escenario = factor(escenario, levels = names(mapas),
                            labels = c("Presente", "SSP2-4.5 2041-2060", "SSP5-8.5 2041-2060",
                                       "SSP2-4.5 2061-2080", "SSP5-8.5 2061-2080")[seq_along(mapas)]))
g <- ggplot(df) +
  geom_raster(aes(x, y, fill = categoria)) +
  geom_sf(data = sf::st_as_sf(paises), fill = NA, colour = "grey30", linewidth = 0.15) +
  scale_fill_manual(values = setNames(c("grey88", "#8ecae6", "#d62828", "#f4a261", "#7b2cbf"), ley),
                    name = NULL, drop = FALSE) +
  guides(fill = guide_legend(nrow = 2)) +
  coord_sf(xlim = c(-120, -30), ylim = c(-25, 25), expand = FALSE) +
  facet_wrap(~ escenario, ncol = 2) +
  labs(title = "Riesgo de moniliasis del cacao en el Neotrópico", x = NULL, y = NULL,
       caption = paste0("Suma de mapas binarios de T. cacao y M. roreri (umbral de 5 % de omisión; ",
                        sprintf("M. roreri %.3f, T. cacao %.3f", u_mr, u_tc), "). Futuros: mediana de 3 GCM ",
                        "(IPSL-CM6A-LR, MIROC6, MPI-ESM1-2-HR).\nHospedero: T. cacao apto en cada escenario. ",
                        "Futuro: persistente = M. roreri apto hoy y en el futuro; nuevo = apto solo en el futuro; ",
                        "en retroceso = apto hoy pero no en el futuro.\nAdaptado de Ramírez-Gil et al. (2021), Fig. 4 ",
                        "(criterio propio, decisión del autor 2026-12-06).")) +
  theme_bw(base_size = 9) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom", axis.text = element_text(size = 6))
ggsave("outputs/figs/riesgo.png", g, width = 9, height = 10, dpi = 300)
file.copy("outputs/figs/riesgo.png", "outputs/figs/finales/fig9_riesgo.png", overwrite = TRUE)

options(width = 200)
cat("\n===== Área por categoría de riesgo =====\n")
print(as.data.frame(tab), row.names = FALSE, digits = 4)
