# Modelo de nicho ecológico de *Moniliophthora roreri*

Bitácora de decisiones del proyecto (insumo para el reporte ODMAP; Zurell et al. 2020) e instrucciones de trabajo para Claude. Es el único documento del proyecto.

## Instrucciones para Claude
- Responder en español, al grano, sin pasos de verificación innecesarios.
- No generar archivos ni código que no se pidan.
- Al proponer un método, separar lo respaldado en literatura (con cita) de lo que es criterio propio.
- Ir fase por fase: **no pasar a la siguiente sin confirmación explícita del autor**.
- Toda decisión nueva se documenta en este archivo (CLAUDE.md), en la sección de su fase.
- Las corridas largas (calibración, descargas) van en segundo plano, avisando el tiempo estimado; no dejar al autor esperando sin noticias.
- Métricas obligatorias en las fases de modelado: ROC parcial, omisión (5 % y 10 %), AICc, Boyce continuo, TSS, AUC; para mapas binarizados, matriz de confusión con FP y FN, sensibilidad, especificidad y F1, indicando el umbral.
- Gráficas: título en negrita, sin texto dentro del área de datos; las aclaraciones van al pie.

## Objetivo y fases
ENM de *M. roreri* en el Neotrópico (énfasis en Colombia), clima actual y futuro (SSP2-4.5 y SSP5-8.5), comparado con el modelo del hospedero *Theobroma cacao*.

1. Presencias — **confirmada**
2. Variables ambientales — **confirmada**
3. Área M — **confirmada**
4. Calibración (kuenm2) — **en curso**: `scripts/04_calibracion.R` escrito; la prueba reducida (`PRUEBA=1`) quedó detenida a pedido del autor y la corrida completa no se ha hecho.
5. Modelo final, proyecciones a futuro y MOP
6. Elipsoides de volumen mínimo (ntbox)
7. Modelo de *T. cacao* y superposición
8. Reporte ODMAP

## Entorno
- R 4.5.3 (Windows, ucrt): `"/c/Program Files/R/R-4.5.3/bin/Rscript.exe"`. Los scripts se ejecutan **desde `proyecto_moniliasis/`**, donde está el `.Renviron` con las credenciales de GBIF (no versionar; nunca escribirlas en código ni mostrarlas).
- Paquetes fijados con `renv` (`renv.lock`). `terra`, `sf`, `CoordinateCleaner` y `geodata` instalados como binarios de CRAN (la compilación de `terra` desde la fuente falló por falta de GDAL en Rtools 4.5); instalar siempre con `type = "binary"`. `grinnell` viene de GitHub (commit 1c40c96).
- Conflictos de nombres: usar `terra::aggregate()` y `terra::intersect()` cuando hay `dplyr`/`usdm` cargados.
- Scripts: `01_datos.R`, `02_variables.R` (`presente` / `futuro`), `03_M.R`, `04_calibracion.R` (`PRUEBA=1` para una prueba rápida con 2 features × 2 multiplicadores).

## Fase 1 — Presencias (`scripts/01_datos.R`)

### Datos
- GBIF: descarga `0012512-261118162104854`, DOI 10.15468/dl.syjh86 (2026-11-23), 148 registros.
  Filtros: `hasCoordinate = TRUE`, `hasGeospatialIssue = FALSE`, `occurrenceStatus = PRESENT`.
- *T. cacao* (para la fase 7): descarga `0012519-261118162104854` (ver `data/raw/gbif_descarga_tcacao.txt`).
- Literatura: `data/raw/literatura_presencias.csv`.
- Evaluación independiente (Brasil: Acre 2021, Amazonas 2023-2024): `data/raw/evaluacion_independiente.csv`. **No se usa para calibrar**; solo para evaluar el modelo final.

