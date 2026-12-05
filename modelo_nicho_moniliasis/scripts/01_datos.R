# =============================================================================
# 01_datos.R — Fase 1: extracción y limpieza de presencias
# Moniliophthora roreri (y descarga de Theobroma cacao para la fase 7)
#
# Ejecutar desde la raíz de modelo_nicho_moniliasis/ (el working directory).
# Credenciales GBIF (GBIF_USER, GBIF_PWD, GBIF_EMAIL) en modelo_nicho_moniliasis/.Renviron: R lee al
# iniciar el .Renviron del directorio de trabajo (si no existe, el de ~, que en Windows es Documentos).
# No versionar (.gitignore).
# renv: la primera vez correr renv::init(); tras instalar paquetes, renv::snapshot()
# =============================================================================

suppressPackageStartupMessages({
  library(rgbif)
  library(CoordinateCleaner)
  library(spThin)
  library(terra)
  library(sf)
  library(geodata)
  library(dplyr)
  library(readr)
  library(ggplot2)
})

stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
for (d in c("data/raw", "data/processed", "data/env", "outputs/figs", "outputs/tables")) {
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
}

# Parámetros ------------------------------------------------------------------
CAJA        <- c(xmin = -120, xmax = -30, ymin = -25, ymax = 25)
INCERT_MAX  <- 5000    # m
THIN_KM     <- 5       # conjunto principal (~1 registro por celda de 2.5 arc-min; ver CLAUDE.md)
THIN_SENS   <- c(10, 20) # solo para el análisis de sensibilidad de la fase 4
THIN_REPS   <- 100
BUF_MAR_M   <- 2000    # criterio propio: tolerancia costera por generalización de polígonos
ELEV_MAX    <- 2000    # m, DEM WorldClim; margen conservador sobre el rango del cacao (ver CLAUDE.md)
MIN_BLOQUES <- 25      # umbral del protocolo: <25 registros -> jackknife
# rgbif >= 3.9 usa por defecto el checklist nuevo de GBIF (claves alfanuméricas), que
# no sirve para name_usage() ni para el predicado taxonKey de occ_download().
# Se fija el GBIF Backbone Taxonomy clásico (claves enteras).
BACKBONE_GBIF <- "d7dddbf4-2cf0-4f39-9b2a-bb099caae36c"
# Colección de Microorganismos asociados al cacao de CasaLuker S.A. (CMCL): LIVING_SPECIMEN
# cuyas coordenadas son sitios de colecta de aislamientos (revisado 2026-11-23; ver CLAUDE.md)
DATASET_CMCL  <- "639c016d-ad77-4910-bbbd-a416d061a691"
# Datasets que documentan el hospedero (Theobroma); preferidos al resolver duplicados
DATASETS_HOSPEDERO <- c(
  "393b8c26-e4e0-4dd0-a218-93fc074ebf4e",  # INSDC Host Organism Sequences
  DATASET_CMCL,                            # Colección CasaLuker (CMCL)
  "2ce5b0bf-8ebe-4a20-ac95-79a4020cee2b"   # Agrosavia, patógenos del cacao en Colombia
)

