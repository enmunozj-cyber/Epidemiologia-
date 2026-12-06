# =============================================================================
# 04_calibracion.R — Fase 4: calibración de Maxent (maxnet) con kuenm2
#
# - kuenm2 (prepare_user_data + calibration) con particiones definidas por el usuario.
# - Selección en tres pasos (Cobos et al. 2019): pROC p < 0.05 -> omisión (5 %) <= 5 % ->
#   ΔAICc <= 2, aplicada entre todos los candidatos (3 sets) de cada M. El AUC de evaluación se
#   reporta, pero NO se usa para seleccionar.
# - Métricas adicionales por bloque con el mismo ajuste de kuenm2 (glmnet_mx): AUC de
#   calibración y evaluación, AUCdiff, Boyce continuo y TSS.
# - Matriz de confusión por bloque (entrenar con k-1, evaluar en el bloque que queda fuera) al
#   umbral de 5 % de omisión de calibración (Ramírez-Gil & Peterson 2019; Ramírez-Gil et al. 2021).
# - Evaluación independiente (Brasil) con el modelo completo de cada seleccionado, mismo umbral.
#
# Uso (desde la raíz de modelo_nicho_moniliasis/):
#   Rscript scripts/04_calibracion.R
# Variables de entorno:
#   PRUEBA=1      prueba rápida (2 clases de features x 2 multiplicadores); salidas con sufijo _prueba
#   PARTICION=... bloques (por defecto) | franjas | checkerboard, o varias separadas por comas
#                 (p. ej. "bloques,franjas,checkerboard") para compararlas. Con más de una partición
#                 no se corre la sensibilidad al adelgazamiento (va en la corrida final, con una sola).
#   BG_SESGO=1    background ponderado por la densidad de registros de T. cacao, muestreado solo
#                 dentro de cada M (no reemplaza el background uniforme; salidas con sufijo _bgsesgo)
# =============================================================================

suppressPackageStartupMessages({
  library(kuenm2)
  library(maxnet)   # hinge() y thresholds(): las fórmulas de kuenm2 con features h/t los buscan en la sesión
  library(ENMeval)
  library(terra)
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(parallel)
  library(CoordinateCleaner)
})

# El script usa funciones internas de kuenm2 (kuenm2:::glmnet_mx, kuenm2:::predict.glmnet_mx),
# que pueden cambiar sin aviso entre versiones
stopifnot("Se requiere kuenm2 0.1.4 (el script usa funciones internas)" = packageVersion("kuenm2") == "0.1.4")
stopifnot("Ejecuta desde la raíz del proyecto (modelo_nicho_moniliasis/)" = dir.exists("scripts"))
dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/figs", recursive = TRUE, showWarnings = FALSE)
t_inicio <- Sys.time()

# Parámetros -------------------------------------------------------------------
SETS <- list(
  set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
  set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
  set3 = c("bio13", "bio17", "bio6", "bio4", "bio2")
)
FEATURES <- c("l", "q", "lq", "lp", "lqp", "lqh")
RM       <- c(0.1, 0.25, 0.5, 1, 2, 3, 4)
PRUEBA   <- Sys.getenv("PRUEBA") == "1"
if (PRUEBA) { FEATURES <- c("l", "lq"); RM <- c(1, 2) }   # prueba rápida del flujo
PARTICIONES <- trimws(strsplit(Sys.getenv("PARTICION", "bloques"), ",")[[1]])
stopifnot("PARTICION debe ser bloques, franjas o checkerboard" =
            all(PARTICIONES %in% c("bloques", "franjas", "checkerboard")))
COMPARAR <- length(PARTICIONES) > 1
BG_SESGO <- Sys.getenv("BG_SESGO") == "1"

ERROR    <- c(5, 10)    # % de error para omisión y pROC
OMISION_MAX <- 5        # % (paso 2)
P_PROC   <- 0.05        # paso 1
DELTA_AIC <- 2          # paso 3
UMBRAL   <- 0.05        # omisión de calibración para binarizar, TSS y matriz de confusión
                        # (Ramírez-Gil & Peterson 2019; Ramírez-Gil et al. 2021)
CHECKER_AGG <- c(10, 2) # get.checkerboard jerárquico (4 grupos): celdas de 10 x 2.5' (~46 km) y
                        # agregación x2 (~93 km). Criterio propio.