### Taxonomía
- Se usa el GBIF Backbone Taxonomy clásico (`checklistKey = d7dddbf4-2cf0-4f39-9b2a-bb099caae36c`) porque rgbif ≥ 3.9 usa por defecto el checklist nuevo, con claves alfanuméricas incompatibles con `name_usage()` y con el predicado `taxonKey` de `occ_download()`.
- Claves incluidas: *M. roreri* 2538068 (aceptado); sinónimos *Crinipellis roreri* 2538069, *Monilia roreri* 7715330 y *M. roreri* var. *gileri* 9666554.

### Criterio de presencia
El modelo usa solo presencias de la enfermedad asociadas a *Theobroma* o *Herrania* (aislamientos, especímenes o reportes), porque *M. roreri* infecta exclusivamente frutos de esos géneros. Se excluyen los registros de ADN ambiental o metabarcoding (OTU de muestras de suelo, agua o aire, sin hospedero asociado), sin importar su ubicación.

### Limpieza (orden de aplicación; conteos en `outputs/tables/bitacora_limpieza.csv`)
1. Coordenadas inválidas (`cc_val`).
2. basisOfRecord: se excluyen FOSSIL_SPECIMEN y LIVING_SPECIMEN, **excepto** los LIVING_SPECIMEN del dataset CMCL (ver decisión abajo).
3. **Registros sin asociación al hospedero (ADN ambiental / metabarcoding)**: se identifican por el título del dataset (metagenoma, microbioma, metabarcoding, ambiental, suelo, *uncultured*) o por un `occurrenceID` de tipo OTU. Excluye 3 registros:
   - 3761424787, Quintana Roo, México: OTU75673 de la muestra de suelo S532, dataset "Global soil microbiomes" (PlutoF), sin hospedero, sin colector y con fecha 2010/2021.
   - 5829849745, Azores, Portugal: "Metagenomic Survey of Compost Fungi from Terceira".
   - 3917266336, Finlandia: "marine metagenome Metagenome".
4. Coordenadas cero (`cc_zero`, buffer 0.5°).
5. Caja de América tropical: lon −120 a −30, lat −25 a 25. Tras el filtro 3 ya no elimina registros; los de Finlandia y Portugal eran metagenomas.
6. `coordinateUncertaintyInMeters` > 5000 m; los NA se conservan y se marcan (`incert_NA`).
7. Centroides de país (`cc_cen`, 1 km), capitales (`cc_cap`, 10 km), instituciones (`cc_inst`, 100 m). Referencia de las funciones: Zizka et al. 2019, *Methods Ecol. Evol.* 10:744-751.
8. Mar: puntos fuera de los límites de GADM 3.6 (vía `geodata`) con tolerancia de 2 km (criterio propio, por generalización de la línea de costa).
9. **Fuera del rango altitudinal del hospedero (> 2000 m)**: elevación extraída del DEM de WorldClim 2.1 a 2.5 arc-min, no del campo `elevation` de GBIF. Las celdas sin dato (NA, costeras) se conservan. El cacao en Colombia se cultiva típicamente entre 0 y 1200 m y excepcionalmente hasta ~1500 m (Núñez-Rodríguez et al. 2020, AiBi 8(S1):217-224); el umbral de 2000 m es un margen conservador (criterio propio). Excluye 5 registros en 2 coordenadas, que son los mismos puntos excluidos antes a mano: México (−101.554, 23.874; DEM 2274 m; 3 registros) y Ecuador (−78.463, −1.564; DEM 3365 m; 2 registros). Ningún otro registro supera 2000 m.
10. Exclusiones manuales (ver abajo). Se mantienen en el script como respaldo documental; tras el filtro 9 ya no eliminan registros.
11. Duplicados exactos de coordenadas. **Prioridad al conservar un registro por coordenada** (2026-11-27): 1) literatura; 2) datasets que documentan hospedero *Theobroma*: INSDC Host Organism Sequences (393b8c26), CasaLuker CMCL (639c016d) y Agrosavia (2ce5b0bf); 3) el resto. Con esta regla los 12 registros de iBOL que estaban en el conjunto limpio quedan reemplazados por el registro de INSDC Host de la misma coordenada (0 registros iBOL en el conjunto limpio). El N y las coordenadas del conjunto limpio no cambian.
12. Adelgazamiento espacial con spThin, 100 réplicas, réplica con más registros, `set.seed(2026)`. Antes de adelgazar, los registros se ordenan por longitud y latitud: el resultado de spThin depende del orden de las filas, y así solo depende de las coordenadas. Al introducir este orden fijo (2026-11-27), el N de los tres conjuntos no cambió (31, 28, 27), pero 7 de los 31 puntos del conjunto de 5 km se sustituyeron por otros a menos de 5 km (alternativas del mismo sitio); la Fase 2 se recalculó. Conjunto principal a 5 km (decisión del director, 2026-11-23; antes 10 km). Conjuntos a 10 y 20 km generados desde el conjunto limpio solo para el análisis de sensibilidad de la fase 4.
    Justificación: distancia mínima de 5 km (~1 registro por celda de 2.5 arc-min), para conservar el tamaño de muestra (n pequeño; Pearson et al. 2007) y la heterogeneidad climática de los valles andinos, donde el clima cambia en distancias cortas por la altitud. No existe una distancia óptima universal (Lamboley & Fourcade 2024), por lo que se evalúa la sensibilidad a 10 y 20 km en la Fase 4. La distancia no representa la dispersión del patógeno, cuya escala natural es local (Bailey et al. 2018).

