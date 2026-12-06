# =============================================================================
# 04b_respuesta_M1.R — Coeficientes y curvas de respuesta de los modelos seleccionados en M1
# (partición franjas, background uniforme, 5 km; outputs/tables/seleccionados_franjas.csv)
#
# Cada modelo se ajusta con todas las presencias de M1 y el background uniforme de M1, con la misma
# fórmula y función de ajuste de kuenm2 (glmnet_mx). Curvas de respuesta marginales: la variable
# recorre su rango en los datos de calibración y las demás quedan en su mediana (criterio propio).
#
# Uso (desde la raíz de modelo_nicho_moniliasis/): Rscript scripts/04b_respuesta_M1.R
# =============================================================================

suppressPackageStartupMessages({
  library(kuenm2)
  library(maxnet)   # hinge() y thresholds() para fórmulas con features h/t
  library(terra)
  library(dplyr)
  library(readr)
  library(ggplot2)
})
stopifnot("Se requiere kuenm2 0.1.4 (el script usa funciones internas)" = packageVersion("kuenm2") == "0.1.4")
stopifnot("Ejecuta desde la raíz del proyecto (modelo_nicho_moniliasis/)" = dir.exists("scripts"))

SETS <- list(
  set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
  set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
  set3 = c("bio13", "bio17", "bio6", "bio4", "bio2")
)
DESC <- c(bio1 = "Temperatura media anual (°C)", bio2 = "Rango diurno medio (°C)", bio3 = "Isotermalidad (%)",
          bio4 = "Estacionalidad de la temperatura (DE x 100)", bio6 = "Temperatura mínima del mes más frío (°C)",
          bio12 = "Precipitación anual (mm)", bio13 = "Precipitación del mes más húmedo (mm)",
          bio14 = "Precipitación del mes más seco (mm)", bio17 = "Precipitación del trimestre más seco (mm)")

# BG_SESGO=1: modelos seleccionados con el background ponderado por la densidad de T. cacao (tarea d)
BG_SESGO <- Sys.getenv("BG_SESGO") == "1"
SUF      <- if (BG_SESGO) "_franjas_bgsesgo" else "_franjas"
F_BG     <- if (BG_SESGO) "data/processed/background_M1_sesgo_tcacao.csv" else "data/processed/background_M1_grinnell.csv"
TXT_BG   <- if (BG_SESGO) "de background ponderado por la densidad de T. cacao" else "de background uniforme"

bio  <- rast("data/env/present/wc21_2.5m_bio_neotropico.tif")
poly <- vect("data/processed/M1_grinnell.gpkg")
sel  <- read_csv(sprintf("outputs/tables/seleccionados%s.csv", SUF), show_col_types = FALSE) |>
  filter(adelgazamiento == "5km", M == "M1")
stopifnot(nrow(sel) > 0)

p <- read_csv("data/processed/mroreri_thin5km.csv", show_col_types = FALSE)
p <- p[is.related(vect(p, geom = c("lon", "lat"), crs = "EPSG:4326"), poly, "intersects"), ]
bg <- read_csv(F_BG, show_col_types = FALSE)

coefs <- list(); curvas <- list(); rangos <- list()
for (i in seq_len(nrow(sel))) {
  s <- sel[i, ]; vars <- SETS[[s$set]]
  occ <- data.frame(x = p$lon, y = p$lat, terra::extract(bio[[vars]], as.matrix(p[, c("lon", "lat")])))
  occ <- occ[complete.cases(occ), ]
  bgd <- data.frame(x = bg$lon, y = bg$lat, as.data.frame(bg)[, vars])
  ud <- rbind(data.frame(pr_bg = 1, occ), data.frame(pr_bg = 0, bgd))
  d <- prepare_user_data(algorithm = "maxnet", user_data = ud, pr_bg = "pr_bg", species = "Moniliophthora roreri",
                         x = "x", y = "y", features = s$Features, r_multiplier = s$R_multiplier,
                         min_number = length(vars), partition_method = "kfolds", n_partitions = 4)
  g <- d$formula_grid[1, ]; cd <- d$calibration_data
  m <- kuenm2:::glmnet_mx(p = cd$pr_bg, data = cd, f = as.formula(g$Formulas), regmult = g$R_multiplier,
                          calculate_AIC = FALSE)
  etiqueta <- sprintf("%s %s rm %s", s$set, s$Features, s$R_multiplier)
  b <- m$betas
  coefs[[i]] <- tibble(modelo = etiqueta, termino = names(b), coeficiente = unname(b)) |> filter(coeficiente != 0)
  # Variables con algún término distinto de cero
  activas <- vars[vapply(vars, function(v) any(grepl(paste0("\\b", v, "\\b"), coefs[[i]]$termino)), logical(1))]
  med <- as.data.frame(lapply(cd[, vars, drop = FALSE], median))
  for (v in activas) {
    xs <- seq(min(cd[[v]]), max(cd[[v]]), length.out = 200)
    nd <- med[rep(1, length(xs)), , drop = FALSE]; nd[[v]] <- xs
    curvas[[length(curvas) + 1]] <- tibble(modelo = etiqueta, variable = v, valor = xs,
      idoneidad = as.numeric(kuenm2:::predict.glmnet_mx(m, newdata = nd, type = "cloglog")))
    rangos[[length(rangos) + 1]] <- tibble(variable = v, valor = occ[[v]])
  }
}
coefs <- bind_rows(coefs); curvas <- bind_rows(curvas); rangos <- distinct(bind_rows(rangos))
write_csv(coefs, sprintf("outputs/tables/coeficientes_seleccionados_M1%s.csv", SUF))

curvas$variable <- factor(curvas$variable, levels = unique(curvas$variable), labels = DESC[unique(curvas$variable)])
rangos$variable <- factor(rangos$variable, levels = names(DESC)[names(DESC) %in% unique(rangos$variable)],
                          labels = DESC[names(DESC)[names(DESC) %in% unique(rangos$variable)]])
g <- ggplot(curvas, aes(valor, idoneidad, colour = modelo)) +
  geom_rug(data = rangos, aes(x = valor), inherit.aes = FALSE, sides = "b", colour = "grey40", alpha = 0.7) +
  geom_line(linewidth = 0.9) +
  facet_wrap(~ variable, scales = "free_x") +
  scale_colour_manual(values = c("#0072b2", "#e69f00", "#009e73", "#cc79a7")[seq_along(unique(curvas$modelo))],
                      name = "Modelo") +
  labs(title = "Curvas de respuesta de los modelos seleccionados de M. roreri (M1)",
       x = NULL, y = "Idoneidad (cloglog)",
       caption = paste0("Maxent (maxnet con kuenm2) ajustado con las ", nrow(occ), " presencias de M1 (adelgazadas a 5 km) y ",
                        nrow(bgd), " puntos ", TXT_BG, " en M1; partición franjas.\n",
                        "Solo variables con coeficientes distintos de cero. Curvas marginales: las demás variables en su ",
                        "mediana en los datos de calibración. Marcas inferiores: valores en las presencias.")) +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom", panel.spacing.x = unit(1.2, "lines"))
ggsave(sprintf("outputs/figs/curvas_respuesta_M1%s.png", SUF), g, width = 9, height = 4.5, dpi = 300)

options(width = 200)
cat("\n===== Coeficientes distintos de cero =====\n"); print(as.data.frame(coefs), row.names = FALSE, digits = 4)
