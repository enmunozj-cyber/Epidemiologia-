# =============================================================================
# 05_proyecciones.R — Fase 5: modelo final, proyecciones al presente y a los 12 escenarios CMIP6, y MOP
# (M. roreri en M1 o M2; T. cacao en su M con ESPECIE=tcacao)
#   ESPECIE=tcacao Rscript scripts/05_proyecciones.R   # seleccionados de seleccionados_tcacao_franjas.csv
#   MOP=0 ...                                          # sin MOP (se agrega después; reanuda)
#
# Modelos: los seleccionados de la Fase 4 (partición franjas, background uniforme, 5 km;
# outputs/tables/seleccionados_franjas.csv) en la M indicada.
#  - 10 réplicas bootstrap por modelo (plan del autor): se remuestrean las presencias con reemplazo
#    (mismo n); el background queda fijo (criterio propio). Ajuste con kuenm2:::glmnet_mx (el mismo
#    de la calibración).
#  - Mapa final: mediana de las predicciones (cloglog) de todas las réplicas de todos los modelos
#    seleccionados (mediana de réplicas y de modelos: plan y decisión del autor, 2026-12-05). También
#    el rango intercuartílico (incertidumbre por réplica y modelo).
#  - Proyección sin clamping (plan del autor) a toda la extensión de las capas (Neotrópico, -120 a -30,
#    -25 a 25; área de estudio del proyecto); la calibración es solo en la M.
#  - Umbral binario: 5 % de omisión de las presencias de calibración sobre el mapa de la mediana del
#    presente (Ramírez-Gil & Peterson 2019; Ramírez-Gil et al. 2021); se aplica a todos los escenarios.
#  - MOP (Owens et al. 2013) con el paquete mop: referencia = background de la M; tipo "detailed"
#    (extrapolación estricta por variable) y distancia al 1 % más cercano de la referencia.
#  - Colinealidad de las variables del set en cada escenario futuro, en los puntos de background
#    (Feng et al. 2019, D7).
#
# Uso (desde modelo_nicho_moniliasis/):
#   M=M1 Rscript scripts/05_proyecciones.R
#   M=M1 SOLO_PRESENTE=1 Rscript scripts/05_proyecciones.R   # prueba: solo el presente
#   MOP_DIST=0 ... sin distancia MOP (solo extrapolación estricta)
# =============================================================================

suppressPackageStartupMessages({
  library(kuenm2)
  library(maxnet)   # hinge() y thresholds() para fórmulas con features h/t
  library(terra)
  library(dplyr)
  library(readr)
})
stopifnot("Se requiere kuenm2 0.1.4 (el script usa funciones internas)" = packageVersion("kuenm2") == "0.1.4")
stopifnot("Ejecuta desde la raíz del proyecto (modelo_nicho_moniliasis/)" = dir.exists("scripts"))
t_inicio <- Sys.time()

ESPECIE  <- Sys.getenv("ESPECIE", "mroreri")   # mroreri o tcacao (hospedero, Fase 7)
stopifnot(ESPECIE %in% c("mroreri", "tcacao"))
M        <- Sys.getenv("M", if (ESPECIE == "tcacao") "Mtc" else "M1")
N_REP    <- 10
SOLO_PRESENTE <- Sys.getenv("SOLO_PRESENTE") == "1"
HACER_MOP <- Sys.getenv("MOP", "1") == "1"   # MOP=0: solo proyecciones (el MOP se puede agregar después)
MOP_DIST <- Sys.getenv("MOP_DIST", "1") == "1"
# Auditoría (2026-12-06), solo M. roreri:
#   CLAMP=1    clamping: cada variable se recorta al rango de los datos de ajuste (presencias + background
#              de la M), como el clamping de maxnet. Salidas con sufijo _clamp.
#   BG_SESGO=1 modelos seleccionados con background con sesgo (seleccionados_franjas_bgsesgo.csv) y ese
#              background. Salidas con sufijo _bgsesgo.
CLAMP    <- Sys.getenv("CLAMP") == "1"
BG_SESGO <- Sys.getenv("BG_SESGO") == "1"
# Núcleos para la distancia MOP (~31 min por escenario con 1 núcleo en el equipo de 7.8 GB)
MOP_CORES <- as.integer(Sys.getenv("MOP_CORES", "4"))
UMBRAL   <- 0.05
SETS <- list(
  set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
  set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
  set3 = c("bio13", "bio17", "bio6", "bio4", "bio2")
)
MS <- list(M1 = list(poly = "data/processed/M1_grinnell.gpkg",            bg = "data/processed/background_M1_grinnell.csv"),
           M2 = list(poly = "data/processed/M2_ecorregiones_buffer.gpkg", bg = "data/processed/background_M2_ecorregiones_buffer.csv"))