No se filtra por año: 28 de 49 registros limpios no tienen año.

### Asociación al hospedero por dataset (revisión 2026-11-23, campos verbatim de GBIF)
- **INSDC Host Organism Sequences** (393b8c26; 77 registros, 24 en el conjunto limpio): los 77 indican hospedero en `associatedTaxa`. Son *Theobroma cacao* (70), *T. grandiflorum* (5, Ecuador) y *T. bicolor* (2, Perú). Los 77 son secuencias ITS de aislamientos ("isolate" en `occurrenceRemarks`). Ninguno es "uncultured" ni de origen ambiental.
- **Agrosavia, "Diversidad de patógenos responsables de enfermedades en el cultivo de cacao en Colombia"** (2ce5b0bf): `samplingProtocol` = "Aislado de mazorca de cacao proveniente de plantación en campo".
- **CMCL CasaLuker** (639c016d): "Aislado de: Theobroma cacao", de mazorcas.
- **INSDC Sequences** (d8cd16ba; Tabasco, México): secuencias de especímenes *voucher* (HT-ITV20 y HT-ITV27), sin campo de hospedero.
- **iBOL** (040c5662; 12 registros en el conjunto limpio): códigos de barras ITS (extensión DNADerivedData) sin campo de hospedero ni observaciones. No son metabarcoding. Sus `occurrenceID` (GBFSE…) indican secuencias tomadas de GenBank.
  - Cruce por coordenada (tolerancia 1 km, 2026-11-27) con INSDC Host, CMCL y literatura: **los 12 coinciden a 0 m con registros de INSDC Host**, que sí documentan hospedero *Theobroma*. Ninguno aporta una ubicación propia. Seguían en el conjunto limpio solo porque el filtro de duplicados conservaba el primer registro de cada coordenada. Resuelto con la prioridad del filtro de duplicados (paso 11).

