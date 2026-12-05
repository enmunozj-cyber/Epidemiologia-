# =============================================================================
# 01b_datos_tcacao.R — Fase 1 de Theobroma cacao (hospedero): limpieza y adelgazamiento
#
# Mismo criterio que M. roreri (01_datos.R), en el mismo orden. Usa la descarga GBIF ya hecha
# por 01_datos.R (0012519-261118162104854; ver data/raw/gbif_descarga_tcacao.txt), así que no
# requiere credenciales.
#
# Ejecutar desde la raíz de modelo_nicho_moniliasis/.
#   Rscript scripts/01b_datos_tcacao.R            # limpieza + un registro por celda de 2.5' (~5 km)
#   SOLO_LIMPIEZA=1 Rscript scripts/01b_datos_tcacao.R   # solo limpieza (para revisar el N)
# =============================================================================

suppressPackageStartupMessages({
  library(CoordinateCleaner)
  library(terra)
  library(geodata)
  library(dplyr)
  library(readr)
})

stopifnot("Ejecuta desde la raíz del proyecto (modelo_nicho_moniliasis/)" = dir.exists("scripts"))
for (d in c("data/processed", "outputs/tables")) dir.create(d, recursive = TRUE, showWarnings = FALSE)

# Parámetros (los mismos de 01_datos.R) -----------------------------------------
CAJA       <- c(xmin = -120, xmax = -30, ymin = -25, ymax = 25)
INCERT_MAX <- 5000    # m
BUF_MAR_M  <- 2000    # criterio propio: tolerancia costera por generalización de polígonos
ELEV_MAX   <- 2000    # m, DEM WorldClim; margen conservador sobre el rango del cacao (ver CLAUDE.md, Fase 1)
F_META     <- "data/raw/gbif_descarga_tcacao.txt"

key <- sub("^download_key: ", "", grep("^download_key: ", readLines(F_META), value = TRUE))
zip <- file.path("data/raw", paste0(key, ".zip"))
tmp <- tempfile(); unzip(zip, exdir = tmp)
raw <- read_tsv(list.files(tmp, full.names = TRUE)[1], col_types = cols(.default = col_character()), quote = "")

occ <- raw |>
  transmute(id = gbifID, especie = "Theobroma cacao",
            lon = as.numeric(decimalLongitude), lat = as.numeric(decimalLatitude),
            pais_gbif = countryCode, anio = as.integer(year), basisOfRecord,
            incertidumbre_m = as.numeric(coordinateUncertaintyInMeters),
            datasetKey, fuente = "GBIF") |>
  as.data.frame()

# Limpieza ----------------------------------------------------------------------
bitacora <- tibble(paso = integer(), filtro = character(), n_antes = integer(),
                   n_eliminados = integer(), n_restantes = integer())
registrar <- function(df_nuevo, n_antes, filtro) {
  bitacora <<- add_row(bitacora, paso = nrow(bitacora), filtro = filtro, n_antes = n_antes,
                       n_eliminados = n_antes - nrow(df_nuevo), n_restantes = nrow(df_nuevo))
  df_nuevo
}
filtrar <- function(df, mantener, filtro) {
  mantener[is.na(mantener)] <- FALSE
  registrar(df[mantener, , drop = FALSE], nrow(df), filtro)
}

occ <- registrar(occ, nrow(occ), paste0("Descarga GBIF ", key, " (hasCoordinate, sin geospatial issue, PRESENT)"))
occ <- filtrar(occ, !is.na(occ$lon) & !is.na(occ$lat), "Sin coordenadas numéricas")
occ <- filtrar(occ, cc_val(occ, lon = "lon", lat = "lat", value = "flagged", verbose = FALSE),
               "Coordenadas inválidas (cc_val)")
occ <- filtrar(occ, !occ$basisOfRecord %in% c("FOSSIL_SPECIMEN", "LIVING_SPECIMEN"),
               "basisOfRecord FOSSIL_SPECIMEN y LIVING_SPECIMEN (jardines botánicos y colecciones vivas)")
occ <- filtrar(occ, cc_zero(occ, lon = "lon", lat = "lat", value = "flagged", verbose = FALSE),
               "Coordenadas cero / 0,0 (cc_zero, buffer 0.5°)")
occ <- filtrar(occ, occ$lon >= CAJA["xmin"] & occ$lon <= CAJA["xmax"] &
                    occ$lat >= CAJA["ymin"] & occ$lat <= CAJA["ymax"],
               "Fuera de América tropical (lon -120 a -30, lat -25 a 25)")
occ$incert_NA <- is.na(occ$incertidumbre_m)
occ <- filtrar(occ, occ$incert_NA | occ$incertidumbre_m <= INCERT_MAX,
               "coordinateUncertaintyInMeters > 5000 (NA conservados)")
occ <- filtrar(occ, cc_cen(occ, lon = "lon", lat = "lat", species = "especie", test = "country",
                           buffer = 1000, value = "flagged", verbose = FALSE),
               "Centroides de país (cc_cen, buffer 1 km)")
