# =============================================================================
# 02_variables.R — Fase 2: variables ambientales y reducción de colinealidad
#
# Uso (desde la raíz de modelo_nicho_moniliasis/):
#   Rscript scripts/02_variables.R presente   # clima actual + colinealidad + sets
#   Rscript scripts/02_variables.R futuro     # CMIP6 (pesado: 12 archivos globales)
#   Rscript scripts/02_variables.R            # ambos
# Los archivos ya descargados/recortados no se vuelven a procesar.
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(geodata)
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(usdm)
})

stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
MODO <- { a <- commandArgs(trailingOnly = TRUE); if (length(a)) a[1] else "todo" }
stopifnot(MODO %in% c("presente", "futuro", "todo"))
options(timeout = 7200)

DIR_RAW <- "data/env/raw"          # descargas globales de geodata
DIR_PRE <- "data/env/present"
DIR_FUT <- "data/env/future"
for (d in c(DIR_RAW, DIR_PRE, DIR_FUT, "outputs/figs", "outputs/tables")) dir.create(d, recursive = TRUE, showWarnings = FALSE)

CAJA   <- ext(-120, -30, -25, 25)
RES    <- 2.5
BIO    <- paste0("bio", 1:19)
GCMS   <- c("MPI-ESM1-2-HR", "IPSL-CM6A-LR", "MIROC6")
SSPS   <- c("245", "585")
PERIOS <- c("2041-2060", "2061-2080")

THIN_KM    <- 5   # conjunto principal de presencias (fase 1)
F_PRES     <- sprintf("data/processed/mroreri_thin%dkm.csv", THIN_KM)
R_UMBRAL   <- 0.8
VIF_UMBRAL <- 10
# Combinan temperatura y precipitación (trimestre más cálido/frío/húmedo/seco):
# discontinuidades artificiales (Booth 2022, Austral Ecology)
BIO_MIXTAS <- c("bio8", "bio9", "bio18", "bio19")

# Sets candidatos para kuenm2 (definidos tras revisar la matriz de correlación y los VIF;
# justificación por variable en outputs/tables/sets_variables.csv y en CLAUDE.md)
# Ajustados en la fase 3 (2026-11-27): sin bio15, que superaba |r| = 0.8 con bio14/bio17 en el
# background de M1. Sets originales: set1 = bio13, bio14, bio15, bio1, bio2;
# set2 = bio12, bio14, bio15, bio6, bio2, bio3; set3 = bio13, bio17, bio15, bio6, bio4.
SETS <- list(
  set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),   # extremos mensuales de precipitación + T media
  set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),   # precipitación anual + límite térmico inferior
  set3 = c("bio13", "bio17", "bio6", "bio4", "bio2")    # precipitación trimestral + estacionalidad térmica
)

JUSTIF <- tibble::tribble(
  ~variable, ~descripcion, ~respaldo, ~justificacion,
  "bio13", "Precipitación del mes más húmedo", "literatura",
    "Variable más influyente en el ENM de M. roreri (Ortega-Andrade et al. 2017).",
  "bio12", "Precipitación anual", "criterio propio",
    "Disponibilidad hídrica total como proxy de humedad; alternativa a bio13 (r = 0.86, no pueden ir juntas).",
  "bio14", "Precipitación del mes más seco", "criterio propio (apoyo indirecto: Jiménez et al. 2022)",
    "La época seca limitaría la esporulación e infección; proxy de humedad mínima. Jiménez et al. 2022 respaldan el papel de la humedad, no esta variable en particular.",
  "bio17", "Precipitación del trimestre más seco", "criterio propio (apoyo indirecto: Jiménez et al. 2022)",
    "Versión trimestral de bio14 (r = 0.99, no pueden ir juntas); duración de la época seca.",
  "bio15", "Estacionalidad de la precipitación (CV)", "criterio propio",
    "Distingue regímenes con y sin época seca marcada; baja correlación con las demás (|r| <= 0.75).",
  "bio1", "Temperatura media anual", "criterio propio (apoyo general: Jiménez et al. 2022)",
    "Representante del bloque térmico (bio1 con bio5, bio6, bio10, bio11 y elev: |r| de 0.81 a 0.96).",
  "bio6", "Temperatura mínima del mes más frío", "criterio propio (apoyo general: Jiménez et al. 2022)",
    "Límite térmico inferior (altitud) para el patógeno y el hospedero; alternativa a bio1 (r = 0.87).",
  "bio2", "Rango diurno medio de temperatura", "criterio propio",
    "Variabilidad térmica diaria; poco correlacionada con el resto (|r| <= 0.51 salvo bio7).",
  "bio3", "Isotermalidad", "criterio propio",
    "Relación entre variabilidad diaria y anual; no puede ir con bio4 (r = -0.94).",
  "bio4", "Estacionalidad de la temperatura (DE)", "criterio propio",
    "Estacionalidad térmica; separa sitios ecuatoriales de los de mayor latitud (México, Bolivia)."
)