# -----------------------------------------------------------------------------
# 1. Taxonomía
# -----------------------------------------------------------------------------
#' Devuelve usageKeys (aceptado + sinónimos) para un nombre y sinónimos conocidos.
#' Descarta coincidencias a rango superior (p. ej. "Monilia roreri" -> género Monilia).
obtener_keys <- function(nombre, sinonimos = character()) {
  consultar <- function(n) {
    b <- name_backbone(name = n, rank = "species", checklistKey = BACKBONE_GBIF)
    tipo <- if ("matchType" %in% names(b)) b$matchType else NA
    rango <- if ("rank" %in% names(b)) b$rank else NA
    if (is.na(tipo) || tipo %in% c("NONE", "HIGHERRANK") || !identical(toupper(rango), "SPECIES")) {
      message("  [descartado] '", n, "': matchType=", tipo, ", rank=", rango)
      return(NULL)
    }
    tibble(
      nombre_consultado = n,
      usageKey          = as.integer(b$usageKey),
      scientificName    = b$scientificName,
      status            = if ("status" %in% names(b)) b$status else NA,
      acceptedUsageKey  = if ("acceptedUsageKey" %in% names(b)) as.integer(b$acceptedUsageKey) else NA_integer_,
      matchType         = tipo
    )
  }

  tab <- bind_rows(lapply(c(nombre, sinonimos), consultar))
  stopifnot("No se encontró el nombre aceptado en el backbone" = nrow(tab) > 0)

  # Clave aceptada: la del propio registro si es ACCEPTED, o su acceptedUsageKey
  aceptada <- unique(na.omit(ifelse(tab$status == "ACCEPTED", tab$usageKey, tab$acceptedUsageKey)))

  # Sinónimos registrados en el backbone para la clave aceptada
  sin_bb <- bind_rows(lapply(aceptada, function(k) {
    s <- name_usage(key = k, data = "synonyms")$data
    if (is.null(s) || nrow(s) == 0) return(NULL)
    tibble(nombre_consultado = "(sinónimo backbone)", usageKey = as.integer(s$key),
           scientificName = s$scientificName, status = s$taxonomicStatus,
           acceptedUsageKey = as.integer(k), matchType = NA_character_)
  }))

  tab <- bind_rows(tab, sin_bb) |> distinct(usageKey, .keep_all = TRUE)
  list(tabla = tab, keys = unique(c(aceptada, tab$usageKey)))
}

message("Taxonomía M. roreri...")
tax_mr <- obtener_keys("Moniliophthora roreri", c("Crinipellis roreri", "Monilia roreri"))
message("Taxonomía T. cacao...")
tax_tc <- obtener_keys("Theobroma cacao")

write_csv(bind_rows(mutate(tax_mr$tabla, especie_objetivo = "Moniliophthora roreri"),
                    mutate(tax_tc$tabla, especie_objetivo = "Theobroma cacao")),
          "outputs/tables/taxonomia_keys.csv")
print(tax_mr$tabla)

# -----------------------------------------------------------------------------
# 2. Descarga GBIF (occ_download, con DOI). Reutiliza la descarga si ya existe.
# -----------------------------------------------------------------------------
cred <- Sys.getenv(c("GBIF_USER", "GBIF_PWD", "GBIF_EMAIL"))
if (any(cred == "")) stop("Faltan credenciales GBIF en .Renviron: ",
                          paste(names(cred)[cred == ""], collapse = ", "))

