# =============================================================================
# 06b_modelo_nulo_1000.R — Auditoría (2026-12-06): modelo nulo de la Fase 6 con 1000 réplicas
#
# Igual que la sección 3 de 06_espacio_ambiental.R (mismas variables y presencias), pero con 1000 muestras
# al azar de presencias de T. cacao y p bilateral = min(1, 2 (k + 1) / (n + 1)), donde k es el número de
# réplicas nulas al menos tan extremas como el valor observado, en el lado más extremo (pedido del autor).
# Con n = 1000, el p mínimo posible es 2/1001 ≈ 0.002.
# Salidas: outputs/tables/modelo_nulo_1000.csv; outputs/figs/modelo_nulo.png y figs/finales/fig8_modelo_nulo.png.
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/06b_modelo_nulo_1000.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
set.seed(2026)

SETS <- list(set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
             set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
             set3 = c("bio13", "bio17", "bio6", "bio4", "bio2"))
DESC <- c(bio1 = "Temperatura media anual (°C)", bio2 = "Rango diurno medio (°C)", bio3 = "Isotermalidad (%)",
          bio4 = "Estacionalidad de la temperatura", bio6 = "Temp. mínima del mes más frío (°C)",
          bio12 = "Precipitación anual (mm)", bio13 = "Precip. del mes más húmedo (mm)",
          bio14 = "Precip. del mes más seco (mm)", bio17 = "Precip. del trimestre más seco (mm)")
N_NULO <- 1000
TBICOLOR <- c(-73.43, -3.96)

bio <- rast("data/env/present/wc21_2.5m_bio_neotropico.tif")
sel_mr <- read_csv("outputs/tables/seleccionados_franjas.csv", show_col_types = FALSE) |> filter(adelgazamiento == "5km", M == "M1")
sel_tc <- read_csv("outputs/tables/seleccionados_tcacao_franjas.csv", show_col_types = FALSE) |> filter(adelgazamiento == "5km")
v_mr <- unique(unlist(SETS[unique(sel_mr$set)])); v_tc <- unique(unlist(SETS[unique(sel_tc$set)]))
VARS <- intersect(v_mr, v_tc); if (length(VARS) < 3) VARS <- union(v_mr, v_tc)

leer <- function(f) {
  p <- read_csv(f, show_col_types = FALSE)
  bind_cols(p[, c("lon", "lat")], terra::extract(bio[[VARS]], as.matrix(p[, c("lon", "lat")]))) |> na.omit()
}
mr <- leer("data/processed/mroreri_thin5km.csv")
tc <- leer("data/processed/tcacao_celda2.5m.csv")
i_tb <- which.min((mr$lon - TBICOLOR[1])^2 + (mr$lat - TBICOLOR[2])^2)
stopifnot(sqrt((mr$lon[i_tb] - TBICOLOR[1])^2 + (mr$lat[i_tb] - TBICOLOR[2])^2) < 0.05)

p_bil <- function(nulos, obs) {
  k <- min(sum(nulos <= obs), sum(nulos >= obs))
  c(k = k, p = min(1, 2 * (k + 1) / (length(nulos) + 1)))
}
nulo <- function(mr_d, etiqueta) {
  n <- nrow(mr_d)
  sims <- bind_rows(lapply(seq_len(N_NULO), function(k) {
    s <- tc[sample(nrow(tc), n), VARS]
    tibble(muestra = k, variable = VARS, media = colMeans(s), de = apply(s, 2, sd))
  }))
  obs <- tibble(variable = VARS, media = colMeans(mr_d[, VARS]), de = apply(mr_d[, VARS], 2, sd))
  prueba <- bind_rows(lapply(VARS, function(v) {
    sv <- sims[sims$variable == v, ]; o <- obs[obs$variable == v, ]
    pm <- p_bil(sv$media, o$media); pd <- p_bil(sv$de, o$de)
    tibble(variable = v, media_obs = o$media, media_nula = mean(sv$media), k_media = pm[["k"]], p_media = pm[["p"]],
           de_obs = o$de, de_nula = mean(sv$de), k_de = pd[["k"]], p_de = pd[["p"]])
  })) |> mutate(analisis = etiqueta, n_muestra = n, n_replicas = N_NULO, .before = 1)
  list(sims = sims, obs = obs, prueba = prueba)
}
nl <- nulo(mr, "todas las presencias"); nl2 <- nulo(mr[-i_tb, ], "sin la presencia sobre T. bicolor")
tab <- bind_rows(nl$prueba, nl2$prueba)
write_csv(tab, "outputs/tables/modelo_nulo_1000.csv")

lab <- function(v) ifelse(v %in% names(DESC), DESC[v], v)
largo <- function(d) d |> pivot_longer(c(media, de), names_to = "estadistico") |>
  mutate(estadistico = factor(estadistico, c("media", "de"), c("Media", "Desviación estándar")), variable = lab(variable))
g <- ggplot(largo(nl$sims), aes(value)) +
  geom_histogram(bins = 30, fill = "#009e73", colour = "white", alpha = 0.8) +
  geom_vline(data = largo(nl$obs), aes(xintercept = value), colour = "#d55e00", linewidth = 1) +
  facet_wrap(estadistico ~ variable, scales = "free", ncol = 4) +
  labs(title = "Modelo nulo: ambiente de M. roreri frente a muestras al azar de T. cacao",
       x = NULL, y = "Frecuencia",
       caption = paste0("Histogramas: media y desviación estándar de cada variable en ", N_NULO,
                        " muestras al azar de ", nrow(mr), " presencias de T. cacao (de ", nrow(tc), "). ",
                        "Línea naranja: valor de M. roreri.\nComo la Fig. 2 de Ramírez-Gil et al. (2021). ",
                        "p bilateral = 2(k + 1)/(n + 1); valores en outputs/tables/modelo_nulo_1000.csv.")) +
  theme_bw(base_size = 9) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        strip.text = element_text(size = 7))
ggsave("outputs/figs/modelo_nulo.png", g, width = 10, height = 2.3 * ceiling(2 * length(VARS) / 4) + 1, dpi = 300)
file.copy("outputs/figs/modelo_nulo.png", "outputs/figs/finales/fig8_modelo_nulo.png", overwrite = TRUE)

options(width = 200)
print(as.data.frame(tab |> select(analisis, variable, media_obs, media_nula, k_media, p_media, k_de, p_de)),
      row.names = FALSE, digits = 4)
