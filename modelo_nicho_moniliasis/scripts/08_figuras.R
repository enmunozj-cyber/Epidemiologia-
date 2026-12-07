# =============================================================================
# 08_figuras.R — Figuras finales para el artículo y la exposición (outputs/figs/finales/)
#   Títulos en negrita y aclaraciones al pie. Usa las salidas de las Fases 1 a 7.
#   Uso (desde modelo_nicho_moniliasis/): Rscript scripts/08_figuras.R
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(sf)
  library(dplyr)
  library(readr)
  library(ggplot2)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
DIR <- "outputs/figs/finales"; dir.create(DIR, recursive = TRUE, showWarnings = FALSE)
CAJA <- c(-120, -30, -25, 25)
paises <- st_as_sf(crop(geodata::world(resolution = 3, level = 0, path = "data/raw"), ext(CAJA)))
tema <- theme_bw(base_size = 9) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom", axis.text = element_text(size = 6))
mapa_base <- function() list(geom_sf(data = paises, fill = NA, colour = "grey30", linewidth = 0.15),
                             coord_sf(xlim = CAJA[1:2], ylim = CAJA[3:4], expand = FALSE))
a_df <- function(r, fact = 2) as.data.frame(aggregate(r, fact = fact, fun = "mean", na.rm = TRUE), xy = TRUE, na.rm = TRUE)
guardar <- function(g, f, w = 8, h = 5.5) ggsave(file.path(DIR, f), g, width = w, height = h, dpi = 300)

# 1. Presencias ---------------------------------------------------------------------------------
mr <- read_csv("data/processed/mroreri_thin5km.csv", show_col_types = FALSE)
tc <- read_csv("data/processed/tcacao_celda2.5m.csv", show_col_types = FALSE)
ev <- read_csv("data/raw/evaluacion_independiente.csv", show_col_types = FALSE)
g <- ggplot() +
  geom_sf(data = paises, fill = "grey96", colour = "grey60", linewidth = 0.15) +
  geom_point(data = tc, aes(lon, lat, colour = "T. cacao"), size = 0.35, alpha = 0.5) +
  geom_point(data = mr, aes(lon, lat, fill = "M. roreri"), shape = 21, colour = "black", size = 2, stroke = 0.3) +
  geom_point(data = ev, aes(lon, lat, fill = "M. roreri: evaluación independiente (Brasil)"), shape = 24,
             colour = "black", size = 2.2, stroke = 0.3) +
  scale_colour_manual(values = c("T. cacao" = "#009e73"), name = NULL) +
  scale_fill_manual(values = c("M. roreri" = "#d55e00", "M. roreri: evaluación independiente (Brasil)" = "#f0e442"), name = NULL) +
  coord_sf(xlim = CAJA[1:2], ylim = CAJA[3:4], expand = FALSE) +
  labs(title = "Presencias de Moniliophthora roreri y Theobroma cacao", x = NULL, y = NULL,
       caption = paste0("M. roreri: ", nrow(mr), " presencias adelgazadas a 5 km (spThin). T. cacao: ", nrow(tc),
                        " registros (1 por celda de 2.5'). Evaluación independiente: ", nrow(ev),
                        " registros de Brasil (2021-2023).\nFuente: GBIF (DOI 10.15468/dl.syjh86 y 10.15468/dl.skvdtj) y literatura.")) +
  tema
guardar(g, "fig1_presencias.png")

# 2. Áreas M ------------------------------------------------------------------------------------
Ms <- bind_rows(st_as_sf(vect("data/processed/Mtc_grinnell.gpkg"))["M"],
                st_as_sf(vect("data/processed/M2_ecorregiones_buffer.gpkg"))["M"],
                st_as_sf(vect("data/processed/M1_grinnell.gpkg"))["M"]) |>
  mutate(M = factor(M, c("Mtc_grinnell", "M2_ecorregiones_buffer", "M1_grinnell"),
                    c("T. cacao: grinnell", "M. roreri M2: ecorregiones + 250 km", "M. roreri M1: grinnell (principal)")))