F_PRES <- "data/processed/mroreri_thin5km.csv"
F_SEL  <- "outputs/tables/seleccionados_franjas.csv"
ESP_NOMBRE <- "Moniliophthora roreri"
if (ESPECIE == "tcacao") {
  f_mtc <- list.files("data/processed", pattern = "^Mtc_.*\\.gpkg$", full.names = TRUE)
  stopifnot("Falta la M de T. cacao (scripts/03b_M_tcacao.R)" = length(f_mtc) == 1)
  MS <- list(Mtc = list(poly = f_mtc, bg = sub("\\.gpkg$", ".csv", sub("/Mtc_", "/background_Mtc_", f_mtc))))
  F_PRES <- "data/processed/tcacao_celda2.5m.csv"
  F_SEL  <- "outputs/tables/seleccionados_tcacao_franjas.csv"
  ESP_NOMBRE <- "Theobroma cacao"
}
stopifnot(M %in% names(MS))
if (BG_SESGO) {
  stopifnot("BG_SESGO solo aplica a M. roreri" = ESPECIE == "mroreri")
  F_SEL <- "outputs/tables/seleccionados_franjas_bgsesgo.csv"
  MS[[M]]$bg <- sprintf("data/processed/background_%s_sesgo_tcacao.csv", M)
}
SUF <- paste0(if (BG_SESGO) "_bgsesgo", if (CLAMP) "_clamp")
DIR_R <- file.path("outputs/rasters", ESPECIE, paste0(M, SUF))
dir.create(DIR_R, recursive = TRUE, showWarnings = FALSE)

escenarios <- c(presente = "data/env/present/wc21_2.5m_bio_neotropico.tif")
if (!SOLO_PRESENTE) {
  fut <- sort(list.files("data/env/future", pattern = "_bio_neotropico\\.tif$", full.names = TRUE))
  stopifnot("Faltan escenarios CMIP6 (se esperan 12)" = length(fut) == 12)
  escenarios <- c(escenarios, setNames(fut, sub("_bio_neotropico\\.tif$", "", basename(fut))))
}

sel <- read_csv(F_SEL, show_col_types = FALSE) |>
  filter(adelgazamiento == "5km", M == !!M)
stopifnot(nrow(sel) > 0)
vars_todas <- unique(unlist(SETS[unique(sel$set)]))

pres <- read_csv(F_PRES, show_col_types = FALSE)
pres <- pres[is.related(vect(pres, geom = c("lon", "lat"), crs = "EPSG:4326"), vect(MS[[M]]$poly), "intersects"), ]
bg   <- read_csv(MS[[M]]$bg, show_col_types = FALSE)
bio0 <- rast(escenarios[["presente"]])
occ  <- data.frame(terra::extract(bio0[[vars_todas]], as.matrix(pres[, c("lon", "lat")])))
occ  <- occ[complete.cases(occ), , drop = FALSE]
bgd  <- as.data.frame(bg)[, vars_todas, drop = FALSE]
message(sprintf("[%s] %d modelos seleccionados, %d presencias, %d puntos de background, %d escenarios",
                M, nrow(sel), nrow(occ), nrow(bgd), length(escenarios)))

