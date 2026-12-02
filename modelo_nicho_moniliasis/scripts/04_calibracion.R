# =============================================================================
# 04_calibracion.R — Fase 4: calibración de Maxent (maxnet) con kuenm2
#
# - kuenm2 (prepare_user_data + calibration) con particiones de bloques espaciales de
#   ENMeval::get.block, incorporadas con kuenm2::replace_partition.
# - Selección en tres pasos (Cobos et al. 2019): pROC p < 0.05 -> omisión (5 %) <= 5 % ->
#   ΔAICc <= 2, aplicada entre todos los candidatos (3 sets) de cada M.
# - Métricas adicionales por bloque con el mismo ajuste de kuenm2 (glmnet_mx): AUC de
#   calibración y evaluación, AUCdiff, Boyce continuo y TSS.
#
# Uso: Rscript scripts/04_calibracion.R   (desde la raíz de proyecto_moniliasis/)
# =============================================================================

suppressPackageStartupMessages({
  library(kuenm2)
  library(ENMeval)
  library(terra)
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(parallel)
})

stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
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
if (Sys.getenv("PRUEBA") == "1") { FEATURES <- c("l", "lq"); RM <- c(1, 2) }   # prueba rápida del flujo
ERROR    <- c(5, 10)    # % de error para omisión y pROC
OMISION_MAX <- 5        # % (paso 2)
P_PROC   <- 0.05        # paso 1
DELTA_AIC <- 2          # paso 3
UMBRAL_MATRIZ <- 0.10   # omisión de entrenamiento para binarizar (matriz de confusión)
NCORES   <- max(1, detectCores() - 2)

F_BIO <- "data/env/present/wc21_2.5m_bio_neotropico.tif"
MS <- list(
  M1 = list(poly = "data/processed/M1_grinnell.gpkg",            bg = "data/processed/background_M1_grinnell.csv"),
  M2 = list(poly = "data/processed/M2_ecorregiones_buffer.gpkg", bg = "data/processed/background_M2_ecorregiones_buffer.csv")
)
F_PRES <- c(`5km` = "data/processed/mroreri_thin5km.csv",
            `10km` = "data/processed/mroreri_thin10km.csv",
            `20km` = "data/processed/mroreri_thin20km.csv")
M_SENS <- "M1"   # M principal (fase 3) para el análisis de sensibilidad al adelgazamiento

bio <- rast(F_BIO)