### Decisiones tras revisión manual (2026-11-23)
- **Exclusión del punto de México (−101.554, 23.874)**: 3 registros GBIF (2249249779, 2249246421, 2249244772), dataset 040c5662-da76-4782-a48e-cdea1892d14c. Motivo: fuera del rango del hospedero (altiplano semiárido sin cacao), posible error de georreferencia.
- **Exclusión del punto de Ecuador (−78.463, −1.564)**: 2 registros GBIF (2249253246, 2249243302), mismo dataset iBOL (040c5662-da76-4782-a48e-cdea1892d14c). Detectado en la fase 2: 3365 m de elevación y bio1 = 9.4 °C. Motivo: fuera del rango altitudinal del hospedero (3365 m, sin cultivo de cacao), posible error de georreferencia. Igual que el punto de México, tiene coordenadas con 6 decimales (el resto del dataset usa 2) y sin año, lo que sugiere georreferencia a nivel de país.
- **Inclusión de los LIVING_SPECIMEN del dataset CMCL** ("Colección de Microorganismos asociados al cacao de CasaLuker S.A.", datasetKey 639c016d-ad77-4910-bbbd-a416d061a691; 22 registros, catálogo CMCL 224–245, 2022-2023). La revisión de los registros mostró que las coordenadas son sitios de colecta de aislamientos de mazorcas de *T. cacao* (`associatedTaxa` = "Aislado de: Theobroma cacao"; `occurrenceRemarks` = "Mazorcas de Cacao"), no la sede de la institución. Son tres sitios:
  - Palestina, Caldas (−75.683, 5.067): finca Granja Luker, finca de cacao con mazorcas infectadas; se acepta como sitio de colecta válido aunque también aloje la colección.
  - Necoclí, Antioquia (−76.767, 8.433): coordenada en la cabecera municipal; anotado en `notas` como "georreferencia a cabecera municipal".
  - Villanueva, Casanare (−72.824, 4.607).
- **Campo `elevation` de los registros CMCL no se usa**: 1080 m repetido en los 22 registros (también en Necoclí y Villanueva), valor de plantilla. Tampoco `locality` ("Granja Luker" en todos). El municipio real está en el campo `county`.

### Registros de literatura incorporados
| Localidad | Año | Fuente | Georreferencia | Incertidumbre |
|---|---|---|---|---|
| Finca Mate Pantano, km 12 vía Yopal-Matepantano, El Yopal (Casanare) | 2016 | Cárdenas Pardo et al. 2017, *Acta Biol. Colomb.* 22(2):209-220, doi:10.15446/abc.v22n2.61161 | GPS reportado en el artículo | 100 m |

### Resultado
- Limpio: 49 registros (`data/processed/mroreri_limpio.csv`).
- **Principal, adelgazado a 5 km: 31 registros** (`data/processed/mroreri_thin5km.csv`); ≥ 25, se usará partición por bloques espaciales en la fase 4.
- Sensibilidad: 10 km = 28 registros (`mroreri_thin10km.csv`); 20 km = 27 registros (`mroreri_thin20km.csv`).

## Fase 2 — Variables ambientales (`scripts/02_variables.R`)

### Capas
- Fuente climática: WorldClim 2.1, línea base 1970-2000.
- Actual: WorldClim 2.1 (1970-2000), bio1–bio19 y elevación, 2.5 arc-min, vía `geodata`; recortadas a lon −120 a −30, lat −25 a 25 (`data/env/present/`).
- Futuro: CMIP6 (WorldClim 2.1, `geodata::cmip6_world`, variable `bioc`), 2.5 arc-min; GCM MPI-ESM1-2-HR, IPSL-CM6A-LR y MIROC6; SSP2-4.5 y SSP5-8.5; 2041-2060 y 2061-2080 (`data/env/future/`, 12 archivos).
- Descargas globales originales en `data/env/raw/` (no versionar).

#### Estado de la descarga CMIP6
**12 de 12 escenarios completos** (2026-11-27). La descarga se detuvo el 2026-11-23 con MIROC6 SSP5-8.5 2061-2080 incompleto (11.8 MB de 436 MB). El archivo parcial se borró y se descargó de nuevo (457 065 945 bytes, igual al tamaño anunciado por el servidor). Verificación de los 12 archivos recortados: 19 capas, todos los píxeles legibles, rangos coherentes y la misma máscara de océano que el clima actual (1 830 417 celdas NA).

