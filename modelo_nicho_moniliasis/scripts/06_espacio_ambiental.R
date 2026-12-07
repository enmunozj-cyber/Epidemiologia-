# =============================================================================
# 06_espacio_ambiental.R — Fase 6: nicho en el espacio ambiental (dualidad de Hutchinson)
#   M. roreri frente a su hospedero T. cacao
#
# 1. Una sola PCA (variables estandarizadas) sobre un fondo común: los backgrounds de M1 de M. roreri
#    y de la M de T. cacao juntos. Variables: las comunes a los modelos seleccionados de las dos especies;
#    si son menos de 3, la unión (criterio propio, pendiente de revisión del autor).
# 2. Elipsoides de volumen mínimo (MVE, nivel 0.95; ntbox::cov_center) de cada especie en los 3 primeros
#    componentes; volumen e índice de Jaccard (Monte Carlo, 100 000 puntos; Qiao et al. 2017).
#    Figura 3D como la Fig. 3 de Ramírez-Gil et al. 2021.
# 3. Modelo nulo como la Fig. 2 de Ramírez-Gil et al. 2021: 100 muestras al azar de presencias de
#    T. cacao del mismo tamaño que M. roreri; histogramas de la media y la DE de cada variable común,
#    con los valores reales de M. roreri.
# 4. Sensibilidad: sin la presencia sobre T. bicolor (Loreto, Perú; -73.43, -3.96).
#
# Presencias: M. roreri adelgazadas a 5 km (todas, no solo las de M1) y T. cacao 1 por celda de 2.5'
# (criterio propio: el nicho se describe con todas las presencias).
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/06_espacio_ambiental.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(scatterplot3d)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
dir.create("outputs/figs", showWarnings = FALSE, recursive = TRUE)
set.seed(2026)

SETS <- list(set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
             set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
             set3 = c("bio13", "bio17", "bio6", "bio4", "bio2"))
DESC <- c(bio1 = "Temperatura media anual (°C)", bio2 = "Rango diurno medio (°C)", bio3 = "Isotermalidad (%)",
          bio4 = "Estacionalidad de la temperatura", bio6 = "Temp. mínima del mes más frío (°C)",
          bio12 = "Precipitación anual (mm)", bio13 = "Precip. del mes más húmedo (mm)",
          bio14 = "Precip. del mes más seco (mm)", bio17 = "Precip. del trimestre más seco (mm)")
NIVEL  <- 0.95       # nivel del elipsoide MVE (criterio propio, habitual en ntbox)
N_MC   <- 100000     # puntos de Monte Carlo para el Jaccard
N_NULO <- 100        # muestras del modelo nulo (plan del autor)
TBICOLOR <- c(-73.43, -3.96)

bio <- rast("data/env/present/wc21_2.5m_bio_neotropico.tif")
sel_mr <- read_csv("outputs/tables/seleccionados_franjas.csv", show_col_types = FALSE) |>
  filter(adelgazamiento == "5km", M == "M1")
sel_tc <- read_csv("outputs/tables/seleccionados_tcacao_franjas.csv", show_col_types = FALSE) |>
  filter(adelgazamiento == "5km")
v_mr <- unique(unlist(SETS[unique(sel_mr$set)])); v_tc <- unique(unlist(SETS[unique(sel_tc$set)]))
VARS <- intersect(v_mr, v_tc); criterio_vars <- "comunes a los seleccionados de las dos especies"
if (length(VARS) < 3) { VARS <- union(v_mr, v_tc); criterio_vars <- "unión (menos de 3 comunes; criterio propio)" }
message("Variables (", criterio_vars, "): ", paste(VARS, collapse = ", "))

f_bg_tc <- list.files("data/processed", pattern = "^background_Mtc_.*\\.csv$", full.names = TRUE)
fondo <- bind_rows(read_csv("data/processed/background_M1_grinnell.csv", show_col_types = FALSE),
                   read_csv(f_bg_tc[1], show_col_types = FALSE))[, VARS] |> na.omit()

