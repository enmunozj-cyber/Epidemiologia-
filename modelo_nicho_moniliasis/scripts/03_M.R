# =============================================================================
# 03_M.R — Fase 3: área accesible M (dos hipótesis)
#   M1 (principal): simulación de dispersión con grinnell (Machado-Stredel et al. 2021)
#   M2 (comparación): ecorregiones RESOLVE 2017 con presencias, recortadas a 250 km
#
# Ejecutar desde la raíz de modelo_nicho_moniliasis/. Requiere las salidas de 01 y 02.
# =============================================================================

suppressPackageStartupMessages({
  library(terra)
  library(sf)
  library(geodata)
  library(grinnell)
  library(dplyr)
  library(readr)
  library(ggplot2)
  library(usdm)
})

stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
for (d in c("data/processed/grinnell", "data/env/M1_grinnell", "data/env/M2_ecorregiones",
            "outputs/figs", "outputs/tables")) dir.create(d, recursive = TRUE, showWarnings = FALSE)

# Parámetros -------------------------------------------------------------------
F_PRES   <- "data/processed/mroreri_thin5km.csv"
F_BIO    <- "data/env/present/wc21_2.5m_bio_neotropico.tif"
N_BG     <- 10000
R_UMBRAL <- 0.8
VIF_UMBRAL <- 10
BIO_MIXTAS <- c("bio8", "bio9", "bio18", "bio19")
# Sets ajustados en la fase 3 (sin bio15: |r| > 0.8 con bio14/bio17 en el background de M1)
SETS <- list(
  set1 = c("bio13", "bio14", "bio1", "bio2", "bio3"),
  set2 = c("bio12", "bio14", "bio6", "bio2", "bio3"),
  set3 = c("bio13", "bio17", "bio6", "bio4", "bio2")
)
VARS_SETS <- unique(unlist(SETS))
# Variables de la PCA de grinnell: fijas (unión de los sets originales de la fase 2, con bio15),
# para que M1 sea la corrida aprobada; no dependen del ajuste posterior de los sets.
VARS_PCA <- c("bio1", "bio2", "bio3", "bio4", "bio6", "bio12", "bio13", "bio14", "bio15", "bio17")

# grinnell (todos criterio propio salvo los valores por defecto del paquete)
AGREGAR      <- 4            # 2.5' -> 10' (~18.5 km) para la simulación
KERNEL       <- "log_normal" # cola pesada: saltos largos ocasionales (transporte humano)
KS_PRINCIPAL <- 1.0          # sdlog del kernel lognormal, en píxeles de 10' (decisión del autor; 1.5 y 2.0 = sensibilidad)
KS_SENS      <- c(1.0, 1.5, 2.0)
MAX_DISP     <- 4            # por defecto del paquete
EVENTOS      <- 25           # por defecto del paquete
REPLICAS     <- 10           # por defecto del paquete
UMBRAL_IDON  <- 5            # % idoneidad (por defecto)
UMBRAL_ACC   <- 5            # % frecuencia de acceso (por defecto)
PROP_INICIO  <- 0.5          # por defecto
SEMILLA      <- 1

BUFFER_M2_KM <- 250          # criterio propio

set.seed(2026)

# Datos ------------------------------------------------------------------------
pres <- read_csv(F_PRES, show_col_types = FALSE)
pres_v <- vect(pres, geom = c("lon", "lat"), crs = "EPSG:4326", keepgeom = TRUE)
bio <- rast(F_BIO)

paises <- geodata::world(resolution = 2, level = 0, path = "data/raw")
col_dptos <- geodata::gadm("COL", level = 1, path = "data/raw")

# -----------------------------------------------------------------------------
# M1: simulación de dispersión (grinnell)
# -----------------------------------------------------------------------------
env10 <- terra::aggregate(bio[[VARS_PCA]], fact = AGREGAR, fun = "mean", na.rm = TRUE)
dat <- data.frame(species = "Moniliophthora_roreri", longitude = pres$lon, latitude = pres$lat)

simular <- function(ks) {
  out <- file.path("data/processed/grinnell", sprintf("ks_%.1f", ks))
  M_simulationR(data = dat, current_variables = env10,
                starting_proportion = PROP_INICIO, sampling_rule = "random", barriers = NULL,
                project = FALSE, dispersal_kernel = KERNEL, kernel_spread = ks,
                max_dispersers = MAX_DISP, suitability_threshold = UMBRAL_IDON,
                replicates = REPLICAS, dispersal_events = EVENTOS,
                access_threshold = UMBRAL_ACC, set_seed = SEMILLA,
                output_directory = out, overwrite = TRUE)
}