### Colinealidad
- Calculada con los valores en las 31 presencias del conjunto principal de 5 km (Pearson, |r| > 0.8; VIF > 10 con `usdm`). Con n = 31 las correlaciones son inestables; se recomienda repetir la revisión sobre el background de M en la fase 3 (criterio propio).
- La presencia excluida de Ecuador (3365 m) inflaba las correlaciones del bloque térmico: con ella bio5–bio6 tenía r = 0.85 y elev–bio6 r = −0.86; con el conjunto actual, 0.62 y −0.66.
- bio7 = bio5 − bio6 (colinealidad exacta, VIF infinito).
- Bloque térmico: bio1 tiene |r| de 0.81 a 0.96 con bio5, bio6, bio10, bio11 y elev. Solo un representante por set (bio1 o bio6).
- Elevación excluida de los sets (criterio propio): correlacionada con la temperatura (r = −0.81 con bio1, −0.88 con bio10) y estática en las proyecciones a futuro.
- bio8, bio9, bio18 y bio19 excluidas: combinan temperatura y precipitación y pueden tener discontinuidades artificiales (Booth 2022, Austral Ecology).
- Prioridad a precipitación (Ortega-Andrade et al. 2017: bio13 la más influyente; Jiménez et al. 2022: temperatura y humedad relativa en la epidemiología de M. roreri). WorldClim no ofrece humedad relativa; la precipitación se usa como proxy de humedad.

### Limitaciones de la fuente climática
- La línea base de WorldClim 2.1 es 1970-2000, mientras que las 21 presencias limpias con año son de 2008-2023 (28 de 49 no tienen año): hay un desfase temporal entre el clima de calibración y los registros.
- CHELSA 2.1 podría representar mejor la precipitación en zonas montañosas (Karger et al. 2017), relevante para los valles andinos donde se concentran registros de Colombia, Ecuador y Perú.

### Sets candidatos para kuenm2 (`outputs/tables/sets_variables.csv`)
| Set | Variables | max abs(r) | max VIF |
|---|---|---|---|
| set1 | bio13, bio14, bio1, bio2, bio3 | 0.47 | 2.1 |
| set2 | bio12, bio14, bio6, bio2, bio3 | 0.77 | 4.2 |
| set3 | bio13, bio17, bio6, bio4, bio2 | 0.51 | 2.1 |

Valores en las 31 presencias. **Sets ajustados en la fase 3 (2026-11-27)**: se retiró bio15 porque superaba |r| = 0.8 con bio14 y bio17 en el background de M1; se eligió bio15 por ser la variable con menos respaldo (criterio propio), y set1 y set3 se completaron con bio3 y bio2. Sets originales de la fase 2: set1 = bio13, bio14, bio15, bio1, bio2 (0.73 / 2.8); set2 = bio12, bio14, bio15, bio6, bio2, bio3 (0.77 / 4.4); set3 = bio13, bio17, bio15, bio6, bio4 (0.75 / 3.7).

**Fases 1 y 2 confirmadas por el autor el 2026-11-27.**

## Fase 3 — Área accesible M (`scripts/03_M.R`)

### Marco
M es el área que la especie ha podido alcanzar por dispersión en el periodo relevante; es el área de calibración adecuada porque el background debe venir de sitios accesibles (Barve et al. 2011, *Ecol. Model.* 222:1810-1819; componente M del diagrama BAM, Soberón & Peterson 2005). Se comparan dos hipótesis de M en la fase 4.

### M1 (principal): simulación de dispersión con `grinnell`
Machado-Stredel et al. 2021, *Frontiers of Biogeography*, doi:10.21425/F5FBG48814. Paquete `grinnell` 0.0.22 (GitHub fmachados/grinnell, commit 1c40c96), función `M_simulationR()`: PCA de las variables, elipsoide en los 3 primeros componentes como idoneidad, y simulación de eventos de dispersión desde las presencias.