leer <- function(f) {
  p <- read_csv(f, show_col_types = FALSE)
  v <- terra::extract(bio[[VARS]], as.matrix(p[, c("lon", "lat")]))
  bind_cols(p[, c("lon", "lat")], v) |> na.omit()
}
mr <- leer("data/processed/mroreri_thin5km.csv")
tc <- leer("data/processed/tcacao_celda2.5m.csv")
i_tb <- which.min((mr$lon - TBICOLOR[1])^2 + (mr$lat - TBICOLOR[2])^2)
stopifnot("No se encontró la presencia sobre T. bicolor" =
            sqrt((mr$lon[i_tb] - TBICOLOR[1])^2 + (mr$lat[i_tb] - TBICOLOR[2])^2) < 0.05)

# 1. PCA sobre el fondo común -------------------------------------------------------------------
pca <- prcomp(fondo, center = TRUE, scale. = TRUE)
var_exp <- summary(pca)$importance[2, 1:3]
proyectar <- function(d) as.data.frame(predict(pca, d[, VARS]))[, 1:3]
cargas <- as.data.frame(pca$rotation[, 1:3]) |> tibble::rownames_to_column("variable")

# 2. Elipsoides y Jaccard -----------------------------------------------------------------------
elipsoide <- function(X) {
  e <- ntbox::cov_center(X, mve = TRUE, level = NIVEL, vars = 1:3)
  list(centro = e$centroid, cov = e$covariance, volumen = e$niche_volume)
}
dentro <- function(P, e) {   # distancia de Mahalanobis <= cuantil chi^2 del nivel
  mahalanobis(P, e$centro, e$cov) <= qchisq(NIVEL, df = 3)
}
jaccard <- function(a, b) {
  semiejes <- function(e) sqrt(eigen(e$cov)$values * qchisq(NIVEL, 3))
  lim <- function(e) { r <- max(semiejes(e)); rbind(e$centro - r, e$centro + r) }
  L <- rbind(lim(a), lim(b)); lo <- apply(L, 2, min); hi <- apply(L, 2, max)
  P <- sapply(1:3, function(k) runif(N_MC, lo[k], hi[k]))
  ia <- dentro(P, a); ib <- dentro(P, b)
  c(jaccard = sum(ia & ib) / sum(ia | ib), frac_mroreri_en_tcacao = sum(ia & ib) / sum(ia))
}
analizar <- function(mr_d, etiqueta) {
  pm <- proyectar(mr_d); pt <- proyectar(tc)
  em <- elipsoide(pm); et <- elipsoide(pt)
  j <- jaccard(em, et)
  tibble(analisis = etiqueta, n_mroreri = nrow(mr_d), n_tcacao = nrow(tc),
         volumen_mroreri = em$volumen, volumen_tcacao = et$volumen,
         razon_volumen = em$volumen / et$volumen, jaccard = j[["jaccard"]],
         fraccion_mroreri_dentro_de_tcacao = j[["frac_mroreri_en_tcacao"]],
         presencias_mroreri_dentro_elipsoide_tcacao = mean(dentro(as.matrix(pm), et)))
}
res <- bind_rows(analizar(mr, "todas las presencias"), analizar(mr[-i_tb, ], "sin la presencia sobre T. bicolor"))
write_csv(res, "outputs/tables/elipsoides_jaccard.csv")
write_csv(cargas, "outputs/tables/pca_cargas_fase6.csv")