# 4 procesos paralelos (decisión del autor, 2026-12-05: equipo de 7.8 GB de RAM); NCORES=... lo cambia
NCORES   <- min(as.integer(Sys.getenv("NCORES", "4")), max(1, detectCores() - 2))

# Background con sesgo de muestreo (BG_SESGO=1). Criterio propio: densidad de registros de
# T. cacao suavizada con un kernel gaussiano, como en el enfoque de grupo objetivo (Phillips et al. 2009)
N_BG           <- 10000
SESGO_AGG      <- 4      # la densidad se calcula a 10' (4 x 2.5') para que el suavizado sea rápido
SESGO_SIGMA_KM <- 50     # desviación estándar del kernel gaussiano (criterio propio)
F_TCACAO_ZIP   <- "data/raw/0012519-261118162104854.zip"

F_BIO <- "data/env/present/wc21_2.5m_bio_neotropico.tif"
F_EVAL_IND <- "data/raw/evaluacion_independiente.csv"
MS <- list(
  M1 = list(poly = "data/processed/M1_grinnell.gpkg",            bg = "data/processed/background_M1_grinnell.csv"),
  M2 = list(poly = "data/processed/M2_ecorregiones_buffer.gpkg", bg = "data/processed/background_M2_ecorregiones_buffer.csv")
)
F_PRES <- c(`5km` = "data/processed/mroreri_thin5km.csv",
            `10km` = "data/processed/mroreri_thin10km.csv",
            `20km` = "data/processed/mroreri_thin20km.csv")
M_SENS <- "M1"   # M principal (fase 3) para el análisis de sensibilidad al adelgazamiento

# ESPECIE=tcacao: hospedero (Fase 7). Misma calibración en su M (03b_M_tcacao.R), presencias de
# 1 registro por celda de 2.5'; sin evaluación independiente (Brasil) ni sensibilidad al adelgazamiento.
ESPECIE <- Sys.getenv("ESPECIE", "mroreri")
stopifnot(ESPECIE %in% c("mroreri", "tcacao"))
ESP_NOMBRE <- if (ESPECIE == "tcacao") "Theobroma cacao" else "Moniliophthora roreri"
if (ESPECIE == "tcacao") {
  f_mtc <- list.files("data/processed", pattern = "^Mtc_.*\\.gpkg$", full.names = TRUE)
  stopifnot("Falta la M de T. cacao (scripts/03b_M_tcacao.R)" = length(f_mtc) == 1)
  MS <- list(Mtc = list(poly = f_mtc, bg = sub("\\.gpkg$", ".csv", sub("/Mtc_", "/background_Mtc_", f_mtc))))
  stopifnot(file.exists(MS$Mtc$bg))
  F_PRES <- c(`5km` = "data/processed/tcacao_celda2.5m.csv")
  stopifnot("BG_SESGO no aplica a T. cacao" = !BG_SESGO)
}

sufijo <- function(part) paste0(if (ESPECIE == "tcacao") "_tcacao", "_", part, if (BG_SESGO) "_bgsesgo", if (PRUEBA) "_prueba")
bio <- rast(F_BIO)