# M2 solo como contorno (revisión del autor, 2026-12-07), para que se vea M1 debajo
m2 <- filter(Ms, M == "M. roreri M2: ecorregiones + 250 km")
g <- ggplot() +
  geom_sf(data = paises, fill = "grey96", colour = "grey60", linewidth = 0.15) +
  geom_sf(data = filter(Ms, M != "M. roreri M2: ecorregiones + 250 km"), aes(fill = M), colour = NA, alpha = 0.45) +
  geom_sf(data = m2, aes(colour = M), fill = NA, linewidth = 0.5) +
  geom_point(data = mr, aes(lon, lat), shape = 21, fill = "black", colour = "white", size = 1.6, stroke = 0.3) +
  scale_fill_manual(values = c("T. cacao: grinnell" = "#009e73", "M. roreri M1: grinnell (principal)" = "#0072b2"), name = NULL) +
  scale_colour_manual(values = c("M. roreri M2: ecorregiones + 250 km" = "#d55e00"), name = NULL) +
  coord_sf(xlim = CAJA[1:2], ylim = CAJA[3:4], expand = FALSE) +
  labs(title = "Áreas de calibración (M)", x = NULL, y = NULL,
       caption = paste0("M1 y M de T. cacao: simulación de dispersión con grinnell (Machado-Stredel et al. 2021; kernel lognormal,\n",
                        "sdlog = 1 píxel de 10', 25 eventos, 10 réplicas). M2 (contorno): ecorregiones RESOLVE 2017 con presencias,\n",
                        "recortadas a 250 km. Puntos: presencias de M. roreri.")) +
  tema + guides(fill = guide_legend(order = 1), colour = guide_legend(order = 2))
guardar(g, "fig2_areas_M.png")

# 3. Curvas de respuesta (copia de la Fase 4) -----------------------------------------------------
file.copy("outputs/figs/curvas_respuesta_M1_franjas.png", file.path(DIR, "fig3_curvas_respuesta.png"), overwrite = TRUE)
file.copy("outputs/figs/curvas_respuesta_M1_franjas_bgsesgo.png", file.path(DIR, "figS_curvas_respuesta_bgsesgo.png"), overwrite = TRUE)

# 4. Idoneidad presente y futura de las dos especies --------------------------------------------
GCM <- c("IPSL-CM6A-LR", "MIROC6", "MPI-ESM1-2-HR")
ESC <- c(presente = "Presente", ssp245_2041 = "SSP2-4.5 2041-2060", ssp585_2041 = "SSP5-8.5 2041-2060",
         ssp245_2061 = "SSP2-4.5 2061-2080", ssp585_2061 = "SSP5-8.5 2061-2080")
idon <- function(esp, M, e) {
  d <- file.path("outputs/rasters", esp, M)
  if (e == "presente") return(rast(file.path(d, "presente.tif"))[["mediana_cloglog"]])
  p <- strsplit(e, "_")[[1]]; per <- if (p[2] == "2041") "2041-2060" else "2061-2080"
  median(rast(lapply(GCM, function(g) rast(file.path(d, sprintf("%s_%s_%s.tif", g, p[1], per)))[["mediana_cloglog"]])))
}
# Extrapolación estricta (MOP) del mapa de consenso: celda en extrapolación si lo está en >= 1 de los 3 GCM
# (mismo criterio que 07c_extrapolacion_M1.R). Se dibuja como puntos grises en una malla de 0.5°
# (celdas de 2.5' agregadas x 12; punto si >= 50 % de las celdas de tierra están en extrapolación).
extrap_bin <- function(dir, e) {
  p <- strsplit(e, "_")[[1]]; per <- if (p[2] == "2041") "2041-2060" else "2061-2080"
  x <- max(rast(lapply(GCM, function(g) {
    m <- rast(file.path(dir, sprintf("mop_%s_%s_%s.tif", g, p[1], per)))[["extrapolacion_estricta"]]
    ifel(is.na(m), 0, ifel(m > 0, 1, 0))
  })))
  mask(x, rast(file.path(dir, "presente.tif"))[[1]])
}
extrap_pts <- function(x, fact = 12) {
  d <- as.data.frame(aggregate(x, fact = fact, fun = "mean", na.rm = TRUE), xy = TRUE, na.rm = TRUE)
  d[d[[3]] >= 0.5, c("x", "y")]
}
puntos_extrap <- function(dir) bind_rows(lapply(names(ESC)[-1], function(e)
  mutate(extrap_pts(extrap_bin(dir, e)), escenario = factor(ESC[[e]], ESC))))