# Ajuste: modelos x réplicas bootstrap ------------------------------------------------------------
ajustes <- list()
for (i in seq_len(nrow(sel))) {
  s <- sel[i, ]; vars <- SETS[[s$set]]
  ud <- rbind(data.frame(pr_bg = 1, x = 0, y = 0, occ[, vars]), data.frame(pr_bg = 0, x = 0, y = 0, bgd[, vars]))
  d <- prepare_user_data(algorithm = "maxnet", user_data = ud, pr_bg = "pr_bg", species = ESP_NOMBRE,
                         x = "x", y = "y", features = s$Features, r_multiplier = s$R_multiplier,
                         min_number = length(vars), partition_method = "kfolds", n_partitions = 4)
  f <- as.formula(d$formula_grid$Formulas[1])
  cd <- d$calibration_data
  ip <- which(cd$pr_bg == 1); ib <- which(cd$pr_bg == 0)
  set.seed(2026 + i)
  for (r in seq_len(N_REP)) {
    idx <- c(sample(ip, length(ip), replace = TRUE), ib)
    m <- kuenm2:::glmnet_mx(p = cd$pr_bg[idx], data = cd[idx, ], f = f, regmult = s$R_multiplier, calculate_AIC = FALSE)
    ajustes[[length(ajustes) + 1]] <- list(modelo = sprintf("%s %s rm %s", s$set, s$Features, s$R_multiplier),
                                           rep = r, vars = vars, fit = m)
  }
}
message(sprintf("  %d ajustes (%d modelos x %d réplicas)", length(ajustes), nrow(sel), N_REP))

rango <- sapply(rbind(occ, bgd)[, vars_todas, drop = FALSE], range)   # 2 x variables
predecir <- function(vals) {
  if (CLAMP) for (v in vars_todas) vals[[v]] <- pmin(pmax(vals[[v]], rango[1, v]), rango[2, v])
  sapply(ajustes, function(a) as.numeric(kuenm2:::predict.glmnet_mx(a$fit, newdata = vals[, a$vars, drop = FALSE],
                                                                    type = "cloglog")))
}