# Funciones --------------------------------------------------------------------
auc_mw <- function(pp, pa) {   # AUC por Mann-Whitney
  n1 <- length(pp); n0 <- length(pa)
  if (n1 == 0 || n0 == 0) return(NA_real_)
  r <- rank(c(pp, pa)); (sum(r[seq_len(n1)]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

#' Registros de T. cacao limpios (descarga 0012519-261118162104854), para el background con sesgo.
#' Limpieza mínima, criterio propio: sin FOSSIL/LIVING_SPECIMEN (jardines botánicos), incertidumbre
#' <= 5 km (NA se conservan), coordenadas válidas, sin ceros, centroides, capitales ni instituciones.
cacao_limpio <- local({
  cache <- NULL
  function() {
    if (!is.null(cache)) return(cache)
    tmp <- tempfile(); unzip(F_TCACAO_ZIP, exdir = tmp)
    r <- read_tsv(list.files(tmp, full.names = TRUE)[1], col_types = cols(.default = col_character()), quote = "")
    tc <- r |>
      transmute(especie = "Theobroma cacao", lon = as.numeric(decimalLongitude), lat = as.numeric(decimalLatitude),
                basisOfRecord, incert = as.numeric(coordinateUncertaintyInMeters)) |>
      filter(!is.na(lon), !is.na(lat), !basisOfRecord %in% c("FOSSIL_SPECIMEN", "LIVING_SPECIMEN"),
             is.na(incert) | incert <= 5000) |>
      as.data.frame()
    ok <- cc_val(tc, lon = "lon", lat = "lat", value = "flagged", verbose = FALSE)
    tc <- tc[ok, ]
    ok <- cc_zero(tc, lon = "lon", lat = "lat", value = "flagged", verbose = FALSE) &
      cc_cen(tc, lon = "lon", lat = "lat", species = "especie", test = "country", buffer = 1000, value = "flagged", verbose = FALSE) &
      cc_cap(tc, lon = "lon", lat = "lat", species = "especie", buffer = 10000, value = "flagged", verbose = FALSE) &
      cc_inst(tc, lon = "lon", lat = "lat", species = "especie", buffer = 100, value = "flagged", verbose = FALSE)
    cache <<- distinct(tc[ok, ], lon, lat)
    message(sprintf("  T. cacao: %d registros en la descarga, %d coordenadas únicas tras la limpieza", nrow(r), nrow(cache)))
    cache
  }
})

#' Background ponderado por la densidad de registros de T. cacao, solo dentro de M (se guarda y reutiliza)
bg_sesgo <- function(m) {
  f <- sprintf("data/processed/background_%s_sesgo_tcacao.csv", m)
  if (file.exists(f)) return(f)
  message(sprintf("[%s] generando background con sesgo (densidad de T. cacao)...", m))
  poly  <- vect(MS[[m]]$poly)
  sigma <- SESGO_SIGMA_KM / 111.32                       # grados (aprox. en el ecuador)
  plantilla <- crop(bio[[1]], ext(poly) + 3 * sigma)     # margen: registros justo fuera de M aportan densidad
  grueso <- aggregate(plantilla, fact = SESGO_AGG, fun = "mean", na.rm = TRUE)
  tc <- cacao_limpio()
  n <- rasterize(vect(tc, geom = c("lon", "lat"), crs = "EPSG:4326"), grueso, fun = "length", background = 0)
  dens <- focal(n, w = focalMat(n, sigma, type = "Gauss"), fun = "sum", na.rm = TRUE)
  dens <- resample(dens, plantilla, method = "near")
  dens <- mask(mask(dens, plantilla), poly)
  v <- as.data.frame(dens, xy = TRUE, na.rm = TRUE); names(v)[3] <- "w"
  v <- v[v$w > 0, ]
  set.seed(2026)
  i <- sample(nrow(v), min(N_BG, nrow(v)), prob = v$w)
  xy <- v[i, c("x", "y")]
  out <- data.frame(lon = xy$x, lat = xy$y, terra::extract(bio, as.matrix(xy)))
  out <- out[complete.cases(out), ]
  write_csv(out, f)
  message(sprintf("  %d puntos de background (%d celdas de M con densidad > 0) -> %s", nrow(out), nrow(v), f))
  f
}

#' Grupos de partición (formato ENMeval: occs.grp, bg.grp)
particionar <- function(tipo, occ, bgd, poly) {
  oxy <- occ[, c("x", "y")]; bxy <- bgd[, c("x", "y")]
  if (tipo == "bloques") return(get.block(occs = oxy, bg = bxy))
  if (tipo == "checkerboard") {
    g <- get.checkerboard(occs = oxy, envs = crop(bio[[1]], poly), bg = bxy, aggregation.factor = CHECKER_AGG)
    stopifnot(length(g$occs.grp) == nrow(oxy), length(g$bg.grp) == nrow(bxy))
    return(g)
  }
  # franjas: 4 franjas de latitud con igual número de presencias (de sur a norte); el background se
  # asigna con los mismos cortes (Ramírez-Gil et al. 2021)
  lat <- sort(oxy$y); n <- length(lat)
  cortes <- vapply(1:3, function(k) { i <- round(k * n / 4); (lat[i] + lat[i + 1]) / 2 }, numeric(1))
  br <- c(-Inf, cortes, Inf)
  list(occs.grp = as.integer(cut(oxy$y, br)), bg.grp = as.integer(cut(bxy$y, br)))
}

#' Datos de calibración (presencias dentro de M + background de M) con la partición elegida
preparar <- function(m, f_pres, vars, part) {
  poly <- vect(MS[[m]]$poly)
  p <- read_csv(f_pres, show_col_types = FALSE)
  p <- p[is.related(vect(p, geom = c("lon", "lat"), crs = "EPSG:4326"), poly, "intersects"), ]
  occ <- data.frame(x = p$lon, y = p$lat, terra::extract(bio[[vars]], as.matrix(p[, c("lon", "lat")])))
  occ <- occ[complete.cases(occ), ]
  bg <- read_csv(if (BG_SESGO) bg_sesgo(m) else MS[[m]]$bg, show_col_types = FALSE)
  bgd <- data.frame(x = bg$lon, y = bg$lat, as.data.frame(bg)[, vars])
  ud <- rbind(data.frame(pr_bg = 1, occ), data.frame(pr_bg = 0, bgd))
  d <- prepare_user_data(algorithm = "maxnet", user_data = ud, pr_bg = "pr_bg", species = ESP_NOMBRE,
                         x = "x", y = "y", features = FEATURES, r_multiplier = RM,
                         min_number = length(vars),   # solo el set completo, sin subconjuntos
                         partition_method = "kfolds", n_partitions = 4)
  blk <- particionar(part, occ, bgd, poly)
  d <- replace_partition(d, new_block = blk, block_source = "ENMeval",
                         enmeval_occs = occ[, c("x", "y")], enmeval_bg = bgd[, c("x", "y")])
  if (part == "franjas") {
    # Una sola partición: calibrar en las franjas 1 y 3 y evaluar en la 2 y la 4 (transferencia
    # espacial deliberada; Ramírez-Gil et al. 2021). part_data guarda los índices de evaluación.
    te <- c(which(blk$occs.grp %in% c(2, 4)), nrow(occ) + which(blk$bg.grp %in% c(2, 4)))
    d$part_data <- list(Partition_franjas_2y4 = te)
    d$n_partitions <- 1
    d$partition_method <- "Franjas de latitud (calibración: 1 y 3; evaluación: 2 y 4)"
  }
  list(d = d, n_pres = nrow(occ), pres_bloque = as.integer(table(factor(blk$occs.grp, levels = sort(unique(blk$occs.grp))))))
}

#' Ajusta un candidato con datos de entrenamiento y predice (cloglog) en otros datos
ajustar_predecir <- function(cd, tr, g, newdata_list) {
  m <- kuenm2:::glmnet_mx(p = cd$pr_bg[tr], data = cd[tr, ], f = as.formula(g$Formulas), regmult = g$R_multiplier,
                          calculate_AIC = FALSE)
  lapply(newdata_list, function(nd) as.numeric(kuenm2:::predict.glmnet_mx(m, newdata = nd, type = "cloglog")))
}

#' AUC de calibración/evaluación, Boyce y TSS por bloque (mismo ajuste que kuenm2)
metricas_bloque <- function(i, d) {
  g <- d$formula_grid[i, ]; f <- as.formula(g$Formulas); cd <- d$calibration_data
  bg_all <- which(cd$pr_bg == 0)
  r <- lapply(seq_along(d$part_data), function(k) {
    te <- d$part_data[[k]]; tr <- setdiff(seq_len(nrow(cd)), te)
    m <- try(kuenm2:::glmnet_mx(p = cd$pr_bg[tr], data = cd[tr, ], f = f, regmult = g$R_multiplier,
                                calculate_AIC = FALSE), silent = TRUE)
    if (inherits(m, "try-error")) return(NULL)
    pr <- function(idx) as.numeric(kuenm2:::predict.glmnet_mx(m, newdata = cd[idx, ], type = "cloglog"))
    ptr <- pr(tr); pte <- pr(te); ytr <- cd$pr_bg[tr]; yte <- cd$pr_bg[te]
    thr <- quantile(ptr[ytr == 1], UMBRAL, names = FALSE)
    by <- tryCatch(ecospat::ecospat.boyce(fit = pr(bg_all), obs = pte[yte == 1], PEplot = FALSE)$cor,
                   error = function(e) NA_real_)
    c(AUC_cal = auc_mw(ptr[ytr == 1], ptr[ytr == 0]),
      AUC_eval = auc_mw(pte[yte == 1], pte[yte == 0]),
      Boyce = by,
      TSS = mean(pte[yte == 1] >= thr) + mean(pte[yte == 0] < thr) - 1)
  })
  r <- do.call(rbind, r)
  if (is.null(r)) return(c(ID = g$ID, AUC_cal = NA, AUC_eval = NA, AUC_diff = NA, Boyce = NA, TSS = NA))
  mu <- colMeans(r, na.rm = TRUE)
  c(ID = g$ID, mu["AUC_cal"], mu["AUC_eval"], AUC_diff = unname(mu["AUC_cal"] - mu["AUC_eval"]),
    mu["Boyce"], mu["TSS"])
}

#' Calibra todos los sets en una M y devuelve la tabla de candidatos con la selección
calibrar <- function(m, f_pres, sets, part) {
  res <- list(); info <- list()
  for (s in names(sets)) {
    message(sprintf("[%s | %s | %s | %s] preparando...", part, m, basename(f_pres), s))
    pd <- preparar(m, f_pres, sets[[s]], part)
    info[[s]] <- pd[c("n_pres", "pres_bloque")]
    cr <- calibration(pd$d, error_considered = ERROR, omission_rate = OMISION_MAX, proc_for_all = TRUE,
                      # la selección interna de kuenm2 (por set) no se usa: se selecciona abajo entre
                      # los 3 sets; allow_tolerance evita que kuenm2 se detenga si nadie cumple
                      allow_tolerance = TRUE, parallel = TRUE, ncores = NCORES,
                      progress_bar = FALSE, verbose = FALSE)
    sm <- cr$calibration_results$Summary
    cl <- makeCluster(NCORES)
    clusterExport(cl, c("auc_mw", "UMBRAL"))
    clusterEvalQ(cl, suppressPackageStartupMessages({ library(kuenm2); library(maxnet) }))
    ex <- parLapply(cl, seq_len(nrow(pd$d$formula_grid)), metricas_bloque, d = pd$d)
    stopCluster(cl)
    ex <- as.data.frame(do.call(rbind, ex))
    res[[s]] <- sm |> left_join(ex, by = "ID") |>
      mutate(particion = part, M = m, set = s, variables = paste(sets[[s]], collapse = ", "))
  }
  tab <- bind_rows(res) |>
    transmute(particion, M, set, variables, ID_kuenm2 = ID, Features, R_multiplier,
              n_parametros = Parameters,
              pROC_AUCratio_5 = Mean_AUC_ratio_at_5.mean, pROC_p_5 = pval_pROC_at_5.mean,
              omision_5 = Omission_rate_at_5.mean, omision_10 = Omission_rate_at_10.mean,
              AUC_cal, AUC_eval, AUC_diff, AICc, Boyce, TSS, curva_concava = Is_concave) |>
    mutate(n_presencias = vapply(set, function(s) info[[s]]$n_pres, integer(1)),
           # AICc no válido si el ajuste falló (NA) o si parámetros >= n - 1 (corrección de AICc indefinida)
           aicc_valido = !is.na(AICc) & !is.na(n_parametros) & n_parametros < n_presencias - 1,
           dAICc_todos = AICc - min(AICc, na.rm = TRUE))
  # Selección en tres pasos entre todos los candidatos de la M
  tab <- tab |> mutate(paso1_pROC = !is.na(pROC_p_5) & pROC_p_5 < P_PROC,
                       paso2_omision = paso1_pROC & omision_5 <= OMISION_MAX / 100)
  criterio <- "estricto"
  if (!any(tab$paso2_omision)) {
    # Ningún candidato con omisión <= 5 %: tolerancia de kuenm2 (mínima omisión + 0.01)
    lim <- min(tab$omision_5[tab$paso1_pROC], na.rm = TRUE) + 0.01
    tab$paso2_omision <- tab$paso1_pROC & tab$omision_5 <= lim
    criterio <- sprintf("tolerancia: omisión <= %.3f (mínima + 0.01)", lim)
  }
  aic_min <- min(tab$AICc[tab$paso2_omision], na.rm = TRUE)
  tab <- tab |> mutate(dAICc_filtrados = ifelse(paso2_omision, AICc - aic_min, NA_real_),
                       seleccionado = paso2_omision & dAICc_filtrados <= DELTA_AIC,
                       criterio_omision = criterio) |>
    arrange(desc(seleccionado), AICc)
  attr(tab, "info") <- info
  tab
}

#' Fila de la grilla de fórmulas de kuenm2 que corresponde a un candidato
fila_grilla <- function(d, fila) d$formula_grid[d$formula_grid$Features == fila$Features &
                                                  d$formula_grid$R_multiplier == fila$R_multiplier, ]

#' Matriz de confusión por bloque: entrena con k-1 bloques, umbral de 5 % de omisión de las presencias
#' de entrenamiento, evalúa en el bloque que queda fuera; suma los conteos y promedia las métricas.
#' Con datos de solo presencia, FP y especificidad se calculan sobre el background, no sobre ausencias.
matriz_confusion <- function(fila, f_pres) {
  pd <- preparar(fila$M, f_pres, SETS[[fila$set]], fila$particion)
  d <- pd$d; cd <- d$calibration_data; g <- fila_grilla(d, fila)
  r <- bind_rows(lapply(seq_along(d$part_data), function(k) {
    te <- d$part_data[[k]]; tr <- setdiff(seq_len(nrow(cd)), te)
    p <- ajustar_predecir(cd, tr, g, list(tr = cd[tr, ], te = cd[te, ]))
    thr <- quantile(p$tr[cd$pr_bg[tr] == 1], UMBRAL, names = FALSE)
    yte <- cd$pr_bg[te]; pos <- p$te >= thr
    tibble(umbral = thr, VP = sum(pos & yte == 1), FN = sum(!pos & yte == 1),
           FP = sum(pos & yte == 0), VN = sum(!pos & yte == 0))
  })) |> mutate(sens = VP / (VP + FN), esp = VN / (VN + FP), F1 = 2 * VP / (2 * VP + FP + FN))
  tibble(n_bloques_matriz = nrow(r), umbral_cloglog_medio = mean(r$umbral),
         VP = sum(r$VP), FN = sum(r$FN), FP_background = sum(r$FP), VN_background = sum(r$VN),
         sensibilidad = mean(r$sens), especificidad_background = mean(r$esp), F1 = mean(r$F1))
}

#' Evaluación independiente (Brasil) con el modelo completo (todas las presencias y el background de M),
#' umbral de 5 % de omisión de calibración. Indica si cada punto cae dentro de la M.
evaluacion_independiente <- function(fila, f_pres) {
  pd <- preparar(fila$M, f_pres, SETS[[fila$set]], fila$particion)
  cd <- pd$d$calibration_data; g <- fila_grilla(pd$d, fila)
  ev <- read_csv(F_EVAL_IND, show_col_types = FALSE)
  vals <- as.data.frame(terra::extract(bio[[SETS[[fila$set]]]], as.matrix(ev[, c("lon", "lat")])))
  p <- ajustar_predecir(cd, seq_len(nrow(cd)), g, list(cd = cd, ev = vals))
  thr <- quantile(p$cd[cd$pr_bg == 1], UMBRAL, names = FALSE)
  dentro <- is.related(vect(ev, geom = c("lon", "lat"), crs = "EPSG:4326"), vect(MS[[fila$M]]$poly), "intersects")
  tibble(particion = fila$particion, M = fila$M, set = fila$set, Features = fila$Features,
         R_multiplier = fila$R_multiplier, localidad = ev$localidad, departamento = ev$departamento,
         anio = ev$anio, dentro_de_M = dentro, idoneidad_cloglog = p$ev, umbral_cloglog = thr,
         predicho_presente = p$ev >= thr)
}

# -----------------------------------------------------------------------------
# Calibración en M1 y M2 (5 km, 3 sets, 126 candidatos por M) para cada partición
# -----------------------------------------------------------------------------
cal <- list(); sel <- list(); ev_ind <- list()
for (part in PARTICIONES) {
  cal[[part]] <- list()
  for (m in names(MS)) {
    tab <- calibrar(m, F_PRES[["5km"]], SETS, part)
    write_csv(tab, sprintf("outputs/tables/calibracion_%s%s.csv", m, sufijo(part)))
    cal[[part]][[m]] <- tab
    s <- filter(tab, seleccionado)
    for (i in seq_len(nrow(s))) {
      sel[[length(sel) + 1]] <- bind_cols(mutate(s[i, ], adelgazamiento = "5km", .before = 1),
                                          matriz_confusion(s[i, ], F_PRES[["5km"]]))
      if (ESPECIE == "mroreri") ev_ind[[length(ev_ind) + 1]] <- evaluacion_independiente(s[i, ], F_PRES[["5km"]])
    }
  }
}

# -----------------------------------------------------------------------------
# Sensibilidad al adelgazamiento (M principal y set del mejor modelo en esa M); solo con una partición
# -----------------------------------------------------------------------------
sens_tab <- NULL
if (!COMPARAR && ESPECIE == "mroreri") {
  part <- PARTICIONES
  mejor_ref <- filter(cal[[part]][[M_SENS]], seleccionado) |> slice_min(AICc, n = 1, with_ties = FALSE)
  set_sens <- mejor_ref$set
  sens <- list(`5km` = cal[[part]][[M_SENS]] |> filter(set == set_sens))
  for (k in c("10km", "20km")) {
    sens[[k]] <- calibrar(M_SENS, F_PRES[[k]], SETS[set_sens], part)
    ss <- filter(sens[[k]], seleccionado)
    for (i in seq_len(nrow(ss)))
      sel[[length(sel) + 1]] <- bind_cols(mutate(ss[i, ], adelgazamiento = k, .before = 1),
                                          matriz_confusion(ss[i, ], F_PRES[[k]]))
  }
  n_pres <- function(k) attr(if (k == "5km") cal[[part]][[M_SENS]] else sens[[k]], "info")[[set_sens]]$n_pres
  sens_tab <- bind_rows(lapply(names(sens), function(k) {
    t <- sens[[k]]
    # en 5 km se re-selecciona dentro del set de referencia para comparar con 10 y 20 km
    if (k == "5km") {
      lim <- if (any(t$paso1_pROC & t$omision_5 <= OMISION_MAX / 100)) OMISION_MAX / 100 else
        min(t$omision_5[t$paso1_pROC]) + 0.01
      ok <- t$paso1_pROC & t$omision_5 <= lim
      t <- t |> mutate(seleccionado = ok & (AICc - min(AICc[ok])) <= DELTA_AIC)
    }
    b <- filter(t, seleccionado) |> slice_min(AICc, n = 1, with_ties = FALSE)
    b |> mutate(adelgazamiento = k, n_presencias = n_pres(k),
                n_candidatos_seleccionados = sum(t$seleccionado), .before = 1)
  }))
  write_csv(sens_tab, sprintf("outputs/tables/sensibilidad_thin%s.csv", sufijo(part)))
}

suf_global <- if (COMPARAR) sufijo("comparacion") else sufijo(PARTICIONES)
sel <- bind_rows(sel); ev_ind <- bind_rows(ev_ind)
write_csv(sel, sprintf("outputs/tables/seleccionados%s.csv", suf_global))
write_csv(ev_ind, sprintf("outputs/tables/evaluacion_independiente%s.csv", suf_global))

# Tabla comparativa de particiones (modelos seleccionados de cada partición x M)
comp <- sel |> filter(adelgazamiento == "5km") |>
  rowwise() |>
  mutate(n_presencias = attr(cal[[particion]][[M]], "info")[[set]]$n_pres,
         presencias_por_bloque = paste(attr(cal[[particion]][[M]], "info")[[set]]$pres_bloque, collapse = "/"),
         criterio_omision = unique(cal[[particion]][[M]]$criterio_omision)) |>
  ungroup() |>
  select(particion, M, set, Features, R_multiplier, n_presencias, presencias_por_bloque, pROC_AUCratio_5, pROC_p_5,
         omision_5, AICc, dAICc_todos, AUC_eval, AUC_diff, Boyce, TSS, sensibilidad, especificidad_background,
         criterio_omision)
write_csv(comp, sprintf("outputs/tables/comparacion_particiones%s.csv", suf_global))

# -----------------------------------------------------------------------------
# Figura: omisión (5 %) vs AICc de los candidatos
# -----------------------------------------------------------------------------
fig <- bind_rows(lapply(cal, bind_rows)) |> mutate(Seleccionado = ifelse(seleccionado, "Seleccionado", "Candidato"))
n_cand <- length(SETS) * length(FEATURES) * length(RM)
g <- ggplot(fig, aes(omision_5, AICc)) +
  geom_vline(xintercept = OMISION_MAX / 100, linetype = "dashed", colour = "grey50") +
  geom_point(aes(colour = set, shape = Seleccionado, size = Seleccionado), alpha = 0.8) +
  scale_shape_manual(values = c(Candidato = 16, Seleccionado = 17), name = NULL) +
  scale_size_manual(values = c(Candidato = 1.6, Seleccionado = 3.2), name = NULL) +
  scale_colour_manual(values = c(set1 = "#0072b2", set2 = "#e69f00", set3 = "#009e73"), name = "Set") +
  facet_grid(particion ~ M, scales = "free_y") +
  labs(title = sprintf("Omisión vs AICc de los modelos candidatos de %s", ESP_NOMBRE),
       x = "Tasa de omisión al 5 % (datos de evaluación)", y = "AICc",
       caption = paste0(n_cand, " candidatos por M (", length(SETS), " sets x ", length(FEATURES), " clases de features x ",
                        length(RM), " multiplicadores de regularización); maxnet con kuenm2. Particiones: ",
                        paste(PARTICIONES, collapse = ", "), if (BG_SESGO) "; background con sesgo (T. cacao)" else "",
                        ".\nLínea discontinua: omisión = 5 %. Seleccionados: pROC p < 0.05, omisión <= 5 % y ΔAICc <= 2 ",
                        "(Cobos et al. 2019). El AICc no es comparable entre M (datos distintos).")) +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom")
ggsave(sprintf("outputs/figs/omision_vs_AICc%s.png", suf_global), g,
       width = 9, height = 3 + 2.5 * length(PARTICIONES), dpi = 300)

# -----------------------------------------------------------------------------
# Reporte
# -----------------------------------------------------------------------------
options(width = 250)
cols <- c("M", "set", "Features", "R_multiplier", "n_parametros", "pROC_AUCratio_5", "pROC_p_5", "omision_5", "omision_10",
          "AUC_cal", "AUC_eval", "AUC_diff", "AICc", "dAICc_filtrados", "Boyce", "TSS")
for (part in names(cal)) for (m in names(cal[[part]])) {
  t <- cal[[part]][[m]]; inf <- attr(t, "info")[[1]]
  cat(sprintf("\n===== %s | %s: %d presencias (por bloque: %s); criterio de omisión: %s =====\n",
              part, m, inf$n_pres, paste(inf$pres_bloque, collapse = "/"), unique(t$criterio_omision)))
  cat(sprintf("Paso 1 (pROC p<0.05): %d de %d | Paso 2 (omisión): %d | Paso 3 (ΔAICc<=2): %d\n",
              sum(t$paso1_pROC), nrow(t), sum(t$paso2_omision), sum(t$seleccionado)))
  print(as.data.frame(filter(t, seleccionado)[, cols]), row.names = FALSE, digits = 3)
}
cat("\n===== Comparación de particiones (seleccionados, 5 km) =====\n")
print(as.data.frame(comp), row.names = FALSE, digits = 3)
cat("\n===== Matriz de confusión por bloque de los seleccionados (umbral: 5 % de omisión de calibración) =====\n")
print(as.data.frame(sel[, c("adelgazamiento", "particion", "M", "set", "Features", "R_multiplier", "n_bloques_matriz",
                            "umbral_cloglog_medio", "VP", "FN", "FP_background", "VN_background", "sensibilidad",
                            "especificidad_background", "F1")]), row.names = FALSE, digits = 3)
cat("\n===== Evaluación independiente (Brasil), modelo completo, umbral 5 % =====\n")
print(as.data.frame(ev_ind), row.names = FALSE, digits = 3)
if (!is.null(sens_tab)) {
  cat("\n===== Sensibilidad al adelgazamiento (", M_SENS, ",", unique(sens_tab$set), ") =====\n")
  print(as.data.frame(sens_tab[, c("adelgazamiento", "n_presencias", "n_candidatos_seleccionados", cols[-(1:2)])]),
        row.names = FALSE, digits = 3)
}
cat("\nTiempo total:", format(round(difftime(Sys.time(), t_inicio, units = "mins"), 1)), "\n")