occ <- filtrar(occ, cc_cap(occ, lon = "lon", lat = "lat", species = "especie",
                           buffer = 10000, value = "flagged", verbose = FALSE),
               "Capitales (cc_cap, buffer 10 km)")
occ <- filtrar(occ, cc_inst(occ, lon = "lon", lat = "lat", species = "especie",
                            buffer = 100, value = "flagged", verbose = FALSE),
               "Instituciones de biodiversidad (cc_inst, buffer 100 m)")

# Mar: límites de países (GADM vía geodata) con tolerancia costera
paises <- geodata::world(resolution = 2, level = 0, path = "data/raw")
paises <- terra::crop(terra::makeValid(paises), terra::ext(CAJA[["xmin"]] - 5, CAJA[["xmax"]] + 5,
                                                         CAJA[["ymin"]] - 5, CAJA[["ymax"]] + 5))
tierra_buf <- terra::buffer(terra::aggregate(paises), BUF_MAR_M)
pts <- terra::vect(occ, geom = c("lon", "lat"), crs = "EPSG:4326", keepgeom = TRUE)
occ <- filtrar(occ, terra::is.related(pts, tierra_buf, "intersects"),
               paste0("En el mar (fuera de tierra + ", BUF_MAR_M / 1000, " km)"))

# Altitud según el DEM de WorldClim 2.1 (2.5 arc-min); NA (celdas costeras) se conservan
dem <- geodata::elevation_global(res = 2.5, path = "data/env/raw")
occ$elev_dem <- round(terra::extract(dem, as.matrix(occ[, c("lon", "lat")]))[, 1])
occ <- filtrar(occ, is.na(occ$elev_dem) | occ$elev_dem <= ELEV_MAX,
               paste0("Fuera del rango altitudinal (> ", ELEV_MAX, " m, DEM)"))

occ <- occ |> distinct(especie, lon, lat, .keep_all = TRUE) |>
  registrar(nrow(occ), "Duplicados exactos de coordenadas")

# País por coordenadas (como en 01_datos.R; el código de GBIF como respaldo)
occ_sf <- sf::st_as_sf(mutate(occ, .fila = row_number()), coords = c("lon", "lat"), crs = 4326, remove = FALSE)
pais_xy <- sf::st_join(occ_sf, sf::st_as_sf(paises)[, "NAME_0"], join = sf::st_intersects, left = TRUE) |>
  sf::st_drop_geometry() |> distinct(.fila, .keep_all = TRUE) |> arrange(.fila)
limpio <- occ |> mutate(pais = coalesce(pais_xy$NAME_0, pais_gbif)) |>
  select(id, especie, lon, lat, pais, anio, basisOfRecord, datasetKey, incertidumbre_m, incert_NA, elev_dem, fuente)
write_csv(limpio, "data/processed/tcacao_limpio.csv")
write_csv(bitacora, "outputs/tables/bitacora_limpieza_tcacao.csv")

options(width = 200)
cat("\n===== Bitácora de limpieza de T. cacao =====\n"); print(as.data.frame(bitacora), row.names = FALSE)
cat("\n===== Registros limpios por país =====\n"); print(as.data.frame(count(limpio, pais, sort = TRUE)), row.names = FALSE)
if (Sys.getenv("SOLO_LIMPIEZA") == "1") quit(save = "no")

# Adelgazamiento: un registro por celda de 2.5' (~5 km, la resolución de las capas) -------------
# spThin no cabe en memoria con ~6000 registros (matriz de distancias de ~280 MB y copias, en un equipo
# de 7.8 GB). Criterio propio (decisión del autor, 2026-12-05), equivalente en escala al adelgazamiento
# a 5 km de M. roreri: se elige al azar un registro por celda (set.seed(2026)); las filas se ordenan
# antes por coordenada para que el resultado solo dependa de las coordenadas.
plantilla <- terra::rast("data/env/present/wc21_2.5m_bio_neotropico.tif")[[1]]
set.seed(2026)
thin <- limpio |> arrange(lon, lat) |>
  mutate(celda = terra::cellFromXY(plantilla, cbind(lon, lat))) |>
  group_by(celda) |> slice_sample(n = 1) |> ungroup() |> arrange(lon, lat)
write_csv(select(thin, especie, lon, lat, pais, celda), "data/processed/tcacao_celda2.5m.csv")
bitacora <- registrar(thin, nrow(limpio), "Adelgazamiento: 1 registro al azar por celda de 2.5' (~5 km; set.seed(2026))")
write_csv(bitacora, "outputs/tables/bitacora_limpieza_tcacao.csv")
cat("\nLimpio:", nrow(limpio), "| un registro por celda de 2.5':", nrow(thin), "\n")
cat("Por país:\n"); print(as.data.frame(count(thin, pais, sort = TRUE)), row.names = FALSE)