# Proyección por escenario ------------------------------------------------------------------------
resumen <- list(); colin <- list(); umbral <- NA_real_
ref_mop <- bgd   # referencia del MOP: condiciones de la M (background)
for (e in names(escenarios)) {
  t0 <- Sys.time()
  r <- rast(escenarios[[e]])[[vars_todas]]
  celdas <- which(!is.na(values(r[[1]], mat = FALSE)))
  vals <- as.data.frame(values(r, mat = TRUE)[celdas, , drop = FALSE])
  ok <- complete.cases(vals); celdas <- celdas[ok]; vals <- vals[ok, , drop = FALSE]
  f_pred <- file.path(DIR_R, paste0(e, ".tif")); f_mop <- file.path(DIR_R, paste0("mop_", e, ".tif"))
  # Reanudar: si la predicción ya existe, se lee; el MOP se calcula solo si falta (y si MOP=1)
  ya <- file.exists(f_pred)
  if (ya) {
    message(sprintf("  [%s] predicción ya calculada: se lee", e))
    prev <- rast(f_pred); med <- values(prev[[1]], mat = FALSE)[celdas]; iqr <- values(prev[[2]], mat = FALSE)[celdas]
  } else {
    P <- predecir(vals)                                           # celdas x (modelos x réplicas)
    med <- apply(P, 1, median); iqr <- apply(P, 1, IQR); rm(P); gc()
  }

  if (e == "presente") {
    # Umbral: 5 % de omisión de las presencias sobre la mediana del presente
    pp <- apply(predecir(occ), 1, median)
    umbral <- quantile(pp, UMBRAL, names = FALSE)
    message(sprintf("  umbral (5 %% de omisión de calibración): %.3f", umbral))
  }
  if (!ya) {
    out <- rast(r[[1]]); names(out) <- "x"
    out_med <- out; out_med[celdas] <- med; names(out_med) <- "mediana_cloglog"
    out_iqr <- out; out_iqr[celdas] <- iqr; names(out_iqr) <- "iqr_cloglog"
    out_bin <- out; out_bin[celdas] <- as.integer(med >= umbral); names(out_bin) <- "presente_umbral5"
    writeRaster(c(out_med, out_iqr, out_bin), f_pred, overwrite = TRUE,
                gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"), datatype = "FLT4S")
  }
  if (HACER_MOP && !file.exists(f_mop)) {
    # MOP (Owens et al. 2013)
    mp <- mop::mop(m = ref_mop, g = r, type = "detailed", calculate_distance = MOP_DIST,
                   where_distance = "in_range", scale = TRUE, center = TRUE, percentage = 1,
                   parallel = MOP_CORES > 1, n_cores = MOP_CORES, progress_bar = FALSE)
    capas_mop <- c(mp$mop_basic, mp$mop_simple)
    names(capas_mop) <- c("extrapolacion_estricta", "n_variables_fuera_de_rango")
    if (MOP_DIST) { d_mop <- mp$mop_distances; names(d_mop) <- "distancia_mop"; capas_mop <- c(d_mop, capas_mop) }
    writeRaster(capas_mop, f_mop, overwrite = TRUE, gdal = c("COMPRESS=DEFLATE"))
    rm(mp); gc()
  }
  extrap <- if (file.exists(f_mop)) values(rast(f_mop)[["extrapolacion_estricta"]], mat = FALSE)[celdas] else
    rep(NA_real_, length(celdas))
  sin_mop <- all(is.na(extrap)) && !file.exists(f_mop)
  if (!sin_mop) extrap[is.na(extrap)] <- 0

  # Colinealidad del set en el escenario (puntos de background de la M)
  if (e != "presente") {
    vb <- as.data.frame(terra::extract(r, as.matrix(bg[, c("lon", "lat")])))[, vars_todas, drop = FALSE]
    for (s in unique(sel$set)) {
      cm <- cor(vb[, SETS[[s]]], use = "complete.obs"); diag(cm) <- NA
      vif <- tryCatch(max(usdm::vif(vb[, SETS[[s]]])$VIF), error = function(e) NA_real_)
      colin[[length(colin) + 1]] <- tibble(M = M, escenario = e, set = s, max_abs_r = max(abs(cm), na.rm = TRUE),
                                           max_VIF = vif)
    }
  }
  # Superficie y estadísticos (área por celda en km2)
  area <- cellSize(r[[1]], unit = "km")[celdas][, 1]
  resumen[[e]] <- tibble(M = M, escenario = e, celdas = length(celdas), umbral = umbral,
                         area_idonea_km2 = sum(area[med >= umbral]),
                         idoneidad_mediana = median(med), iqr_medio = mean(iqr),
                         area_extrapolacion_km2 = if (sin_mop) NA_real_ else sum(area[extrap > 0]),
                         area_idonea_en_extrapolacion_km2 = if (sin_mop) NA_real_ else sum(area[med >= umbral & extrap > 0]))
  message(sprintf("  [%s] %.1f min", e, as.numeric(difftime(Sys.time(), t0, units = "mins"))))
}

resumen <- bind_rows(resumen) |>
  mutate(cambio_area_pct = 100 * (area_idonea_km2 / area_idonea_km2[escenario == "presente"] - 1))
write_csv(resumen, sprintf("outputs/tables/proyecciones_%s_%s%s.csv", ESPECIE, M, SUF))
if (length(colin)) write_csv(bind_rows(colin), sprintf("outputs/tables/colinealidad_futuro_%s_%s%s.csv", ESPECIE, M, SUF))

options(width = 200)
cat("\n===== Proyecciones (", M, ") =====\n"); print(as.data.frame(resumen), row.names = FALSE, digits = 4)
if (length(colin)) { cat("\n===== Colinealidad en escenarios futuros =====\n"); print(as.data.frame(bind_rows(colin)), row.names = FALSE, digits = 3) }
cat("\nTiempo total:", format(round(difftime(Sys.time(), t_inicio, units = "mins"), 1)), "\n")
