# =============================================================================
# 05c_contribucion_bgsesgo.R — Auditoría (2026-12-07): ¿qué variable produce el aumento futuro del área
# idónea de M. roreri (M1) con los modelos seleccionados con background con sesgo?
#
# Por cada modelo seleccionado (seleccionados_franjas_bgsesgo.csv; maxnet lineal) se ajusta el modelo
# completo (sin bootstrap) y se proyecta:
#   - el presente; umbral = 5 % de omisión de las presencias de calibración (como en 05_proyecciones.R);
#   - cada escenario futuro con todas las variables futuras;
#   - cada escenario futuro cambiando SOLO una variable (las demás en el presente).
# Se reporta el cambio de área idónea (%) en cada caso y la contribución media de cada variable al
# cambio del predictor lineal (beta x cambio medio de la variable) en el área idónea del presente.
# Sin clamping (como la proyección principal).
#
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/05c_contribucion_bgsesgo.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(readr)
  library(kuenm2)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))

SETS <- list(set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
             set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
             set3 = c("bio13", "bio17", "bio6", "bio4", "bio2"))
sel <- read_csv("outputs/tables/seleccionados_franjas_bgsesgo.csv", show_col_types = FALSE) |>
  filter(adelgazamiento == "5km", M == "M1")
vars_todas <- unique(unlist(SETS[unique(sel$set)]))

pres <- read_csv("data/processed/mroreri_thin5km.csv", show_col_types = FALSE)
pres <- pres[is.related(vect(pres, geom = c("lon", "lat"), crs = "EPSG:4326"),
                        vect("data/processed/M1_grinnell.gpkg"), "intersects"), ]
bgd  <- as.data.frame(read_csv("data/processed/background_M1_sesgo_tcacao.csv", show_col_types = FALSE))[, vars_todas]
bio0 <- rast("data/env/present/wc21_2.5m_bio_neotropico.tif")[[vars_todas]]
occ  <- data.frame(terra::extract(bio0, as.matrix(pres[, c("lon", "lat")])))[, vars_todas]
occ  <- occ[complete.cases(occ), , drop = FALSE]

celdas <- which(!is.na(values(bio0[[1]], mat = FALSE)))
v0 <- as.data.frame(values(bio0, mat = TRUE)[celdas, , drop = FALSE])
fut <- sort(list.files("data/env/future", pattern = "_bio_neotropico\\.tif$", full.names = TRUE))
vf <- lapply(fut, function(f) as.data.frame(values(rast(f)[[vars_todas]], mat = TRUE)[celdas, , drop = FALSE]))
names(vf) <- sub("_bio_neotropico\\.tif$", "", basename(fut))
ok <- complete.cases(v0) & Reduce(`&`, lapply(vf, complete.cases))
v0 <- v0[ok, ]; vf <- lapply(vf, function(x) x[ok, ])
area <- values(cellSize(bio0[[1]], unit = "km"), mat = FALSE)[celdas][ok]

res <- list(); contrib <- list()
for (i in seq_len(nrow(sel))) {
  s <- sel[i, ]; vars <- SETS[[s$set]]; nombre <- sprintf("%s %s rm %s", s$set, s$Features, s$R_multiplier)
  ud <- rbind(data.frame(pr_bg = 1, x = 0, y = 0, occ[, vars]), data.frame(pr_bg = 0, x = 0, y = 0, bgd[, vars]))
  d <- prepare_user_data(algorithm = "maxnet", user_data = ud, pr_bg = "pr_bg", species = "Moniliophthora roreri",
                         x = "x", y = "y", features = s$Features, r_multiplier = s$R_multiplier,
                         min_number = length(vars), partition_method = "kfolds", n_partitions = 4)
  cd <- d$calibration_data
  m <- kuenm2:::glmnet_mx(p = cd$pr_bg, data = cd, f = as.formula(d$formula_grid$Formulas[1]),
                          regmult = s$R_multiplier, calculate_AIC = FALSE)
  pr <- function(x) as.numeric(kuenm2:::predict.glmnet_mx(m, newdata = x[, vars, drop = FALSE], type = "cloglog"))
  u <- quantile(pr(occ), 0.05, names = FALSE)
  p0 <- pr(v0) >= u; a0 <- sum(area[p0])
  b <- m$betas; vb <- intersect(names(b), vars)
  message(sprintf("%s: umbral %.3f; coeficientes %s", nombre, u,
                  paste(sprintf("%s %+.4f", vb, b[vb]), collapse = ", ")))
  for (e in names(vf)) {
    fila <- tibble(modelo = nombre, escenario = e, umbral = u,
                   cambio_todas_pct = 100 * (sum(area[pr(vf[[e]]) >= u]) / a0 - 1))
    for (v in vars) {
      x <- v0; x[[v]] <- vf[[e]][[v]]
      fila[[paste0("solo_", v, "_pct")]] <- 100 * (sum(area[pr(x) >= u]) / a0 - 1)
      if (v %in% vb) contrib[[length(contrib) + 1]] <- tibble(
        modelo = nombre, escenario = e, variable = v, coeficiente = b[[v]],
        cambio_medio_variable = weighted.mean(vf[[e]][[v]][p0] - v0[[v]][p0], area[p0]),
        contribucion_link = b[[v]] * cambio_medio_variable)
    }
    res[[length(res) + 1]] <- fila
  }
}
tab <- bind_rows(res); con <- bind_rows(contrib)
write_csv(tab, "outputs/tables/contribucion_variables_bgsesgo_area.csv")
write_csv(con, "outputs/tables/contribucion_variables_bgsesgo_link.csv")
options(width = 250)
print(as.data.frame(tab |> mutate(across(where(is.numeric), ~ round(.x, 1)))), row.names = FALSE)
print(as.data.frame(con |> group_by(modelo, variable) |>
  summarise(coef = first(coeficiente), dvar_min = min(cambio_medio_variable), dvar_max = max(cambio_medio_variable),
            contrib_min = min(contribucion_link), contrib_max = max(contribucion_link), .groups = "drop") |>
  mutate(across(where(is.numeric), ~ round(.x, 3)))), row.names = FALSE)