# -----------------------------------------------------------------------------
# Clima actual
# -----------------------------------------------------------------------------
if (MODO %in% c("presente", "todo")) {

  f_bio  <- file.path(DIR_PRE, "wc21_2.5m_bio_neotropico.tif")
  f_elev <- file.path(DIR_PRE, "wc21_2.5m_elev_neotropico.tif")

  if (!file.exists(f_bio)) {
    message("Descargando WorldClim 2.1 bio (2.5 arc-min)...")
    bio <- worldclim_global(var = "bio", res = RES, path = DIR_RAW)
    bio <- crop(bio, CAJA)
    names(bio) <- BIO
    writeRaster(bio, f_bio, overwrite = TRUE, gdal = "COMPRESS=DEFLATE")
  }
  if (!file.exists(f_elev)) {
    message("Descargando elevación WorldClim 2.1 (2.5 arc-min)...")
    elev <- elevation_global(res = RES, path = DIR_RAW)
    elev <- crop(elev, CAJA)
    names(elev) <- "elev"
    writeRaster(elev, f_elev, overwrite = TRUE, gdal = "COMPRESS=DEFLATE")
  }
  env <- c(rast(f_bio), rast(f_elev))

  # Valores en presencias adelgazadas ------------------------------------------
  pres <- read_csv(F_PRES, show_col_types = FALSE)
  vals <- terra::extract(env, as.matrix(pres[, c("lon", "lat")]))
  vals <- bind_cols(pres, as_tibble(vals))
  sin_dato <- vals |> filter(if_any(all_of(c(BIO, "elev")), is.na))
  if (nrow(sin_dato)) {
    message("  ", nrow(sin_dato), " presencias sin valor ambiental (se excluyen del análisis de colinealidad):")
    print(as.data.frame(sin_dato[, c("lon", "lat")]))
  }
  write_csv(vals, "outputs/tables/valores_presencias.csv")
  X <- vals |> filter(if_all(all_of(c(BIO, "elev")), ~ !is.na(.x))) |> select(all_of(c(BIO, "elev"))) |> as.data.frame()

  # Correlación de Pearson ------------------------------------------------------
  orden <- c("bio1", "bio2", "bio3", "bio4", "bio5", "bio6", "bio7", "bio8", "bio9", "bio10", "bio11",
             "bio12", "bio13", "bio14", "bio15", "bio16", "bio17", "bio18", "bio19", "elev")
  r <- cor(X[, orden], method = "pearson")
  write_csv(as_tibble(round(r, 3), rownames = "variable"), "outputs/tables/correlacion_pearson.csv")

  pares <- as.data.frame(as.table(r)) |>
    rename(v1 = Var1, v2 = Var2, r = Freq) |>
    filter(as.integer(v1) < as.integer(v2), abs(r) > R_UMBRAL) |>
    arrange(desc(abs(r)))
  write_csv(pares, "outputs/tables/pares_correlacionados.csv")

  df_r <- as.data.frame(as.table(r)) |> rename(v1 = Var1, v2 = Var2, r = Freq) |>
    mutate(v1 = factor(v1, levels = orden), v2 = factor(v2, levels = rev(orden)))
  g <- ggplot(df_r, aes(v1, v2, fill = r)) +
    geom_tile(colour = "white", linewidth = 0.3) +
    geom_tile(data = filter(df_r, abs(r) > R_UMBRAL, v1 != v2), colour = "black",
              fill = NA, linewidth = 0.5) +
    scale_fill_gradient2(low = "#b2182b", mid = "white", high = "#2166ac", midpoint = 0,
                         limits = c(-1, 1), name = "r de Pearson") +
    coord_equal() +
    labs(title = "Correlación entre variables bioclimáticas en las presencias de M. roreri",
         x = NULL, y = NULL,
         caption = paste0("Pearson con n = ", nrow(X), " presencias adelgazadas a ", THIN_KM, " km. ",
                          "Borde negro: |r| > ", R_UMBRAL, ". WorldClim 2.1, 2.5 arc-min.\n",
                          "bio1-bio11: temperatura; bio12-bio19: precipitación; elev: elevación. ",
                          "bio8, bio9, bio18 y bio19 combinan temperatura y precipitación.")) +
    theme_minimal(base_size = 10) +
    theme(plot.title = element_text(face = "bold"),
          plot.caption = element_text(hjust = 0, size = 7),
          axis.text.x = element_text(angle = 45, hjust = 1),
          panel.grid = element_blank())
  ggsave("outputs/figs/correlacion_variables.png", g, width = 8, height = 7.5, dpi = 300)

  # VIF -------------------------------------------------------------------------
  vif_todas <- usdm::vif(X[, BIO])
  sin_mixtas <- setdiff(BIO, BIO_MIXTAS)
  vc <- usdm::vifcor(X[, sin_mixtas], th = R_UMBRAL)
  vs <- usdm::vifstep(X[, sin_mixtas], th = VIF_UMBRAL)

  vif_sets <- lapply(names(SETS), function(s) {
    v <- usdm::vif(X[, SETS[[s]]])
    tibble(Variables = v$Variables, !!paste0("VIF_", s) := v$VIF)
  })
  tab_vif <- tibble(Variables = BIO) |>
    left_join(rename(as_tibble(vif_todas), VIF_19_variables = VIF), by = "Variables") |>
    mutate(mixta_temp_precip = Variables %in% BIO_MIXTAS,
           retenida_vifcor_r0.8 = Variables %in% vc@results$Variables,
           retenida_vifstep_vif10 = Variables %in% vs@results$Variables)
  for (t in vif_sets) tab_vif <- left_join(tab_vif, t, by = "Variables")
  write_csv(tab_vif, "outputs/tables/vif.csv")

  # Sets: verificación de criterios ---------------------------------------------
  resumen_sets <- bind_rows(lapply(names(SETS), function(s) {
    v <- SETS[[s]]
    rr <- r[v, v]; diag(rr) <- NA
    tibble(set = s, n_variables = length(v), variables = paste(v, collapse = ", "),
           max_abs_r = round(max(abs(rr), na.rm = TRUE), 3),
           max_VIF = round(max(usdm::vif(X[, v])$VIF), 2))
  })) |>
    mutate(cumple = n_variables >= 4 & n_variables <= 7 & max_abs_r <= R_UMBRAL & max_VIF <= VIF_UMBRAL)

  justif <- if (exists("JUSTIF")) JUSTIF else tibble(variable = character())
  sets_long <- bind_rows(lapply(names(SETS), function(s) tibble(set = s, variable = SETS[[s]]))) |>
    left_join(justif, by = "variable") |>
    left_join(select(resumen_sets, set, max_abs_r, max_VIF, cumple), by = "set")
  write_csv(sets_long, "outputs/tables/sets_variables.csv")

  # Reporte en consola ------------------------------------------------------------
  options(width = 200)
  cat("\n===== Pares con |r| >", R_UMBRAL, "=====\n"); print(as.data.frame(pares), row.names = FALSE)
  cat("\n===== vifcor (r <", R_UMBRAL, ", sin bio8/9/18/19) retiene =====\n"); print(vc@results)
  cat("\n===== vifstep (VIF <", VIF_UMBRAL, ", sin bio8/9/18/19) retiene =====\n"); print(vs@results)
  cat("\n===== VIF =====\n"); print(as.data.frame(tab_vif), row.names = FALSE)
  cat("\n===== Sets candidatos =====\n"); print(as.data.frame(resumen_sets), row.names = FALSE)
  if (!all(resumen_sets$cumple)) warning("Algún set no cumple 4-7 variables, |r| <= 0.8 y VIF <= 10")
}