for (esp in list(list("mroreri", "M1", "Moniliophthora roreri (M1)", "fig4_idoneidad_mroreri.png", "M1"),
                 list("tcacao", "Mtc", "Theobroma cacao", "fig5_idoneidad_tcacao.png", "la M de T. cacao"))) {
  u <- read_csv(sprintf("outputs/tables/proyecciones_%s_%s.csv", esp[[1]], esp[[2]]), show_col_types = FALSE)$umbral[1]
  df <- bind_rows(lapply(names(ESC), function(e) {
    d <- a_df(idon(esp[[1]], esp[[2]], e), 3); names(d)[3] <- "idoneidad"; mutate(d, escenario = ESC[[e]])
  }))
  df$escenario <- factor(df$escenario, ESC)
  px <- puntos_extrap(file.path("outputs/rasters", esp[[1]], esp[[2]]))
  g <- ggplot(df) + geom_raster(aes(x, y, fill = idoneidad)) +
    geom_point(data = px, aes(x, y), colour = "grey55", size = 0.12, shape = 16) + mapa_base() +
    scale_fill_viridis_c(option = "D", limits = c(0, 1), name = "Idoneidad (cloglog)") +
    facet_wrap(~ escenario, ncol = 2, drop = FALSE) +
    labs(title = sprintf("Idoneidad climática de %s, presente y futuro", esp[[3]]), x = NULL, y = NULL,
         caption = sprintf(paste0("Mediana de 10 réplicas bootstrap de los modelos seleccionados (maxnet, kuenm2), sin clamping; umbral de 5 %% de omisión: %.3f.\n",
                                  "Futuros: mapa de consenso = mediana celda a celda de la idoneidad de 3 GCM (IPSL-CM6A-LR, MIROC6, MPI-ESM1-2-HR).\n",
                                  "Puntos grises: extrapolación estricta (MOP; referencia = background de %s) en al menos 1 de los 3 GCM."), u, esp[[5]])) + tema
  guardar(g, esp[[4]], w = 8, h = 9.3)
}

# 5. MOP de M. roreri (M1) ----------------------------------------------------------------------
mop_df <- function(e) {
  m <- rast(file.path("outputs/rasters/mroreri/M1", paste0("mop_", e, ".tif")))[["n_variables_fuera_de_rango"]]
  tierra <- rast("outputs/rasters/mroreri/M1/presente.tif")[[1]]
  m <- ifel(is.na(m) & !is.na(tierra), 0, m)      # celdas análogas (sin variables fuera de rango) = 0
  d <- as.data.frame(aggregate(m, fact = 3, fun = "max", na.rm = TRUE), xy = TRUE, na.rm = TRUE)
  names(d)[3] <- "n"; d
}
mp <- bind_rows(mutate(mop_df("presente"), escenario = "Presente"),
                mutate(mop_df("IPSL-CM6A-LR_ssp585_2061-2080"), escenario = "IPSL-CM6A-LR SSP5-8.5 2061-2080"),
                mutate(mop_df("MPI-ESM1-2-HR_ssp245_2041-2060"), escenario = "MPI-ESM1-2-HR SSP2-4.5 2041-2060")) |>
  mutate(escenario = factor(escenario, c("Presente", "MPI-ESM1-2-HR SSP2-4.5 2041-2060", "IPSL-CM6A-LR SSP5-8.5 2061-2080")))
g <- ggplot(mp) + geom_raster(aes(x, y, fill = factor(pmin(n, 3)))) + mapa_base() +
  scale_fill_manual(values = c("0" = "grey90", "1" = "#fdae61", "2" = "#d7191c", "3" = "#7b0000"),
                    labels = c("análogo", "1 variable fuera de rango", "2", "3 o más"), name = NULL) +
  facet_wrap(~ escenario, ncol = 1) +
  labs(title = "Extrapolación del modelo de M. roreri (MOP)", x = NULL, y = NULL,
       caption = paste0("MOP (Owens et al. 2013; paquete mop): referencia = background de M1 (set2: bio12, bio14, bio6, bio2, bio3).\n",
                        "Colores: número de variables fuera del rango de calibración. Escenarios futuros: el más\n",
                        "moderado (MPI-ESM1-2-HR SSP2-4.5 2041-2060) y el más extremo (IPSL-CM6A-LR SSP5-8.5 2061-2080).")) +
  tema
guardar(g, "fig6_MOP_mroreri.png", w = 6.5, h = 10)

# 6-8. Elipsoides, modelo nulo y riesgo (copias de las Fases 6 y 7) --------------------------------
copias <- c("elipsoides_3d.png" = "fig7_elipsoides_3d.png", "modelo_nulo.png" = "fig8_modelo_nulo.png",
            "riesgo.png" = "fig9_riesgo.png")
