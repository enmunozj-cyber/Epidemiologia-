# =============================================================================
# 03b_M_tcacao.R — Fase 3 de Theobroma cacao: área accesible M
#   Principal: grinnell con los mismos parámetros que M1 de M. roreri (03_M.R): kernel lognormal,
#   sdlog 1.0 píxeles de 10', 4 dispersores, 25 eventos, 10 réplicas, mismas variables de la PCA.
#   Respaldo (decisión del autor, 2026-12-05): si grinnell no cabe en memoria o tardaría > 6 h,
#   el método de M2 (ecorregiones RESOLVE 2017 con presencias + buffer de 250 km).
#
# Uso (desde modelo_nicho_moniliasis/):
#   PRUEBA_GRINNELL=1 Rscript scripts/03b_M_tcacao.R   # 1 réplica y 2 eventos: mide tiempo y memoria
#   Rscript scripts/03b_M_tcacao.R                     # grinnell completo
#   METODO=ecorregiones Rscript scripts/03b_M_tcacao.R # respaldo
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(grinnell)
  library(dplyr)
  library(readr)
  library(usdm)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
dir.create("data/processed/grinnell_tcacao", recursive = TRUE, showWarnings = FALSE)
t_inicio <- Sys.time()

F_PRES   <- "data/processed/tcacao_celda2.5m.csv"
F_BIO    <- "data/env/present/wc21_2.5m_bio_neotropico.tif"
METODO   <- Sys.getenv("METODO", "grinnell")
PRUEBA   <- Sys.getenv("PRUEBA_GRINNELL") == "1"
N_BG     <- 10000
SETS <- list(set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
             set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
             set3 = c("bio13", "bio17", "bio6", "bio4", "bio2"))
VARS_PCA <- c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio13", "bio14", "bio15", "bio17")  # como 03_M.R
AGREGAR <- 4; KERNEL <- "log_normal"; KS <- 1.0; MAX_DISP <- 4
EVENTOS <- if (PRUEBA) 2 else 25
REPLICAS <- if (PRUEBA) 1 else 10
UMBRAL_IDON <- 5; UMBRAL_ACC <- 5; PROP_INICIO <- 0.5; SEMILLA <- 1
BUFFER_KM <- 250
set.seed(2026)

pres <- read_csv(F_PRES, show_col_types = FALSE)
pres_v <- vect(pres, geom = c("lon", "lat"), crs = "EPSG:4326", keepgeom = TRUE)
bio <- rast(F_BIO)
message(sprintf("T. cacao: %d presencias (1 por celda de 2.5'); método %s%s", nrow(pres), METODO, if (PRUEBA) " (prueba)" else ""))

if (METODO == "grinnell") {
  env10 <- terra::aggregate(bio[[VARS_PCA]], fact = AGREGAR, fun = "mean", na.rm = TRUE)
  dat <- data.frame(species = "Theobroma_cacao", longitude = pres$lon, latitude = pres$lat)
  out <- file.path("data/processed/grinnell_tcacao", if (PRUEBA) "prueba" else sprintf("ks_%.1f", KS))
  t0 <- Sys.time()
  sim <- M_simulationR(data = dat, current_variables = env10,
                       starting_proportion = PROP_INICIO, sampling_rule = "random", barriers = NULL,
                       project = FALSE, dispersal_kernel = KERNEL, kernel_spread = KS,
                       max_dispersers = MAX_DISP, suitability_threshold = UMBRAL_IDON,
                       replicates = REPLICAS, dispersal_events = EVENTOS,
                       access_threshold = UMBRAL_ACC, set_seed = SEMILLA,
                       output_directory = out, overwrite = TRUE)
  min_sim <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
  cat(sprintf("\nSimulación: %.1f min (%d réplica(s) x %d eventos); memoria máxima de R (gc): %.0f MB\n",
              min_sim, REPLICAS, EVENTOS, sum(gc()[, 6])))
  if (PRUEBA) {
    cat(sprintf("Estimación lineal del completo (10 réplicas x 25 eventos): %.0f min\n",
                min_sim * (10 * 25) / (REPLICAS * EVENTOS)))
    quit(save = "no")
  }
  M <- terra::aggregate(vect(file.path(out, "accessible_area_M.shp"))); crs(M) <- "EPSG:4326"
  M$M <- "Mtc_grinnell"
  f_m <- "data/processed/Mtc_grinnell.gpkg"
} else {
  # Respaldo: mismo método que M2 de M. roreri (03_M.R)
  dir_eco <- "data/raw/ecoregions"
  shp <- list.files(dir_eco, pattern = "[.]shp$", full.names = TRUE, recursive = TRUE)
  if (!length(shp)) {
    unzip(file.path(dir_eco, "Ecoregions2017.zip"), exdir = dir_eco)
    shp <- list.files(dir_eco, pattern = "[.]shp$", full.names = TRUE, recursive = TRUE)
  }
  eco <- makeValid(vect(shp[1], extent = ext(-125, -25, -30, 30)))
  dentro <- relate(pres_v, eco, "intersects")
  idx <- which(colSums(dentro) > 0)
  sin_eco <- which(rowSums(dentro) == 0)
  if (length(sin_eco)) idx <- union(idx, nearest(pres_v[sin_eco], eco)$to_id)
  buf <- terra::aggregate(buffer(pres_v, BUFFER_KM * 1000))
  M <- terra::aggregate(terra::intersect(terra::aggregate(eco[idx]), buf))
  M$M <- "Mtc_ecorregiones_buffer"
  f_m <- "data/processed/Mtc_ecorregiones_buffer.gpkg"
}
writeVector(M, f_m, overwrite = TRUE)

# Background de 10 000 puntos y colinealidad de los 3 sets (como 03_M.R) ---------------------------
env_m <- mask(crop(bio, M), M)
bg <- as.data.frame(spatSample(env_m[[1]], size = N_BG, method = "random", na.rm = TRUE, xy = TRUE,
                               values = FALSE, replace = FALSE))
bg <- bind_cols(rename(bg, lon = x, lat = y), terra::extract(env_m, as.matrix(bg[, c("x", "y")])))
f_bg <- sprintf("data/processed/background_%s.csv", M$M)
write_csv(bg, f_bg)
col <- bind_rows(lapply(names(SETS), function(s) {
  v <- SETS[[s]]; rr <- cor(bg[, v]); diag(rr) <- NA
  tibble(M = M$M, set = s, max_abs_r = round(max(abs(rr), na.rm = TRUE), 3),
         max_VIF = round(max(usdm::vif(bg[, v])$VIF), 2))
})) |> mutate(cumple = max_abs_r <= 0.8 & max_VIF <= 10)
write_csv(col, "outputs/tables/colinealidad_background_tcacao.csv")

options(width = 200)
cat("\nM:", M$M, "| área:", format(round(expanse(M, unit = "km")), big.mark = " "), "km² | presencias dentro:",
    sum(is.related(pres_v, M, "intersects")), "de", nrow(pres), "\n")
cat("Background:", nrow(bg), "puntos ->", f_bg, "\n\n")
print(as.data.frame(col), row.names = FALSE)
cat("\nTiempo total:", format(round(difftime(Sys.time(), t_inicio, units = "mins"), 1)), "\n")
