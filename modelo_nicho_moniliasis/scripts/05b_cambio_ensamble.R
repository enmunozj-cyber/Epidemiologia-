# =============================================================================
# 05b_cambio_ensamble.R — Cambio del área idónea del mapa de consenso (mediana de 3 GCM), además de la
# mediana de los cambios por GCM que da 05_proyecciones.R (auditoría, 2026-12-07).
#
# Dos resúmenes posibles por escenario SSP x periodo:
#   (a) mediana_cambios_gcm: mediana de los 3 cambios de área por GCM (tablas proyecciones_*.csv);
#   (b) cambio_mapa_mediana: idoneidad mediana celda a celda de los 3 GCM, binarizada con el umbral del
#       presente; es el mapa que usan el riesgo (07_riesgo.R) y el cruce con el MOP (07c).
# Ambos se guardan, con el rango por GCM (mín. y máx.).
#
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/05b_cambio_ensamble.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(readr)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))

GCM <- c("IPSL-CM6A-LR", "MIROC6", "MPI-ESM1-2-HR")
ESC <- expand.grid(ssp = c("ssp245", "ssp585"), periodo = c("2041-2060", "2061-2080"), stringsAsFactors = FALSE)
VAR <- tibble(especie = c("mroreri", "mroreri", "mroreri", "mroreri", "mroreri", "tcacao"),
              M = c("M1", "M1_clamp", "M1_bgsesgo", "M1_bgsesgo_clamp", "M2", "Mtc"))

res <- list()
for (j in seq_len(nrow(VAR))) {
  esp <- VAR$especie[j]; m <- VAR$M[j]
  D <- file.path("outputs/rasters", esp, m)
  f_tab <- sprintf("outputs/tables/proyecciones_%s_%s.csv", esp, m)
  if (!file.exists(f_tab)) { message("Falta ", f_tab, ": se omite"); next }
  tab <- read_csv(f_tab, show_col_types = FALSE)
  u <- tab$umbral[1]
  idon <- function(e) rast(file.path(D, paste0(e, ".tif")))[["mediana_cloglog"]]
  p0 <- idon("presente"); area <- cellSize(p0, unit = "km")
  A <- function(x) global(area * x, "sum", na.rm = TRUE)[[1]]
  a0 <- A(p0 >= u)
  for (i in seq_len(nrow(ESC))) {
    es <- sprintf("%s_%s_%s", GCM, ESC$ssp[i], ESC$periodo[i])
    cg <- tab$cambio_area_pct[match(es, tab$escenario)]
    res[[length(res) + 1]] <- tibble(
      especie = esp, M = m, ssp = ESC$ssp[i], periodo = ESC$periodo[i],
      mediana_cambios_gcm = median(cg), min_gcm = min(cg), max_gcm = max(cg),
      cambio_mapa_mediana = 100 * (A(median(rast(lapply(es, idon))) >= u) / a0 - 1))
  }
  message(m, " listo")
}
out <- bind_rows(res)
write_csv(out, "outputs/tables/cambio_area_ensamble.csv")
print(as.data.frame(out |> mutate(across(where(is.numeric), ~ round(.x, 1)))), row.names = FALSE)
