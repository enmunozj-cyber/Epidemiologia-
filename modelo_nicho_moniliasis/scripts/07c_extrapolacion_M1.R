# =============================================================================
# 07c_extrapolacion_M1.R — Auditoría (2026-12-06): ¿la pérdida de área de M. roreri (M1) y el riesgo en
# retroceso caen en extrapolación estricta (MOP)?
#
# - Extrapolación estricta: capa "extrapolacion_estricta" del MOP de M1 (referencia = background de M1),
#   por GCM. Para los escenarios de mediana de 3 GCM (como el mapa de riesgo), una celda está en
#   extrapolación si lo está en al menos 1 de los 3 GCM (criterio conservador) o en los 3.
# - Pérdida: M. roreri apto en el presente y no apto en el escenario (umbral del presente).
# - Retroceso: código 4 de outputs/rasters/riesgo/ (además requiere cacao apto en el escenario).
# - Cambio de área "sin extrapolación": solo celdas sin extrapolación ni en el presente ni en el escenario.
#
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/07c_extrapolacion_M1.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(readr)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))

SUF <- Sys.getenv("SUF", "")   # "", "_clamp", "_bgsesgo" o "_bgsesgo_clamp" (variantes de 05_proyecciones.R)
D <- paste0("outputs/rasters/mroreri/M1", SUF); D_MOP <- "outputs/rasters/mroreri/M1"   # MOP: siempre el de M1 (background uniforme)
u <- read_csv(sprintf("outputs/tables/proyecciones_mroreri_M1%s.csv", SUF), show_col_types = FALSE)$umbral[1]
GCM <- c("IPSL-CM6A-LR", "MIROC6", "MPI-ESM1-2-HR")
ESC <- expand.grid(ssp = c("ssp245", "ssp585"), periodo = c("2041-2060", "2061-2080"), stringsAsFactors = FALSE)

idon <- function(e) rast(file.path(D, paste0(e, ".tif")))[["mediana_cloglog"]]
extr <- function(e) {                       # 1 = extrapolación estricta; 0 = no (NA del MOP = sin extrapolación)
  x <- rast(file.path(D_MOP, paste0("mop_", e, ".tif")))[["extrapolacion_estricta"]]
  x <- ifel(is.na(x), 0, ifel(x > 0, 1, 0))
  mask(x, idon("presente"))
}
p0 <- idon("presente"); mr0 <- p0 >= u
x0 <- extr("presente")
area <- cellSize(p0, unit = "km")
A <- function(m) global(area * m, "sum", na.rm = TRUE)[[1]]

fila <- function(nombre, tipo, mrf, xf, retro = NULL) {
  perd <- mr0 & !mrf
  sinx <- (x0 == 0) & (xf == 0)
  a0 <- A(mr0 & sinx); a1 <- A(mrf & sinx)
  tibble(escenario = nombre, tipo = tipo,
         cambio_area_pct = 100 * (A(mrf) / A(mr0) - 1),
         perdida_km2 = A(perd), perdida_en_extrap_pct = 100 * A(perd & xf == 1) / A(perd),
         ganancia_km2 = A(!mr0 & mrf), ganancia_en_extrap_pct = 100 * A(!mr0 & mrf & xf == 1) / A(!mr0 & mrf),
         retroceso_km2 = if (is.null(retro)) NA_real_ else A(retro),
         retroceso_en_extrap_pct = if (is.null(retro)) NA_real_ else 100 * A(retro & xf == 1) / A(retro),
         area_sin_extrap_pres_km2 = a0, area_sin_extrap_fut_km2 = a1,
         cambio_area_sin_extrap_pct = 100 * (a1 / a0 - 1),
         celdas_sin_extrap_pct_area = 100 * A(sinx) / A(!is.na(p0)))
}

res <- list()
for (i in seq_len(nrow(ESC))) {
  s <- ESC$ssp[i]; p <- ESC$periodo[i]; tag <- sprintf("%s_%s", s, p)
  es <- sprintf("%s_%s_%s", GCM, s, p)
  mrf <- median(rast(lapply(es, idon))) >= u
  xs <- rast(lapply(es, extr))
  retro <- if (SUF == "") rast(sprintf("outputs/rasters/riesgo/riesgo_%s.tif", tag)) == 4 else NULL
  res[[length(res) + 1]] <- fila(tag, "mediana 3 GCM; extrapolación en >= 1 GCM", mrf, max(xs), retro)
  res[[length(res) + 1]] <- fila(tag, "mediana 3 GCM; extrapolación en los 3 GCM", mrf, min(xs), retro)
  for (k in seq_along(es)) res[[length(res) + 1]] <- fila(es[k], "por GCM", idon(es[k]) >= u, xs[[k]])
  message(tag, " listo")
}
tab <- bind_rows(res)
write_csv(tab, sprintf("outputs/tables/extrapolacion_M1%s_perdida_retroceso.csv", SUF))
options(width = 250)
print(as.data.frame(tab |> mutate(across(where(is.numeric), ~ round(.x, 1)))), row.names = FALSE)