# Figura 3D (como la Fig. 3 de Ramírez-Gil et al. 2021)
# Malla del elipsoide: meridianos y paralelos como líneas
malla <- function(e, n = 16, k = 60) {
  ev <- eigen(e$cov); A <- ev$vectors %*% diag(sqrt(ev$values * qchisq(NIVEL, 3)))
  a_xyz <- function(u, v) sweep(cbind(cos(u) * sin(v), sin(u) * sin(v), cos(v)) %*% t(A), 2, e$centro, "+")
  t <- seq(0, 2 * pi, length.out = k); s <- seq(0, pi, length.out = k)
  c(lapply(seq(0, 2 * pi, length.out = n + 1)[-1], function(u) a_xyz(rep(u, k), s)),     # meridianos
    lapply(seq(0, pi, length.out = n / 2 + 2)[-c(1, n / 2 + 2)], function(v) a_xyz(t, rep(v, k))))  # paralelos
}
dibujar <- function(s3, e, col) for (l in malla(e)) s3$points3d(l, type = "l", col = col, lwd = 0.6)
pm <- proyectar(mr); pt <- proyectar(tc); em <- elipsoide(pm); et <- elipsoide(pt)
png("outputs/figs/elipsoides_3d.png", width = 2400, height = 2300, res = 300)
par(oma = c(5.5, 0, 0, 0), mar = c(5, 3, 3, 2), font.main = 2)
todo <- rbind(as.matrix(pt), as.matrix(pm), do.call(rbind, malla(et)), do.call(rbind, malla(em)))
todo <- setNames(as.data.frame(todo), names(pt))
s3 <- scatterplot3d(todo, type = "n", angle = 55, box = TRUE, grid = TRUE,
                    xlab = sprintf("PC1 (%.0f %%)", 100 * var_exp[1]), ylab = sprintf("PC2 (%.0f %%)", 100 * var_exp[2]),
                    zlab = sprintf("PC3 (%.0f %%)", 100 * var_exp[3]),
                    main = "Nichos de M. roreri y T. cacao en el espacio ambiental")
s3$points3d(pt, pch = 16, cex = 0.3, col = adjustcolor("#009e73", 0.3))
dibujar(s3, et, adjustcolor("#006b4e", 0.45))
dibujar(s3, em, adjustcolor("#d55e00", 0.8))
s3$points3d(pm, pch = 21, bg = "#d55e00", col = "black", cex = 0.9)
# Leyenda debajo del gráfico, fuera de la caja 3D, para que no tape los elipsoides (revisión del autor, 2026-12-07).
# n de T. cacao = registros con valores climáticos (4 de los 2416 caen en celdas sin datos de WorldClim).
par(xpd = NA)
ley_txt <- c(sprintf("T. cacao (%d presencias)", nrow(tc)), sprintf("M. roreri (%d presencias)", nrow(mr)),
             "Elipsoide de T. cacao", "Elipsoide de M. roreri")
legend(text.width = 1.1 * max(strwidth(ley_txt, cex = 0.8)),x = grconvertX(0.5, "ndc", "user"), y = grconvertY(0.115, "ndc", "user"), xjust = 0.5, yjust = 0.5,
       ncol = 2, bty = "n", cex = 0.8, pch = c(16, 21, NA, NA), lty = c(NA, NA, 1, 1), lwd = c(NA, NA, 1.5, 1.5),
       pt.bg = c(NA, "#d55e00", NA, NA), col = c("#009e73", "black", "#006b4e", "#d55e00"),
       legend = c(sprintf("T. cacao (%d presencias)", nrow(tc)), sprintf("M. roreri (%d presencias)", nrow(mr)),
                  "Elipsoide de T. cacao", "Elipsoide de M. roreri"))
mtext(paste0("PCA de ", length(VARS), " variables bioclimáticas (unión de los sets seleccionados) sobre el background de las dos M.\n",
             "Elipsoides de volumen mínimo al ", 100 * NIVEL, " %. ",
             sprintf("Jaccard = %.2f; volumen de M. roreri / T. cacao = %.2f.", res$jaccard[1], res$razon_volumen[1])),
      side = 1, line = 4, adj = 0.05, cex = 0.6, outer = TRUE)
dev.off()
if (Sys.getenv("FIG_ONLY") == "1") { message("FIG_ONLY=1: solo la figura 3D (sin modelo nulo)"); quit(save = "no") }