| Parámetro | Valor | Origen |
|---|---|---|
| Variables de la PCA | bio1, bio2, bio3, bio4, bio6, bio12, bio13, bio14, bio15, bio17 (unión de los sets originales de la fase 2; se mantienen fijas tras el ajuste de sets para no cambiar la corrida aprobada) | criterio propio |
| Resolución de la simulación | 10′ (~18.5 km; capas de 2.5′ agregadas por la media) | criterio propio (tiempo de cómputo) |
| Clima | constante, actual (`project = FALSE`) | instrucción del autor |
| Kernel | lognormal (`meanlog = 0`): cola pesada, saltos largos ocasionales | **criterio propio** |
| `kernel_spread` (sdlog, en píxeles de 10′) | **1.0** (sensibilidad: 1.5 y 2.0) | **criterio propio**; 1.0 elegido por el autor (2026-11-27) |
| Eventos de dispersión / réplicas / dispersores máx. | 25 / 10 / 4 | valores por defecto del paquete |
| Umbral de idoneidad / de acceso | 5 % / 5 % | valores por defecto |
| Proporción de presencias de inicio | 0.5, aleatoria, semilla 1 | valores por defecto |
| Barreras | ninguna | criterio propio (el transporte humano cruza los Andes) |

Justificación del kernel: *M. roreri* se dispersa a larga distancia por transporte humano de material infectado (Díaz-Valderrama & Aime 2016, *Heredity*), además de la dispersión local por esporas (Bailey et al. 2018). Un kernel lognormal con mediana de 1 píxel (~19 km) y cola pesada representa la mezcla de movimientos locales frecuentes y saltos largos raros. No hay valores publicados de kernel para este patógeno.

**Sensibilidad al kernel** (distancias por evento, cuantiles de la lognormal):

| sdlog | Mediana | P95 | P99 | Área M1 (km²) | Presencias dentro |
|---|---|---|---|---|---|
| **1.0 (principal)** | 19 km | 96 km | 190 km | **4 972 918** | 30/31 |
| 1.5 (sensibilidad) | 19 km | 219 km | 608 km | 10 672 339 | 30/31 |
| 2.0 (sensibilidad) | 19 km | 498 km | 1 946 km | 13 080 210 | 30/31 |

- sdlog = 1.0 como M1 principal (decisión del autor): con 1.5, M1 se extiende a toda la Amazonía, las Guayanas, celdas dispersas del noreste de Brasil y el borde de Paraguay y Argentina, sin registros, y es ~10 veces M2. Las corridas de 1.5 y 2.0 se conservan como sensibilidad en `data/processed/grinnell/ks_1.5/` y `ks_2.0/`.
- M1 principal (sdlog 1.0): 4 972 918 km²; 16 países (Belice, Bolivia, Brasil, Colombia, Costa Rica, Curazao, Ecuador, El Salvador, Guatemala, Honduras, Jamaica, México, Nicaragua, Panamá, Perú, Venezuela) y 32 departamentos de Colombia (todos excepto San Andrés y Providencia).
- **Tabasco (−93.88, 17.94) queda fuera de M1, sin corrección ad hoc** (decisión del autor). Su idoneidad en el elipsoide es 0 (bajo el umbral de 5 %), así que nunca es punto de inicio, y la dispersión simulada desde Costa Rica no lo alcanza; lo mismo ocurre con `starting_proportion = 1` (probado: 5.6 y 11.4 millones de km² para sdlog 1.0 y 1.5, Tabasco igualmente fuera). Interpretación: Tabasco es parte del frente de invasión y llegó por dispersión humana; las poblaciones fuera del centro de origen son producto de dispersión clonal desde Sudamérica (Díaz-Valderrama & Aime 2016, *Heredity*), que una simulación basada en un kernel de dispersión no reproduce. M2 sí incluye Tabasco, y la comparación de M en la fase 4 evalúa el efecto de incluirlo o no.
- La presencia de (−79.68, −5.26), Perú, también tiene idoneidad 0, pero queda dentro de M1 por dispersión desde presencias vecinas.
- Las 3 presencias de evaluación independiente de Brasil (Cruzeiro do Sul, Tabatinga, Benjamin Constant) quedan dentro de M1 con los tres valores de sdlog y fuera de M2.