# -----------------------------------------------------------------------------
# Clima futuro (CMIP6): 3 GCM x 2 SSP x 2 periodos
# -----------------------------------------------------------------------------
if (MODO %in% c("futuro", "todo")) {
  combos <- expand.grid(gcm = GCMS, ssp = SSPS, periodo = PERIOS, stringsAsFactors = FALSE)
  for (i in seq_len(nrow(combos))) {
    cb <- combos[i, ]
    f_out <- file.path(DIR_FUT, sprintf("%s_ssp%s_%s_bio_neotropico.tif", cb$gcm, cb$ssp, cb$periodo))
    if (file.exists(f_out)) next
    message(sprintf("[%d/%d] %s SSP%s %s", i, nrow(combos), cb$gcm, cb$ssp, cb$periodo))
    fut <- tryCatch(
      cmip6_world(model = cb$gcm, ssp = cb$ssp, time = cb$periodo, var = "bioc", res = RES, path = DIR_RAW),
      error = function(e) { message("  ERROR: ", conditionMessage(e)); NULL })
    if (is.null(fut)) next
    fut <- crop(fut, CAJA)
    names(fut) <- BIO
    writeRaster(fut, f_out, overwrite = TRUE, gdal = "COMPRESS=DEFLATE")
  }
  hechos <- list.files(DIR_FUT, pattern = "\\.tif$")
  cat("\nEscenarios futuros listos:", length(hechos), "de", nrow(combos), "\n"); print(hechos)
}