for (src in names(copias)) {
  f <- file.path("outputs/figs", src)
  if (file.exists(f)) file.copy(f, file.path(DIR, copias[[src]]), overwrite = TRUE) else message("Falta ", f)
}
# S. Omisión frente a AICc (rehecha desde las tablas de calibración; revisión del autor, 2026-12-07):
# los modelos con AICc no válido (n.º de parámetros >= n.º de presencias - 1) se marcan aparte.
cal <- bind_rows(lapply(c("M1", "M2"), function(m) read_csv(sprintf("outputs/tables/calibracion_%s_franjas.csv", m),
                                                           show_col_types = FALSE))) |>
  mutate(tipo = case_when(seleccionado ~ "Seleccionado", aicc_valido ~ "Candidato (AICc válido)",
                          TRUE ~ "Candidato (AICc no válido: parámetros >= presencias - 1)"),
         tipo = factor(tipo, c("Candidato (AICc válido)", "Candidato (AICc no válido: parámetros >= presencias - 1)", "Seleccionado")))
n_na <- sum(is.na(cal$AICc))
g <- ggplot(filter(cal, !is.na(AICc)), aes(omision_5, AICc)) +
  geom_vline(xintercept = 0.05, linetype = "dashed", colour = "grey50") +
  geom_point(aes(colour = set, shape = tipo, size = tipo), alpha = 0.85, stroke = 0.6) +
  scale_shape_manual(values = c(16, 4, 17), name = NULL, drop = FALSE) +
  scale_size_manual(values = c(1.6, 1.8, 3.2), name = NULL, drop = FALSE) +
  scale_colour_manual(values = c(set1 = "#0072b2", set2 = "#e69f00", set3 = "#009e73"), name = "Set") +
  facet_wrap(~ M, scales = "free_y") +
  labs(title = "Omisión frente a AICc de los modelos candidatos de M. roreri (franjas)",
       x = "Tasa de omisión al 5 % (datos de evaluación)", y = "AICc",
       caption = paste0("126 candidatos por M (3 sets x 6 clases de features x 7 multiplicadores de regularización); maxnet con kuenm2.\n",
                        "Línea discontinua: omisión = 5 %. Seleccionados: pROC p < 0.05, omisión <= 5 % y ΔAICc <= 2 (Cobos et al. 2019).\n",
                        "x: AICc no válido (más parámetros que presencias - 1; excluidos del paso de AICc)",
                        if (n_na > 0) sprintf("; %d candidatos sin AICc no se muestran", n_na) else "",
                        ". El AICc no es comparable entre M.")) +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom", legend.box = "vertical")
guardar(g, "figS_omision_AICc_mroreri.png", w = 9, h = 5.8)

# S. Cambio de área por escenario según el background (05b_cambio_ensamble.R) ----------------------
ce <- read_csv("outputs/tables/cambio_area_ensamble.csv", show_col_types = FALSE) |>
  filter(M %in% c("M1", "M1_bgsesgo", "Mtc")) |>
  mutate(modelo = factor(c(M1 = "M. roreri M1, background uniforme", M1_bgsesgo = "M. roreri M1, background ponderado por el cacao",
                           Mtc = "T. cacao")[M],
                         c("M. roreri M1, background uniforme", "M. roreri M1, background ponderado por el cacao", "T. cacao")),
         escenario = factor(sprintf("%s\n%s", c(ssp245 = "SSP2-4.5", ssp585 = "SSP5-8.5")[ssp], periodo),
                            c("SSP2-4.5\n2041-2060", "SSP2-4.5\n2061-2080", "SSP5-8.5\n2041-2060", "SSP5-8.5\n2061-2080")))
dg <- position_dodge(width = 0.8)
g <- ggplot(ce, aes(escenario, cambio_mapa_mediana, fill = modelo)) +
  geom_hline(yintercept = 0, colour = "grey30", linewidth = 0.3) +
  geom_col(position = dg, width = 0.75) +
  geom_errorbar(aes(ymin = min_gcm, ymax = max_gcm), position = dg, width = 0.25, linewidth = 0.35) +
  scale_fill_manual(values = c("#0072b2", "#e69f00", "grey60"), name = NULL) +
  labs(title = "Cambio del área climáticamente idónea según el background", x = NULL,
       y = "Cambio del área idónea respecto al presente (%)",
       caption = paste0("Barras: cambio del área del mapa de consenso (mediana celda a celda de la idoneidad de IPSL-CM6A-LR, MIROC6 y\n",
                        "MPI-ESM1-2-HR, binarizada con el umbral de 5 % de omisión del presente). Barras de error: rango de los 3 GCM.\n",
                        "Background ponderado por el cacao: densidad de registros de T. cacao (sensibilidad; modelos sin bio14).")) +
  theme_bw(base_size = 9) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom", legend.direction = "vertical")
guardar(g, "figS_cambio_area_background.png", w = 7, h = 5.5)
cat("Figuras en", DIR, ":\n"); print(list.files(DIR))