# Funciones --------------------------------------------------------------------
auc_mw <- function(pp, pa) {   # AUC por Mann-Whitney
  n1 <- length(pp); n0 <- length(pa)
  if (n1 == 0 || n0 == 0) return(NA_real_)
  r <- rank(c(pp, pa)); (sum(r[seq_len(n1)]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

#' Datos de calibración (presencias dentro de M + background de M) con bloques espaciales
preparar <- function(m, f_pres, vars) {
  poly <- vect(MS[[m]]$poly)
  p <- read_csv(f_pres, show_col_types = FALSE)
  p <- p[is.related(vect(p, geom = c("lon", "lat"), crs = "EPSG:4326"), poly, "intersects"), ]
  occ <- data.frame(x = p$lon, y = p$lat, terra::extract(bio[[vars]], as.matrix(p[, c("lon", "lat")])))
  occ <- occ[complete.cases(occ), ]
  bg <- read_csv(MS[[m]]$bg, show_col_types = FALSE)
  bgd <- data.frame(x = bg$lon, y = bg$lat, as.data.frame(bg)[, vars])
  ud <- rbind(data.frame(pr_bg = 1, occ), data.frame(pr_bg = 0, bgd))
  d <- prepare_user_data(algorithm = "maxnet", user_data = ud, pr_bg = "pr_bg", species = "Moniliophthora roreri",
                         x = "x", y = "y", features = FEATURES, r_multiplier = RM,
                         min_number = length(vars),   # solo el set completo, sin subconjuntos
                         partition_method = "kfolds", n_partitions = 4)
  blk <- get.block(occs = occ[, c("x", "y")], bg = bgd[, c("x", "y")])
  d <- replace_partition(d, new_block = blk, block_source = "ENMeval",
                         enmeval_occs = occ[, c("x", "y")], enmeval_bg = bgd[, c("x", "y")])
  list(d = d, n_pres = nrow(occ), pres_bloque = as.integer(table(blk$occs.grp)))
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
    thr <- quantile(ptr[ytr == 1], UMBRAL_MATRIZ, names = FALSE)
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
calibrar <- function(m, f_pres, sets) {
  res <- list(); info <- list()
  for (s in names(sets)) {
    message(sprintf("[%s | %s | %s] preparando...", m, basename(f_pres), s))
    pd <- preparar(m, f_pres, sets[[s]])
    info[[s]] <- pd[c("n_pres", "pres_bloque")]
    cr <- calibration(pd$d, error_considered = ERROR, omission_rate = OMISION_MAX, proc_for_all = TRUE,
                      # la selección interna de kuenm2 (por set) no se usa: se selecciona abajo entre
                      # los 3 sets; allow_tolerance evita que kuenm2 se detenga si nadie cumple
                      allow_tolerance = TRUE, parallel = TRUE, ncores = NCORES,
                      progress_bar = FALSE, verbose = FALSE)
    sm <- cr$calibration_results$Summary
    cl <- makeCluster(NCORES)
    clusterExport(cl, c("auc_mw", "UMBRAL_MATRIZ"))
    clusterEvalQ(cl, suppressPackageStartupMessages(library(kuenm2)))
    ex <- parLapply(cl, seq_len(nrow(pd$d$formula_grid)), metricas_bloque, d = pd$d)
    stopCluster(cl)
    ex <- as.data.frame(do.call(rbind, ex))
    res[[s]] <- sm |> left_join(ex, by = "ID") |> mutate(M = m, set = s, variables = paste(sets[[s]], collapse = ", "))
  }
  tab <- bind_rows(res) |>
    transmute(M, set, variables, ID_kuenm2 = ID, Features, R_multiplier,
              n_parametros = Parameters,
              pROC_AUCratio_5 = Mean_AUC_ratio_at_5.mean, pROC_p_5 = pval_pROC_at_5.mean,
              omision_5 = Omission_rate_at_5.mean, omision_10 = Omission_rate_at_10.mean,
              AUC_cal, AUC_eval, AUC_diff, AICc, Boyce, TSS, curva_concava = Is_concave) |>
    mutate(dAICc_todos = AICc - min(AICc, na.rm = TRUE))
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

#' Matriz de confusión del modelo completo al umbral de 10 % de omisión de entrenamiento
matriz_confusion <- function(fila, f_pres) {
  pd <- preparar(fila$M, f_pres, SETS[[fila$set]])
  cd <- pd$d$calibration_data
  g <- pd$d$formula_grid[pd$d$formula_grid$Features == fila$Features &
                           pd$d$formula_grid$R_multiplier == fila$R_multiplier, ]
  mod <- kuenm2:::glmnet_mx(p = cd$pr_bg, data = cd, f = as.formula(g$Formulas), regmult = g$R_multiplier,
                            calculate_AIC = FALSE)
  pr <- as.numeric(kuenm2:::predict.glmnet_mx(mod, newdata = cd, type = "cloglog"))
  thr <- quantile(pr[cd$pr_bg == 1], UMBRAL_MATRIZ, names = FALSE)
  pos <- pr >= thr
  TP <- sum(pos & cd$pr_bg == 1); FN <- sum(!pos & cd$pr_bg == 1)
  FP <- sum(pos & cd$pr_bg == 0); TN <- sum(!pos & cd$pr_bg == 0)
  tibble(umbral_cloglog = thr, VP = TP, FN = FN, FP_background = FP, VN_background = TN,
         sensibilidad = TP / (TP + FN), especificidad_background = TN / (TN + FP),
         F1 = 2 * TP / (2 * TP + FP + FN))
}

# -----------------------------------------------------------------------------
# Calibración en M1 y M2 (5 km, 3 sets, 126 candidatos por M)
# -----------------------------------------------------------------------------
cal <- list()
for (m in names(MS)) {
  cal[[m]] <- calibrar(m, F_PRES[["5km"]], SETS)
  write_csv(cal[[m]], sprintf("outputs/tables/calibracion_%s.csv", m))
}

sel <- bind_rows(lapply(names(cal), function(m) {
  s <- filter(cal[[m]], seleccionado)
  bind_cols(s, bind_rows(lapply(seq_len(nrow(s)), function(i) matriz_confusion(s[i, ], F_PRES[["5km"]]))))
})) |> mutate(adelgazamiento = "5km", .before = 1)

# -----------------------------------------------------------------------------
# Sensibilidad al adelgazamiento (M principal y set del mejor modelo en esa M)
# -----------------------------------------------------------------------------
mejor_ref <- filter(cal[[M_SENS]], seleccionado) |> slice_min(AICc, n = 1, with_ties = FALSE)
set_sens <- mejor_ref$set
sens <- list(`5km` = cal[[M_SENS]] |> filter(set == set_sens))
for (k in c("10km", "20km")) {
  sens[[k]] <- calibrar(M_SENS, F_PRES[[k]], SETS[set_sens])
  ss <- filter(sens[[k]], seleccionado)
  sel <- bind_rows(sel, bind_cols(ss, bind_rows(lapply(seq_len(nrow(ss)), function(i) matriz_confusion(ss[i, ], F_PRES[[k]])))) |>
                     mutate(adelgazamiento = k, .before = 1))
}
write_csv(sel, "outputs/tables/seleccionados.csv")

n_pres <- function(m, k, s) attr(if (k == "5km") cal[[m]] else sens[[k]], "info")[[s]]$n_pres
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
  b |> mutate(adelgazamiento = k, n_presencias = n_pres(M_SENS, k, set_sens),
              n_candidatos_seleccionados = sum(t$seleccionado), .before = 1)
}))
write_csv(sens_tab, "outputs/tables/sensibilidad_thin.csv")

# -----------------------------------------------------------------------------
# Figura: omisión (5 %) vs AICc de los candidatos
# -----------------------------------------------------------------------------
fig <- bind_rows(cal) |> mutate(Seleccionado = ifelse(seleccionado, "Seleccionado", "Candidato"))
g <- ggplot(fig, aes(omision_5, AICc)) +
  geom_vline(xintercept = OMISION_MAX / 100, linetype = "dashed", colour = "grey50") +
  geom_point(aes(colour = set, shape = Seleccionado, size = Seleccionado), alpha = 0.8) +
  scale_shape_manual(values = c(Candidato = 16, Seleccionado = 17), name = NULL) +
  scale_size_manual(values = c(Candidato = 1.6, Seleccionado = 3.2), name = NULL) +
  scale_colour_manual(values = c(set1 = "#0072b2", set2 = "#e69f00", set3 = "#009e73"), name = "Set") +
  facet_wrap(~ M, scales = "free_y") +
  labs(title = "Omisión vs AICc de los modelos candidatos de M. roreri",
       x = "Tasa de omisión al 5 % (bloques espaciales)", y = "AICc",
       caption = paste0("126 candidatos por M (3 sets x 6 clases de features x 7 multiplicadores de regularización); maxnet con kuenm2, ",
                        "4 bloques espaciales (ENMeval::get.block).\nLínea discontinua: omisión = 5 %. Seleccionados: pROC p < 0.05, ",
                        "omisión <= 5 % y ΔAICc <= 2 (Cobos et al. 2019). El AICc no es comparable entre M (datos distintos).")) +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom")
ggsave("outputs/figs/omision_vs_AICc.png", g, width = 9, height = 5.5, dpi = 300)

# -----------------------------------------------------------------------------
# Reporte
# -----------------------------------------------------------------------------
options(width = 250)
cols <- c("M", "set", "Features", "R_multiplier", "n_parametros", "pROC_AUCratio_5", "pROC_p_5", "omision_5", "omision_10",
          "AUC_cal", "AUC_eval", "AUC_diff", "AICc", "dAICc_filtrados", "Boyce", "TSS")
for (m in names(cal)) {
  t <- cal[[m]]; inf <- attr(t, "info")[[1]]
  cat(sprintf("\n===== %s: %d presencias (por bloque: %s); criterio de omisión: %s =====\n",
              m, inf$n_pres, paste(inf$pres_bloque, collapse = "/"), unique(t$criterio_omision)))
  cat(sprintf("Paso 1 (pROC p<0.05): %d de %d | Paso 2 (omisión): %d | Paso 3 (ΔAICc<=2): %d\n",
              sum(t$paso1_pROC), nrow(t), sum(t$paso2_omision), sum(t$seleccionado)))
  print(as.data.frame(filter(t, seleccionado)[, cols]), row.names = FALSE, digits = 3)
}
cat("\n===== Matriz de confusión de los seleccionados (umbral: 10 % de omisión de entrenamiento) =====\n")
print(as.data.frame(sel[, c("adelgazamiento", "M", "set", "Features", "R_multiplier", "umbral_cloglog", "VP", "FN",
                            "FP_background", "VN_background", "sensibilidad", "especificidad_background", "F1")]),
      row.names = FALSE, digits = 3)
cat("\n===== Sensibilidad al adelgazamiento (", M_SENS, ",", set_sens, ") =====\n")
print(as.data.frame(sens_tab[, c("adelgazamiento", "n_presencias", "n_candidatos_seleccionados", cols[-(1:2)])]),
      row.names = FALSE, digits = 3)
cat("\nTiempo total:", format(round(difftime(Sys.time(), t_inicio, units = "mins"), 1)), "\n")
