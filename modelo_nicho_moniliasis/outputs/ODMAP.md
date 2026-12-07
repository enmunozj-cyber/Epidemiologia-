# ODMAP — Borrador del protocolo (Zurell et al. 2020, *Ecography* 43:1261-1277)

Borrador generado el 2026-12-06 a partir de `CLAUDE.md` y de los resultados (`outputs/RESUMEN_RESULTADOS.md`). Lo que no está documentado se marca con **[REVISAR]**. Las decisiones marcadas "criterio propio, pendiente de revisión del autor" se tomaron sin el autor el 2026-12-06.

## 1. Overview (Visión general)

| Elemento | Contenido |
|---|---|
| Autores | Emma [REVISAR: nombre completo, coautores y afiliación]; curso del profesor Joaquín Guillermo Ramírez-Gil |
| Contacto | [REVISAR] |
| Título | Modelo de nicho ecológico de *Moniliophthora roreri* en el Neotrópico, clima actual y futuro, comparado con *Theobroma cacao* [REVISAR: título definitivo] |
| Palabras clave | moniliasis del cacao, frosty pod rot, nicho ecológico, maxnet, kuenm2, CMIP6, BAM, riesgo [REVISAR] |
| Objetivo del modelo | Mapeo e interpretación: distribución potencial actual y futura del patógeno, comparación del nicho del patógeno con el del hospedero y mapa de riesgo |
| Ubicación | Neotrópico (lon −120 a −30, lat −25 a 25), con énfasis en Colombia |
| Escala | Resolución de 2.5′ (~4.6 km); extensión de calibración = M de cada especie; extensión de proyección = Neotrópico |
| Taxón | *Moniliophthora roreri* (Cif.) H.C. Evans et al. (hongo, Agaricales); hospedero *Theobroma cacao* L. |
| Hipótesis | (1) El nicho climático del patógeno es un subconjunto no aleatorio del nicho del hospedero. (2) El cambio climático modifica el área idónea del patógeno y la superposición con el hospedero. [REVISAR: formulación] |
| Supuestos | Equilibrio aproximado del patógeno con el clima dentro de M; las presencias asociadas a *Theobroma*/*Herrania* representan el nicho del patógeno; el nicho se conserva en el tiempo (transferencia a 2041-2080); la precipitación sirve como proxy de humedad. La dispersión humana hace que el equilibrio sea dudoso fuera del centro de origen (Díaz-Valderrama & Aime 2016) |
| Algoritmo | Maxent (maxnet; Phillips et al. 2017) vía kuenm2 0.1.4 |
| Flujo de trabajo | Fase 1 presencias → Fase 2 variables → Fase 3 M (grinnell) → Fase 4 calibración y selección en tres pasos → Fase 5 modelo final, proyecciones y MOP → Fase 6 elipsoides y modelo nulo → Fase 7 modelo de *T. cacao* y mapa de riesgo |
| Software | R 4.5.3; kuenm2 0.1.4, maxnet 0.1.4, glmnet 5.2, ENMeval 2.0.6, grinnell 0.0.22 (GitHub 1c40c96), mop 0.1.5, ntbox 0.7.2 (GitHub), terra 1.9-60, sf 1.1-4, geodata 0.6-9, rgbif 3.9.0, CoordinateCleaner 3.0.1, spThin 0.2.0, usdm 2.1-7; versiones fijadas con renv (`renv.lock`) |
| Disponibilidad de código y datos | Repositorio GitHub `enmunozj-cyber/Epidemiologia-`, carpeta `modelo_nicho_moniliasis/` (scripts 01-08). Las capas climáticas no se versionan; se regeneran con `02_variables.R` |

## 2. Data (Datos)

### Biodiversidad
| Elemento | Contenido |
|---|---|
| Taxonomía | GBIF Backbone (claves 2538068, sinónimos 2538069, 7715330, 9666554) |
| Ecología | Parásito obligado de frutos de *Theobroma* y *Herrania*; dispersión local por esporas (Bailey et al. 2018) y a larga distancia por transporte humano (Díaz-Valderrama & Aime 2016) |
| Tipo de datos | Solo presencias |
| Fuente | GBIF, descarga 0012512-261118162104854 (DOI 10.15468/dl.syjh86; 148 registros); literatura (Cárdenas Pardo et al. 2017); evaluación independiente con 3 registros de Brasil (2021-2023). *T. cacao*: GBIF 0012519-261118162104854 (DOI 10.15468/dl.skvdtj; 10 048 registros) |
| Diseño de muestreo | Oportunista (colecciones, secuencias de aislamientos, colecciones de cultivos) |
| Limpieza | CoordinateCleaner (Zizka et al. 2019): `cc_val`, `cc_zero`, `cc_cen`, `cc_cap`, `cc_inst`; basisOfRecord (excepción documentada para CMCL); exclusión de ADN ambiental; incertidumbre ≤ 5 km; mar (GADM + 2 km; criterio propio); altitud > 2000 m en el DEM (criterio propio); duplicados con prioridad a registros con hospedero documentado. 148 → 49 registros limpios |
| Sesgo espacial | Adelgazamiento con spThin a 5 km → 31 presencias (sensibilidad a 10 y 20 km). *T. cacao*: 1 registro por celda de 2.5′ → 2 416 (criterio propio). Background con sesgo de muestreo (densidad del cacao) como sensibilidad |
| Presencias por M | M1: 30 (Tabasco fuera); M2: 31; Mtc: 2 409 de 2 416 |

### Datos ambientales (predictores)
| Elemento | Contenido |
|---|---|
| Variables | 19 variables bioclimáticas de WorldClim 2.1 (Fick & Hijmans 2017), 1970-2000, 2.5′. Excluidas bio8, bio9, bio18, bio19 (Escobar et al. 2014; Booth 2022) y la elevación (criterio propio) |
| Selección | Pearson |r| ≤ 0.8 y VIF ≤ 10 (usdm) en las presencias y en el background de cada M. Tres sets: set1 = bio13, bio14, bio1, bio2, bio3; set2 = bio12, bio14, bio6, bio2, bio3; set3 = bio13, bio17, bio6, bio4, bio2 |
| Resolución espacial | 2.5′ |
| Extensión | lon −120 a −30, lat −25 a 25 |
| Datos futuros | CMIP6 de WorldClim 2.1: IPSL-CM6A-LR, MIROC6, MPI-ESM1-2-HR; SSP2-4.5 y SSP5-8.5; 2041-2060 y 2061-2080 (12 escenarios) |
| Incertidumbre ambiental | Desfase entre el clima 1970-2000 y los registros de 2008-2023; precipitación en montaña (CHELSA como alternativa; Karger et al. 2017) |

### Partición de datos
| Elemento | Contenido |
|---|---|
| Datos de calibración y evaluación | Franjas de latitud con igual número de presencias; calibración en las franjas 1 y 3, evaluación en la 2 y la 4 (Ramírez-Gil et al. 2021). Background asignado con los mismos cortes (criterio propio). Sensibilidad: 4 bloques de `ENMeval::get.block` |
| Evaluación independiente | 3 presencias de Brasil, dentro de M1 y fuera de M2 |

### Área de calibración (M)
| Elemento | Contenido |
|---|---|
| M1 (principal) | grinnell (Machado-Stredel et al. 2021): PCA de 10 variables, elipsoide en PC1-3, kernel lognormal con sdlog = 1 píxel de 10′ (criterio propio, elegido por el autor), 25 eventos, 10 réplicas, 4 dispersores, sin barreras. 4.97 millones de km² |
| M2 (comparación) | Ecorregiones RESOLVE 2017 (Dinerstein et al. 2017) con presencias, recortadas a 250 km (criterio propio) |
| *T. cacao* | grinnell con los mismos parámetros: 14.34 millones de km² |
| Background | 10 000 puntos uniformes por M; alternativo con sesgo por densidad de registros de cacao (Phillips et al. 2009; criterio propio) |

## 3. Model (Modelo)

| Elemento | Contenido |
|---|---|
| Supuestos de variables | Respuestas suaves; precipitación como proxy de humedad |
| Algoritmo | maxnet (glmnet) con kuenm2; salida cloglog |
| Complejidad | Features l, q, lq, lp, lqp, lqh; multiplicador de regularización 0.1, 0.25, 0.5, 1, 2, 3, 4; 3 sets → 126 candidatos por M |
| Ajuste | `kuenm2::calibration()` con partición del usuario (`replace_partition`) |
| Selección | Tres pasos (Cobos et al. 2019): pROC p < 0.05 → omisión 5 % ≤ 5 % (si ninguno cumple, tolerancia de kuenm2: mínima + 0.01) → ΔAICc ≤ 2 |
| Seleccionados | *M. roreri* M1: set2 q rm 3 y rm 4 (2-3 parámetros). M2: 5 modelos (set1/set2; l, lq, q; rm 2-4). *T. cacao*: set3 lp rm 0.1 (15 parámetros; con tolerancia ≤ 0.081) |
| Ensamble | Mediana de las predicciones de los modelos seleccionados × 10 réplicas bootstrap (presencias con reemplazo, background fijo; criterio propio, pendiente de revisión del autor) |
| Multicolinealidad | Revisada en presente y futuro (Feng et al. 2019): |r| máx. ≤ 0.80 en todos los escenarios |
| Espacio ambiental (Fase 6) | PCA común con la unión de variables de los sets seleccionados (criterio propio, pendiente de revisión del autor); elipsoides de volumen mínimo al 95 % (ntbox; Osorio-Olvera et al. 2020); Jaccard (Qiao et al. 2017); modelo nulo con 1000 muestras de 31 presencias de cacao, p bilateral = 2(k + 1)/(n + 1) (la versión inicial, de 100 muestras, se reemplazó en la auditoría del 2026-12-06) |

## 4. Assessment (Evaluación)

| Elemento | Contenido |
|---|---|
| Métricas | pROC (AUC ratio, p), omisión al 5 % y al 10 %, AICc, AUC de calibración y de evaluación, AUCdiff, Boyce continuo, TSS; matriz de confusión con el umbral de 5 %: VP, FN, FP y VN sobre el background, sensibilidad, especificidad y F1 |
| Resultados (*M. roreri* M1) | pROC ratio 1.15; omisión 5 % = 0; AUC eval 0.53-0.56; Boyce 0.55-0.56; TSS 0.09; sensibilidad 1.00; especificidad (bg) 0.09 |
| Resultados (*T. cacao*) | pROC ratio 1.07; omisión 5 % = 0.081; AUC eval 0.59; Boyce 0.97; TSS 0.05; sensibilidad 0.93; especificidad (bg) 0.12 |
| Evaluación independiente | Los 3 puntos de Brasil se predicen presentes con todos los seleccionados (evidencia débil por la baja especificidad) |
| Plausibilidad | Curvas de respuesta (bio14 negativa, bio3 positiva); sensibilidad al background con sesgo (bio14 no es robusta, bio3 sí); modelo nulo frente al cacao |
| Sensibilidades | Adelgazamiento (5/10/20 km: mismos modelos), partición (franjas frente a bloques), background (uniforme frente a con sesgo), M (M1 frente a M2), presencia sobre *T. bicolor* (Fase 6) |

## 5. Prediction (Predicción)

| Elemento | Contenido |
|---|---|
| Extensión | Neotrópico completo, lon −120 a −30, lat −25 a 25; 761 583 celdas (criterio propio, pendiente de revisión del autor) |
| Escenarios | Presente y 12 escenarios CMIP6 (3 GCM × 2 SSP × 2 periodos); los mapas resumen (mapa de consenso) usan la mediana celda a celda de los 3 GCM; los cambios de área se reportan sobre ese mapa, con el rango por GCM |
| Umbral | 5 % de omisión de las presencias sobre la mediana del presente (Ramírez-Gil & Peterson 2019): *M. roreri* M1 0.335; M2 0.506; *T. cacao* 0.287. Es optimista: se calcula con las mismas presencias de calibración |
| Extrapolación | Sin clamping en la proyección principal; sensibilidad de M1 con clamping (rango de presencias + background), que deja el cambio de área casi igual (≤ 0.1 punto porcentual). Con background con sesgo + clamping, el área también aumenta (por GCM, +0.8 % a +5.7 %). MOP (Owens et al. 2013; paquete mop 0.1.5) con referencia en el background de M1, distancia al 1 % más cercano y extrapolación estricta. Calculado para *M. roreri* en M1 y en M2 (13 escenarios cada una), y para *T. cacao* en Mtc (13 escenarios cada una), con referencia en el background de su propia M |
| Incertidumbre | IQR de las réplicas; dispersión entre GCM (tabla por GCM); comparación M1 frente a M2 |
| Mapa de riesgo | Suma de binarios (adaptado de Ramírez-Gil et al. 2021, Fig. 4; criterio propio, categorías definidas por el autor el 2026-12-06). Presente: 0 sin hospedero, 1 riesgo bajo, 2 riesgo actual. Futuro: 0 sin hospedero, 1 riesgo bajo, 2 riesgo persistente, 3 riesgo nuevo, 4 riesgo en retroceso. Áreas totales y en Colombia (GADM). Mapa continuo complementario: mínimo y producto de las idoneidades (criterio propio, pendiente de revisión del autor) |
| Resultados | La dirección del cambio futuro de *M. roreri* no es robusta: depende de M y del background; lo más consistente es un leve aumento del cacao. *M. roreri* M1 (background uniforme): 11.70 millones de km² presente; −8.0 % a −22.4 % (mapa de consenso; por GCM −2.1 % a −37.4 %); sin extrapolación −8.7 % a −6.8 %; igual con clamping. M1 con background con sesgo: 14.42 millones de km²; +3.5 % a +5.8 % (por GCM +0.8 % a +6.7 %), por la respuesta lineal positiva a la temperatura (bio1 o bio6). M2: 9.19 millones de km²; +7.4 % a +16.3 %, sobre todo en extrapolación. *T. cacao*: 10.13 millones de km²; +4.6 % a +11.0 % (con MIROC6, −1.3 % a +2.4 %). Riesgo actual: 7.85 millones de km² (49.5 %; 89 % de Colombia). Futuro (M1, background uniforme): riesgo nuevo 0.8-1.3 % (Colombia 0.4-1.8 %); riesgo en retroceso 4.2-14.7 % (Colombia 6.0-17.4 %), no robusto al background |
| Limitaciones | Discriminación baja; n pequeño; la dirección del cambio de *M. roreri* depende de M y del background (y en el escenario extremo la mayor parte de la pérdida de M1 y del aumento de M2 está en extrapolación); umbral del 5 % optimista (mismas presencias de calibración); decisiones tomadas después de ver resultados (categorías de riesgo, tolerancia de omisión en *T. cacao* y M2, mapa continuo con el mínimo, unión de variables en la Fase 6, uso del MOP para comparar M1 y M2; ver RESUMEN); modelo del cacao seleccionado con tolerancia de omisión y complejo (15 parámetros); dependencia de M1 del kernel; ausencia de humedad relativa; el riesgo es idoneidad climática conjunta, no incidencia; sin otros hospederos |