sims <- lapply(KS_SENS, simular); names(sims) <- sprintf("ks_%.1f", KS_SENS)
# Polígono de M escrito por grinnell en cada corrida (accessible_area_M.shp)
poligono_M <- function(ks) {
  p <- vect(file.path("data/processed/grinnell", sprintf("ks_%.1f", ks), "accessible_area_M.shp"))
  p <- terra::aggregate(p); crs(p) <- "EPSG:4326"; p
}

# Distancias del kernel por evento (cuantiles de la lognormal, en km)
km_px <- res(env10)[1] * 111.32
sens <- bind_rows(lapply(KS_SENS, function(ks) {
  p <- poligono_M(ks)
  tibble(kernel_spread = ks,
         mediana_km = round(qlnorm(0.5, 0, ks) * km_px),
         p95_km = round(qlnorm(0.95, 0, ks) * km_px),
         p99_km = round(qlnorm(0.99, 0, ks) * km_px),
         area_km2 = round(expanse(p, unit = "km")),
         presencias_dentro = sum(is.related(pres_v, p, "intersects")),
         presencias_inicio = nrow(sims[[sprintf("ks_%.1f", ks)]]$Simulation_occurrences))
}))

M1 <- poligono_M(KS_PRINCIPAL)
M1$M <- "M1_grinnell"
writeVector(M1, "data/processed/M1_grinnell.gpkg", overwrite = TRUE)

# -----------------------------------------------------------------------------
# M2: ecorregiones RESOLVE 2017 (Dinerstein et al. 2017) + buffer de 250 km
# -----------------------------------------------------------------------------
dir_eco <- "data/raw/ecoregions"
shp <- list.files(dir_eco, pattern = "[.]shp$", full.names = TRUE, recursive = TRUE)
if (!length(shp)) {
  unzip(file.path(dir_eco, "Ecoregions2017.zip"), exdir = dir_eco)
  shp <- list.files(dir_eco, pattern = "[.]shp$", full.names = TRUE, recursive = TRUE)
}
eco <- vect(shp[1], extent = ext(-125, -25, -30, 30))
eco <- makeValid(eco)
dentro <- relate(pres_v, eco, "intersects")            # matriz presencias x ecorregiones
idx <- which(colSums(dentro) > 0)
sin_eco <- which(rowSums(dentro) == 0)                 # presencias costeras fuera de polígonos
if (length(sin_eco)) idx <- union(idx, nearest(pres_v[sin_eco], eco)$to_id)
eco_sel <- eco[idx]
buf <- terra::aggregate(buffer(pres_v, BUFFER_M2_KM * 1000))
M2 <- terra::aggregate(terra::intersect(terra::aggregate(eco_sel), buf))
M2$M <- "M2_ecorregiones_buffer"
writeVector(M2, "data/processed/M2_ecorregiones_buffer.gpkg", overwrite = TRUE)

# -----------------------------------------------------------------------------
# Recorte, background, colinealidad y descripción de cada M
# -----------------------------------------------------------------------------
Ms <- list(M1_grinnell = M1, M2_ecorregiones_buffer = M2)
dirs_env <- c(M1_grinnell = "data/env/M1_grinnell", M2_ecorregiones_buffer = "data/env/M2_ecorregiones")

tab_col <- list(); descr <- list(); pares_bg <- list()
for (nm in names(Ms)) {
  m <- Ms[[nm]]
  env_m <- mask(crop(bio, m), m)
  writeRaster(env_m, file.path(dirs_env[[nm]], "wc21_2.5m_bio_present.tif"), overwrite = TRUE,
              gdal = "COMPRESS=DEFLATE")

  bg <- spatSample(env_m[[1]], size = N_BG, method = "random", na.rm = TRUE, xy = TRUE,
                   values = FALSE, replace = FALSE)
  bg <- as.data.frame(bg)
  vals <- terra::extract(env_m, as.matrix(bg[, c("x", "y")]))
  bg <- bind_cols(rename(bg, lon = x, lat = y), vals)
  write_csv(bg, sprintf("data/processed/background_%s.csv", nm))

  X <- bg[, setdiff(names(bio), BIO_MIXTAS)]
  r <- cor(X, method = "pearson")
  pr <- as.data.frame(as.table(r)) |> rename(v1 = Var1, v2 = Var2, r = Freq) |>
    filter(as.integer(v1) < as.integer(v2), abs(r) > R_UMBRAL,
           v1 %in% VARS_SETS, v2 %in% VARS_SETS) |> arrange(desc(abs(r))) |> mutate(M = nm)
  pares_bg[[nm]] <- pr
  vs <- usdm::vifstep(X, th = VIF_UMBRAL)

  tab_col[[nm]] <- bind_rows(lapply(names(SETS), function(s) {
    v <- SETS[[s]]; rr <- r[v, v]; diag(rr) <- NA
    w <- which(abs(rr) == max(abs(rr), na.rm = TRUE), arr.ind = TRUE)[1, ]
    vf <- usdm::vif(X[, v])
    tibble(M = nm, set = s, n_variables = length(v), variables = paste(v, collapse = ", "),
           max_abs_r = round(max(abs(rr), na.rm = TRUE), 3),
           par_max_r = paste(rownames(rr)[w[1]], colnames(rr)[w[2]], sep = "-"),
           max_VIF = round(max(vf$VIF), 2), var_max_VIF = vf$Variables[which.max(vf$VIF)],
           cumple = max_abs_r <= R_UMBRAL & max_VIF <= VIF_UMBRAL,
           vifstep_retiene = paste(vs@results$Variables, collapse = ", "))
  }))

  pa <- paises[is.related(paises, m, "intersects")]
  dp <- col_dptos[is.related(col_dptos, m, "intersects")]
  fuera <- pres[!is.related(pres_v, m, "intersects"), c("lon", "lat")]
  descr[[nm]] <- list(area_km2 = round(expanse(m, unit = "km")),
                      paises = sort(pa$NAME_0), dptos_col = sort(dp$NAME_1),
                      n_dentro = nrow(pres) - nrow(fuera), fuera = fuera)
}
tab_col <- bind_rows(tab_col)
write_csv(tab_col, "outputs/tables/colinealidad_background.csv")