descargar_gbif <- function(keys, etiqueta) {
  f_meta <- file.path("data/raw", paste0("gbif_descarga_", etiqueta, ".txt"))

  if (file.exists(f_meta)) {
    key <- sub("^download_key: ", "", grep("^download_key: ", readLines(f_meta), value = TRUE))
    zip <- file.path("data/raw", paste0(key, ".zip"))
    if (file.exists(zip)) {
      message("  Reutilizando descarga existente ", key, " (borra ", f_meta, " para forzar una nueva)")
      return(zip)
    }
  }

  req <- occ_download(
    pred_in("taxonKey", keys),
    pred("hasCoordinate", TRUE),
    pred("hasGeospatialIssue", FALSE),
    pred("occurrenceStatus", "PRESENT"),
    format = "SIMPLE_CSV",
    user = cred[["GBIF_USER"]], pwd = cred[["GBIF_PWD"]], email = cred[["GBIF_EMAIL"]]
  )
  occ_download_wait(req, status_ping = 30)
  dl   <- occ_download_get(req, path = "data/raw", overwrite = TRUE)
  meta <- occ_download_meta(req)

  writeLines(c(
    paste0("download_key: ", as.character(req)),
    paste0("doi: ", meta$doi),
    paste0("fecha_descarga: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
    paste0("fecha_gbif: ", meta$created),
    paste0("registros: ", meta$totalRecords),
    paste0("taxonKeys: ", paste(keys, collapse = ", ")),
    "filtros: hasCoordinate=TRUE; hasGeospatialIssue=FALSE; occurrenceStatus=PRESENT",
    paste0("cita: ", gbif_citation(meta)$download)
  ), f_meta)

  as.character(dl)
}

message("Descarga GBIF M. roreri...")
zip_mr <- descargar_gbif(tax_mr$keys, "mroreri")
message("Descarga GBIF T. cacao (se usa en la fase 7)...")
zip_tc <- descargar_gbif(tax_tc$keys, "tcacao")

gbif_raw <- occ_download_import(as.download(zip_mr))

gbif <- gbif_raw |>
  transmute(
    id              = as.character(gbifID),
    especie         = "Moniliophthora roreri",
    lon             = as.numeric(decimalLongitude),
    lat             = as.numeric(decimalLatitude),
    pais_gbif       = countryCode,
    anio            = as.integer(year),
    basisOfRecord   = basisOfRecord,
    incertidumbre_m = as.numeric(coordinateUncertaintyInMeters),
    institutionCode = institutionCode,
    datasetKey      = datasetKey,
    occurrenceID    = occurrenceID,
    fuente          = "GBIF",
    # CMCL: el campo elevation (1080 m) es valor de plantilla y no se conserva
    notas = case_when(
      datasetKey == DATASET_CMCL & abs(lon - -76.7666667) < 1e-4 & abs(lat - 8.4333333) < 1e-4 ~
        "georreferencia a cabecera municipal",
      TRUE ~ NA_character_
    )
  )

# -----------------------------------------------------------------------------
# 3. Registros de literatura
# -----------------------------------------------------------------------------
f_lit <- "data/raw/literatura_presencias.csv"
cols_lit <- c("especie", "lon", "lat", "pais", "departamento", "localidad", "anio",
              "fuente_cita", "doi", "metodo_georreferencia", "incertidumbre_m")

if (!file.exists(f_lit)) {
  write_csv(as_tibble(setNames(replicate(length(cols_lit), character(), simplify = FALSE), cols_lit)), f_lit)
  message("  Plantilla creada: ", f_lit)
}

lit_raw <- read_csv(f_lit, col_types = cols(.default = col_character()))
lit <- if (nrow(lit_raw) > 0) {
  lit_raw |>
    transmute(
      id              = paste0("lit_", row_number()),
      especie         = "Moniliophthora roreri",
      lon             = as.numeric(lon),
      lat             = as.numeric(lat),
      pais_gbif       = pais,
      anio            = as.integer(anio),
      basisOfRecord   = "LITERATURE",
      incertidumbre_m = as.numeric(incertidumbre_m),
      institutionCode = NA_character_,
      datasetKey      = NA_character_,
      fuente          = "literatura",
      notas           = paste0(fuente_cita, "; ", metodo_georreferencia)
    ) |>
    filter(!is.na(lon), !is.na(lat))
} else NULL
message("  Registros de literatura: ", if (is.null(lit)) 0 else nrow(lit))

# -----------------------------------------------------------------------------
# 4. Limpieza
# -----------------------------------------------------------------------------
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

occ <- registrar(gbif, nrow(gbif), "Descarga GBIF (hasCoordinate, sin geospatial issue, PRESENT)")
if (!is.null(lit)) occ <- registrar(bind_rows(occ, lit), nrow(occ), "Unión con registros de literatura")
occ <- as.data.frame(occ)

occ <- filtrar(occ, cc_val(occ, lon = "lon", lat = "lat", value = "flagged", verbose = FALSE),
               "Coordenadas inválidas (cc_val)")
occ <- filtrar(occ, !(occ$basisOfRecord == "FOSSIL_SPECIMEN" |
                      (occ$basisOfRecord == "LIVING_SPECIMEN" & !occ$datasetKey %in% DATASET_CMCL)),
               paste("basisOfRecord FOSSIL_SPECIMEN y LIVING_SPECIMEN, excepto LIVING_SPECIMEN del dataset CMCL",
                     "(CasaLuker; coordenadas = sitios de colecta de aislamientos en fincas de cacao, revisión manual)"))
# ADN ambiental / metabarcoding: el modelo usa solo presencias de la enfermedad asociadas a
# Theobroma o Herrania (aislamientos, especímenes o reportes). Se identifican por el título del
# dataset (metagenoma, microbioma, metabarcoding, ambiental) o por occurrenceID de tipo OTU.
titulos_ds <- vapply(unique(na.omit(occ$datasetKey)), function(k)
  tryCatch(dataset_get(k)$title, error = function(e) NA_character_), character(1))
PATRON_AMB <- "metagenom|microbiom|metabarcod|environmental|eDNA|soil sample|uncultured"
ds_amb  <- names(titulos_ds)[grepl(PATRON_AMB, titulos_ds, ignore.case = TRUE)]
es_amb  <- occ$datasetKey %in% ds_amb | grepl("(^|:)OTU", occ$occurrenceID)
if (any(es_amb)) {
  message("  ADN ambiental / metabarcoding excluido:")
  print(data.frame(id = occ$id[es_amb], pais = occ$pais_gbif[es_amb],
                   dataset = titulos_ds[occ$datasetKey[es_amb]], row.names = NULL))
}
occ <- filtrar(occ, !es_amb, "Registros sin asociación al hospedero (ADN ambiental / metabarcoding)")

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

# Mar: límites de países (GADM vía geodata) recortados a la caja, con tolerancia costera
paises <- geodata::world(resolution = 2, level = 0, path = "data/raw")
paises <- terra::crop(terra::makeValid(paises), terra::ext(CAJA[["xmin"]] - 5, CAJA[["xmax"]] + 5,
                                                         CAJA[["ymin"]] - 5, CAJA[["ymax"]] + 5))
tierra_buf <- terra::buffer(terra::aggregate(paises), BUF_MAR_M)
pts <- terra::vect(occ, geom = c("lon", "lat"), crs = "EPSG:4326", keepgeom = TRUE)
occ <- filtrar(occ, terra::is.related(pts, tierra_buf, "intersects"),
               paste0("En el mar (fuera de tierra + ", BUF_MAR_M / 1000, " km)"))

# Altitud según el DEM de WorldClim 2.1 (2.5 arc-min), no el campo elevation de GBIF.
# Cacao en Colombia: típicamente 0-1200 m, excepcionalmente ~1500 m (Núñez-Rodríguez et al. 2020);
# 2000 m es un margen conservador (criterio propio). NA (celdas costeras sin dato) se conservan.
dem <- geodata::elevation_global(res = 2.5, path = "data/env/raw")   # misma copia que usa la fase 2
occ$elev_dem <- round(terra::extract(dem, as.matrix(occ[, c("lon", "lat")]))[, 1])
if (any(occ$elev_dem > ELEV_MAX, na.rm = TRUE)) {
  message("  Registros > ", ELEV_MAX, " m (DEM):")
  print(occ[which(occ$elev_dem > ELEV_MAX), c("id", "lon", "lat", "pais_gbif", "elev_dem")], row.names = FALSE)
}
occ <- filtrar(occ, is.na(occ$elev_dem) | occ$elev_dem <= ELEV_MAX,
               paste0("Fuera del rango altitudinal del hospedero (> ", ELEV_MAX, " m)"))

# Exclusiones manuales tras revisión experta (por coordenada: elimina todos los registros
# que caen en ella; GBIF 2249249779, 2249246421 y 2249244772 comparten la de México)
exclusiones <- tibble::tribble(
  ~lon,      ~lat,      ~motivo,
  -101.554,  23.874361, "fuera del rango del hospedero (altiplano semiárido sin cacao), posible error de georreferencia",
  -78.463036, -1.564272, "fuera del rango altitudinal del hospedero (3365 m, sin cultivo de cacao), posible error de georreferencia"
)
for (i in seq_len(nrow(exclusiones))) {
  en_punto <- abs(occ$lon - exclusiones$lon[i]) < 1e-4 & abs(occ$lat - exclusiones$lat[i]) < 1e-4
  occ <- filtrar(occ, !en_punto,
                 sprintf("Exclusión manual (%.3f, %.3f): %s", exclusiones$lon[i], exclusiones$lat[i], exclusiones$motivo[i]))
}

# Duplicados exactos (misma especie y coordenadas). Se conserva el registro con mejor
# documentación del hospedero: 1) literatura; 2) datasets que documentan hospedero Theobroma
# (INSDC Host, CasaLuker CMCL, Agrosavia); 3) resto (p. ej. iBOL, sin campo de hospedero).
occ <- occ |>
  mutate(.prio = case_when(fuente == "literatura" ~ 1L,
                           datasetKey %in% DATASETS_HOSPEDERO ~ 2L,
                           TRUE ~ 3L)) |>
  arrange(.prio) |>
  distinct(especie, lon, lat, .keep_all = TRUE) |>
  select(-.prio) |>
  registrar(nrow(occ), "Duplicados exactos de coordenadas (prioridad: literatura > INSDC Host / CMCL / Agrosavia > resto)")

# País asignado por coordenadas (homogéneo entre fuentes; GBIF/literatura como respaldo)
paises_sf <- sf::st_as_sf(paises)[, c("GID_0", "NAME_0")]
occ_sf <- sf::st_as_sf(mutate(occ, .fila = row_number()), coords = c("lon", "lat"),
                       crs = 4326, remove = FALSE)
pais_xy <- sf::st_join(occ_sf, paises_sf, join = sf::st_intersects, left = TRUE) |>
  sf::st_drop_geometry() |> distinct(.fila, .keep_all = TRUE)
limpio <- pais_xy |>
  mutate(pais = coalesce(NAME_0, pais_gbif)) |>
  select(id, especie, lon, lat, pais, anio, basisOfRecord, datasetKey, incertidumbre_m, incert_NA, fuente, notas)

write_csv(limpio, "data/processed/mroreri_limpio.csv")

# Distribución temporal (sin filtrar por año todavía)
temporal <- limpio |>
  mutate(decada = ifelse(is.na(anio), "sin año", paste0(floor(anio / 10) * 10, "s"))) |>
  count(decada, name = "n") |> arrange(decada)
write_csv(temporal, "outputs/tables/distribucion_temporal.csv")

# -----------------------------------------------------------------------------
# 5. Adelgazamiento espacial (spThin, 10 km, 100 réplicas)
# -----------------------------------------------------------------------------
adelgazar <- function(km) {
  # Orden fijo por coordenada: el resultado de spThin depende del orden de las filas, y así
  # solo depende de las coordenadas (no de qué registro sobrevivió al filtro de duplicados)
  set.seed(2026)
  th <- spThin::thin(loc.data = as.data.frame(arrange(limpio, lon, lat)), lat.col = "lat", long.col = "lon",
                     spec.col = "especie", thin.par = km, reps = THIN_REPS,
                     locs.thinned.list.return = TRUE, write.files = FALSE,
                     write.log.file = FALSE, verbose = FALSE)
  mejor <- th[[which.max(vapply(th, nrow, integer(1)))]]
  out <- limpio |> semi_join(mejor, by = c(lon = "Longitude", lat = "Latitude"))
  write_csv(select(out, especie, lon, lat, fuente), sprintf("data/processed/mroreri_thin%dkm.csv", km))
  out
}

# Conjunto principal (entra en la secuencia de la bitácora)
thin <- registrar(adelgazar(THIN_KM), nrow(limpio),
                  paste0("Adelgazamiento spThin ", THIN_KM, " km (mejor de ", THIN_REPS, " réplicas) - CONJUNTO PRINCIPAL"))

# Sensibilidad (cada uno parte del conjunto limpio; no se encadenan)
thin_sens <- lapply(THIN_SENS, adelgazar); names(thin_sens) <- paste0("thin", THIN_SENS, "km")
for (k in seq_along(THIN_SENS)) {
  bitacora <- add_row(bitacora, paso = NA_integer_,
                      filtro = paste0("Sensibilidad: spThin ", THIN_SENS[k], " km desde el conjunto limpio (no se usa para calibrar)"),
                      n_antes = nrow(limpio), n_eliminados = nrow(limpio) - nrow(thin_sens[[k]]),
                      n_restantes = nrow(thin_sens[[k]]))
}
write_csv(bitacora, "outputs/tables/bitacora_limpieza.csv")

# -----------------------------------------------------------------------------
# 6. Resúmenes y mapa
# -----------------------------------------------------------------------------
resumen <- count(limpio, pais, fuente, name = "limpio") |>
  left_join(count(thin, pais, fuente, name = paste0("thin", THIN_KM, "km")), by = c("pais", "fuente"))
for (nm in names(thin_sens)) resumen <- left_join(resumen, count(thin_sens[[nm]], pais, fuente, name = nm), by = c("pais", "fuente"))
resumen <- resumen |> mutate(across(starts_with("thin"), ~ coalesce(.x, 0L))) |>
  arrange(desc(.data[[paste0("thin", THIN_KM, "km")]]))
write_csv(resumen, "outputs/tables/resumen_pais_fuente.csv")

mapa <- ggplot() +
  geom_sf(data = sf::st_as_sf(paises), fill = "grey93", colour = "grey55", linewidth = 0.2) +
  geom_point(data = thin, aes(lon, lat, colour = fuente), size = 1.8, alpha = 0.85) +
  scale_colour_manual(values = c(GBIF = "#1b6ca8", literatura = "#d1495b"), name = "Fuente") +
  coord_sf(xlim = CAJA[c("xmin", "xmax")], ylim = CAJA[c("ymin", "ymax")], expand = FALSE) +
  labs(title = "Presencias de Moniliophthora roreri en el Neotrópico",
       x = NULL, y = NULL,
       caption = paste0("n = ", nrow(thin), " registros tras limpieza y adelgazamiento espacial a ",
                        THIN_KM, " km (spThin). Fuente: GBIF (",
                        sub("^doi: ", "", grep("^doi: ", readLines("data/raw/gbif_descarga_mroreri.txt"), value = TRUE)),
                        ")", if (any(thin$fuente == "literatura")) " y literatura" else "",
                        ". Límites: GADM vía geodata.")) +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(face = "bold"),
        plot.caption = element_text(hjust = 0, size = 7),
        legend.position = "bottom")