# 3. Modelo nulo (como la Fig. 2 de Ramírez-Gil et al. 2021) -------------------------------------
nulo <- function(mr_d, etiqueta) {
  n <- nrow(mr_d)
  sims <- bind_rows(lapply(seq_len(N_NULO), function(k) {
    s <- tc[sample(nrow(tc), n), VARS]
    tibble(muestra = k, variable = VARS, media = colMeans(s), de = apply(s, 2, sd))
  }))
  obs <- tibble(variable = VARS, media = colMeans(mr_d[, VARS]), de = apply(mr_d[, VARS], 2, sd))
  prueba <- sims |> left_join(obs, by = "variable", suffix = c("", "_obs")) |>
    group_by(variable) |>
    summarise(media_obs = first(media_obs), media_nula = mean(media),
              p_media = min(1, 2 * min(mean(media <= media_obs), mean(media >= media_obs))),
              de_obs = first(de_obs), de_nula = mean(de),
              p_de = min(1, 2 * min(mean(de <= de_obs), mean(de >= de_obs))), .groups = "drop") |>
    mutate(analisis = etiqueta, n_muestra = n, .before = 1)
  list(sims = sims, obs = obs, prueba = prueba)
}
nl <- nulo(mr, "todas las presencias"); nl2 <- nulo(mr[-i_tb, ], "sin la presencia sobre T. bicolor")
write_csv(bind_rows(nl$prueba, nl2$prueba), "outputs/tables/modelo_nulo.csv")

lab <- function(v) ifelse(v %in% names(DESC), DESC[v], v)
dl <- nl$sims |> pivot_longer(c(media, de), names_to = "estadistico") |>
  mutate(estadistico = factor(estadistico, c("media", "de"), c("Media", "Desviación estándar")),
         variable = lab(variable))
ol <- nl$obs |> pivot_longer(c(media, de), names_to = "estadistico") |>
  mutate(estadistico = factor(estadistico, c("media", "de"), c("Media", "Desviación estándar")),
         variable = lab(variable))
g <- ggplot(dl, aes(value)) +
  geom_histogram(bins = 20, fill = "#009e73", colour = "white", alpha = 0.8) +
  geom_vline(data = ol, aes(xintercept = value), colour = "#d55e00", linewidth = 1) +
  facet_wrap(estadistico ~ variable, scales = "free", ncol = 4) +
  labs(title = "Modelo nulo: ambiente de M. roreri frente a muestras al azar de T. cacao",
       x = NULL, y = "Frecuencia",
       caption = paste0("Histogramas: media y desviación estándar de cada variable en ", N_NULO,
                        " muestras al azar de ", nrow(mr), " presencias de T. cacao (de ", nrow(tc), "). ",
                        "Línea naranja: valor de M. roreri.\nComo la Fig. 2 de Ramírez-Gil et al. (2021). ",
                        "Valores p (bilaterales) en outputs/tables/modelo_nulo.csv.")) +
  theme_bw(base_size = 9) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        strip.text = element_text(size = 7))
ggsave("outputs/figs/modelo_nulo.png", g, width = 10, height = 2.3 * ceiling(2 * length(VARS) / 4) + 1, dpi = 300)

options(width = 200)
cat("\nVariables:", paste(VARS, collapse = ", "), "(", criterio_vars, ")\n")
cat("Varianza explicada PC1-3:", round(100 * var_exp, 1), "\n")
cat("\n===== Cargas de la PCA =====\n"); print(as.data.frame(cargas), row.names = FALSE, digits = 3)
cat("\n===== Elipsoides y Jaccard =====\n"); print(as.data.frame(res), row.names = FALSE, digits = 4)
cat("\n===== Modelo nulo =====\n"); print(as.data.frame(bind_rows(nl$prueba, nl2$prueba)), row.names = FALSE, digits = 4)