# -----------------------------------------------------------------------------
# Mapa
# -----------------------------------------------------------------------------
caja <- ext(-120, -30, -25, 25)
paises_sf <- st_as_sf(crop(paises, caja))
m_sf <- bind_rows(st_as_sf(M2)[, "M"], st_as_sf(M1)[, "M"]) |>
  mutate(M = factor(M, levels = c("M2_ecorregiones_buffer", "M1_grinnell"),
                    labels = c("M2: ecorregiones + 250 km", "M1: simulación grinnell")))
g <- ggplot() +
  geom_sf(data = paises_sf, fill = "grey95", colour = "grey60", linewidth = 0.2) +
  geom_sf(data = m_sf, aes(fill = M, colour = M), alpha = 0.35, linewidth = 0.4) +
  geom_point(data = pres, aes(lon, lat), shape = 21, fill = "black", colour = "white", size = 1.8, stroke = 0.4) +
  scale_fill_manual(values = c("#e69f00", "#0072b2"), name = NULL) +
  scale_colour_manual(values = c("#b07800", "#004c7a"), name = NULL) +
  coord_sf(xlim = c(-120, -30), ylim = c(-25, 25), expand = FALSE) +
  labs(title = "Áreas accesibles (M) de Moniliophthora roreri", x = NULL, y = NULL,
       caption = paste0(
         "Puntos: ", nrow(pres), " presencias (adelgazadas a 5 km). ",
         sprintf("M1: grinnell, kernel lognormal (sdlog = %.1f píxeles de 10'), %d eventos, %d réplicas; %s km².",
                 KS_PRINCIPAL, EVENTOS, REPLICAS, format(descr$M1_grinnell$area_km2, big.mark = " ")), "\n",
         sprintf("M2: ecorregiones RESOLVE 2017 con presencias, recortadas a %d km de las presencias; %s km². ",
                 BUFFER_M2_KM, format(descr$M2_ecorregiones_buffer$area_km2, big.mark = " ")),
         "Límites: GADM vía geodata.")) +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom")
ggsave("outputs/figs/mapa_M.png", g, width = 8, height = 5.8, dpi = 300)

# -----------------------------------------------------------------------------
# Reporte
# -----------------------------------------------------------------------------
options(width = 200)
cat("\n===== Sensibilidad de M1 al kernel (lognormal, meanlog = 0) =====\n"); print(as.data.frame(sens), row.names = FALSE)
for (nm in names(descr)) {
  d <- descr[[nm]]
  cat("\n=====", nm, "=====\n")
  cat("Área:", format(d$area_km2, big.mark = " "), "km²\n")
  cat("Países:", paste(d$paises, collapse = ", "), "\n")
  cat("Departamentos de Colombia (", length(d$dptos_col), "):", paste(d$dptos_col, collapse = ", "), "\n")
  cat("Presencias dentro:", d$n_dentro, "de", nrow(pres), "\n")
  if (nrow(d$fuera)) { cat("Fuera:\n"); print(as.data.frame(d$fuera)) }
}
cat("\n===== Pares |r| >", R_UMBRAL, "en el background (variables de los sets) =====\n")
print(as.data.frame(bind_rows(pares_bg)), row.names = FALSE)
cat("\n===== Colinealidad de los sets en el background =====\n")
print(as.data.frame(select(tab_col, -vifstep_retiene)), row.names = FALSE)
cat("\nvifstep (VIF < 10, sin bio8/9/18/19) retiene:\n")
for (nm in names(Ms)) cat(" ", nm, ":", unique(tab_col$vifstep_retiene[tab_col$M == nm]), "\n")