ggsave("outputs/figs/mapa_presencias.png", mapa, width = 8, height = 5.5, dpi = 300)

# -----------------------------------------------------------------------------
# 7. Reporte en consola
# -----------------------------------------------------------------------------
cat("\n===== Bitácora de limpieza =====\n"); print(as.data.frame(bitacora), row.names = FALSE)
cat("\n===== Resumen por país y fuente =====\n"); print(as.data.frame(resumen), row.names = FALSE)
cat("\n===== Distribución temporal (limpio) =====\n"); print(as.data.frame(temporal), row.names = FALSE)
cat("\nRegistros con incertidumbre NA (conservados):", sum(limpio$incert_NA), "de", nrow(limpio), "\n")
cat("Conteo final limpio:", nrow(limpio), "| principal", THIN_KM, "km:", nrow(thin),
    paste0("| ", THIN_SENS, " km: ", vapply(thin_sens, nrow, integer(1)), collapse = " "), "\n")
cat(if (nrow(thin) >= MIN_BLOQUES)
      sprintf("-> %d >= %d: alcanza para partición por bloques espaciales en la fase 4.\n", nrow(thin), MIN_BLOQUES)
    else
      sprintf("-> %d < %d: usar jackknife en la fase 4.\n", nrow(thin), MIN_BLOQUES))