### M2 (comparación): ecorregiones + buffer
- Ecorregiones terrestres RESOLVE 2017 (Dinerstein et al. 2017, *BioScience*), `data/raw/ecoregions/Ecoregions2017.zip`.
- Se seleccionan las ecorregiones que contienen al menos una presencia (las presencias costeras fuera de todo polígono toman la ecorregión más cercana), se disuelven y se recortan a la unión de buffers de 250 km alrededor de las presencias (radio: criterio propio).

### Background y colinealidad
- 10 000 puntos aleatorios sin reemplazo en celdas de 2.5′ dentro de cada M (`data/processed/background_M1_grinnell.csv`, `background_M2_ecorregiones_buffer.csv`). Capas actuales recortadas en `data/env/M1_grinnell/` y `data/env/M2_ecorregiones/`.
- Background de M1 regenerado con la M1 de sdlog 1.0.
- Colinealidad recalculada con los valores del background (`outputs/tables/colinealidad_background.csv`). Con los sets originales, en M1 (sdlog 1.5) los tres fallaban por poco el criterio de |r| ≤ 0.8 por bio15 (bio14–bio15 r = −0.82; bio15–bio17 r = −0.83), lo que motivó el ajuste de sets (fase 2). Con los sets ajustados, los tres cumplen en ambas M:

| Set | M1 (sdlog 1.0): max abs(r) | M1: max VIF | M2: max abs(r) | M2: max VIF |
|---|---|---|---|---|
| set1 | 0.62 (bio3–bio14) | 2.15 | 0.43 (bio1–bio13) | 1.60 |
| set2 | 0.76 (bio12–bio14) | 3.59 | 0.54 (bio12–bio14) | 2.25 |
| set3 | 0.62 (bio2–bio6) | 1.90 | 0.46 (bio6–bio13) | 1.54 |

### Limitación
La dispersión asistida por humanos no sigue un kernel de difusión: depende de rutas comerciales y del movimiento de material vegetal, y es episódica. Por eso los parámetros del kernel no se pueden estimar a partir de la biología del patógeno, y el tamaño de M1 depende mucho del valor elegido (de 5.0 a 13.1 millones de km² con sdlog de 1.0 a 2.0). Esto justifica comparar M1 con una M independiente del kernel (M2) en la fase 4.

**Fase 3 confirmada por el autor el 2026-11-27.**

## Fase 4 — Calibración (`scripts/04_calibracion.R`) — en curso
Diseño acordado (sin resultados todavía):
- maxnet con `kuenm2` (`prepare_user_data()` + `calibration()`); features l, q, lq, lp, lqp, lqh; multiplicadores de regularización 0.1, 0.25, 0.5, 1, 2, 3, 4; 3 sets → 126 candidatos por M. Solo el set completo de variables (`min_number` = número de variables del set).
- Presencias del conjunto de 5 km dentro de cada M (M1: 30, sin Tabasco; M2: 31) y los 10 000 puntos de background de cada M.
- Partición: 4 bloques espaciales de `ENMeval::get.block()`, incorporados con `kuenm2::replace_partition()`. Se usa kuenm2 y no ENMeval porque kuenm2 acepta particiones definidas por el usuario.
- Selección en tres pasos (Cobos et al. 2019, PeerJ 7:e6281), entre los 3 sets de cada M: pROC p < 0.05 → omisión (5 %) ≤ 5 % → ΔAICc ≤ 2. Si ningún candidato cumple el paso 2, tolerancia de kuenm2 (omisión mínima + 0.01), marcada en la columna `criterio_omision`. La selección interna de kuenm2 (por set) no se usa.
- AUC de calibración y evaluación, AUCdiff, Boyce continuo y TSS se calculan por bloque con la misma función de ajuste de kuenm2 (`glmnet_mx`), porque kuenm2 no los reporta.
- Matriz de confusión de los seleccionados al umbral de 10 % de omisión de entrenamiento; con datos de solo presencia, FP y especificidad se calculan sobre el background, no sobre ausencias reales.
- Calibración en M1 y M2 por separado; sensibilidad al adelgazamiento (10 y 20 km) con la M principal (M1) y el set del mejor modelo (Lamboley & Fourcade 2024).
