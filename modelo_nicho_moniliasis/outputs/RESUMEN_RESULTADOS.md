# Resumen de resultados — Modelo de nicho ecológico de *Moniliophthora roreri*

Borrador generado el 2026-12-06 a partir de `CLAUDE.md` (bitácora de decisiones) y de las salidas en `outputs/`. Es para el artículo y para la exposición del 10 de diciembre de 2026. Las decisiones marcadas como **criterio propio** no tienen respaldo directo en la literatura; las marcadas **pendiente de revisión del autor** se tomaron sin el autor el 2026-12-06.

Metodología de referencia: Ramírez-Gil, Morales-Osorio & Peterson 2021 (*Phytopathol. Mediterr.* 60(3):521-534) y Ramírez-Gil & Peterson 2019 (*J. Plant Prot. Res.* 59(2):214-228). Las referencias completas están en `outputs/referencias.md`.

## Mensajes principales
1. *M. roreri* tiene un nicho climático **amplio y poco discriminante** (AUC de evaluación 0.53-0.56, TSS ~0.09, especificidad sobre el background ~0.09). Se describe mejor como un patógeno que ocupa casi todo el clima donde hay cacao que como uno con un nicho estrecho propio.
2. Aun así, ocupa una **parte no aleatoria del nicho del cacao**: la más isotermal (bio3), menos estacional (bio4) y sin los meses extremadamente lluviosos (bio13). Esto lo indican tanto el modelo nulo (Fase 6) como la prueba con background con sesgo (Fase 4). La respuesta a la precipitación del mes más seco (bio14) **no es robusta**.
3. El nicho del patógeno queda **casi dentro del nicho del hospedero**: 89 % de su elipsoide y todas sus presencias. Su volumen es ~38 % del del cacao (Jaccard 0.33).
4. **Futuro**: **la dirección del cambio futuro de *M. roreri* no es robusta: depende de M y del background.**
   - Con M1 y background uniforme, el área idónea se reduce en los 12 escenarios (mapa de consenso −8.0 % a −22.4 %; por GCM −2.1 % a −37.4 %). La reducción se mantiene con clamping y en las celdas sin extrapolación (−8.7 % a −6.8 %).
   - Con el background con sesgo, que no selecciona bio14, el área **aumenta** en los 12 escenarios (consenso +3.5 % a +5.8 %; por GCM +0.8 % a +6.7 %), también sin extrapolación (+3.2 % a +5.8 %).
   - Con M2 también aumenta (+7.4 % a +16.3 %), pero sobre todo en extrapolación.
   - **Lo más consistente es un leve aumento del cacao** (consenso +4.6 % a +11.0 %), con una salvedad: con MIROC6, el cacao cambia entre −1.3 % y +2.4 %.
5. **Riesgo**: hoy ~50 % del Neotrópico y ~89 % de Colombia tienen hospedero y clima aptos a la vez (idoneidad climática conjunta, inflada por la baja especificidad). En el futuro, con el modelo principal (M1, background uniforme), el riesgo en retroceso (patógeno apto hoy pero no en el futuro) supera al riesgo nuevo: 4.2-14.7 % frente a 0.8-1.3 % del Neotrópico; en Colombia, 6.0-17.4 % frente a 0.4-1.8 %. Este balance hereda la falta de robustez del punto 4: con el background con sesgo, el patógeno ganaría área en lugar de perderla.

## Fase 1 — Presencias
- GBIF (DOI 10.15468/dl.syjh86; 148 registros) + literatura (Cárdenas Pardo et al. 2017). **Criterio de presencia**: solo registros asociados a *Theobroma* o *Herrania*. Se excluye el ADN ambiental (3 registros de metagenomas).
- Limpieza con CoordinateCleaner (Zizka et al. 2019), incertidumbre ≤ 5 km, mar (GADM + 2 km; criterio propio) y altitud > 2000 m sobre el DEM (rango del cacao; Núñez-Rodríguez et al. 2020; el margen de 2000 m es criterio propio). **49 registros limpios.**
- Adelgazamiento con spThin a 5 km: **31 presencias** (principal); 10 km: 28 y 20 km: 27 (sensibilidad; Pearson et al. 2007; Lamboley & Fourcade 2024). La distancia de 5 km es decisión del director.
- Una presencia es sobre *T. bicolor* (Loreto, Perú); se conserva y se evalúa su efecto en la Fase 6. El tercer modelo (patógeno sobre otros hospederos) se excluye: solo hay 1 localidad a 5 km.
- Evaluación independiente: 3 registros de Brasil (2021-2023), no usados para calibrar.
- *T. cacao*: GBIF (DOI 10.15468/dl.skvdtj; 10 048 registros) → 6 032 limpios → **2 416** (1 por celda de 2.5′; criterio propio, porque spThin no cabe en memoria). De ellos, 2 412 tienen valores climáticos (4 caen en celdas sin datos de WorldClim); ese es el n de la Fase 6.
- Hay 11 registros de cacao en islas oceánicas: 10 en Galápagos (Santa Cruz y San Cristóbal) y 1 en la Isla del Coco. Quedan dentro de la M del cacao, que por eso incluye unos 24 000 km² de Galápagos. **Se conservan y no se repite el modelo (decisión del autor, 2026-12-07).**
- Figura: `figs/finales/fig1_presencias.png`. Tablas: `tables/bitacora_limpieza.csv`, `bitacora_limpieza_tcacao.csv`.

## Fase 2 — Variables
- WorldClim 2.1 (Fick & Hijmans 2017), 2.5′, 1970-2000. CMIP6: IPSL-CM6A-LR, MIROC6 y MPI-ESM1-2-HR; SSP2-4.5 y SSP5-8.5; 2041-2060 y 2061-2080 (12 escenarios).
- Se excluyen bio8, bio9, bio18 y bio19 (Escobar et al. 2014; Booth 2022) y la elevación (criterio propio). Se prioriza la precipitación como proxy de humedad (Ortega Andrade et al. 2017; Jiménez et al. 2022).
- Tres sets (|r| ≤ 0.8 y VIF ≤ 10 en las presencias y en el background):
  - set1 = bio13, bio14, bio1, bio2, bio3;
  - set2 = bio12, bio14, bio6, bio2, bio3;
  - set3 = bio13, bio17, bio6, bio4, bio2.
- Tabla: `tables/sets_variables.csv`.

## Fase 3 — Área M
- **M1 (principal)**: simulación de dispersión con grinnell (Machado-Stredel et al. 2021); kernel lognormal con sdlog = 1 píxel de 10′ (criterio propio, elegido por el autor). Resultado: **4.97 millones de km²**, 30 de 31 presencias (Tabasco queda fuera). Sensibilidad: con sdlog 1.5 son 10.7 y con 2.0, 13.1 millones de km².
- **M2 (comparación)**: ecorregiones RESOLVE (Dinerstein et al. 2017) con presencias, recortadas a buffers de 250 km (radio: criterio propio).
- *T. cacao*: grinnell con los mismos parámetros, **14.34 millones de km²**.
- Background: 10 000 puntos uniformes por M. Background con sesgo (densidad de registros de cacao; Phillips et al. 2009; aplicarlo así es criterio propio) como sensibilidad.
- Figura: `figs/finales/fig2_areas_M.png`.

## Fase 4 — Calibración y selección
- maxnet con kuenm2 (Cobos et al. 2019): features l, q, lq, lp, lqp, lqh; rm 0.1-4; 3 sets; 126 candidatos por M. Selección: pROC p < 0.05 → omisión 5 % ≤ 5 % → ΔAICc ≤ 2.
- **Partición principal: franjas de latitud** (calibración en las franjas 1 y 3, evaluación en la 2 y la 4; Ramírez-Gil et al. 2021). Bloques (`get.block`) como sensibilidad. Las reglas se fijaron antes de ver resultados.
- Umbral: 5 % de omisión (Ramírez-Gil & Peterson 2019).

| Especie / M | Pasan pROC | Pasan omisión | Seleccionados | Modelo(s) | AUC eval | TSS | Especif. (bg) |
|---|---|---|---|---|---|---|---|
| *M. roreri* M1 | 109/126 | 34 | 2 | set2 q rm 3 y 4 (2-3 parám.) | 0.53-0.56 | 0.09 | 0.09 |
| *M. roreri* M2 | 104/126 | 18 | 5 | set1/set2, l/lq/q, rm 2-4 | 0.50-0.52 | 0.10-0.11 | 0.16-0.17 |
| *T. cacao* Mtc | 126/126 | 28 (tolerancia ≤ 0.081) | 1 | set3 lp rm 0.1 (15 parám.) | 0.59 | 0.05 | 0.12 |

- **Respuesta de *M. roreri* (M1)**: solo términos cuadráticos de bio14 (negativo) y bio3 (positivo). La idoneidad baja con la precipitación del mes más seco y sube con la isotermalidad (`figs/finales/fig3_curvas_respuesta.png`).
- **Sensibilidades**:
  - **Adelgazamiento** (10 y 20 km): se seleccionan los mismos modelos, así que es robusto.
  - **Background con sesgo**: se seleccionan set1/set3 lineales. **bio14 desaparece, bio3 se mantiene** y aparece bio13 con efecto negativo (`figs/finales/figS_curvas_respuesta_bgsesgo.png`). Los tres modelos son lineales (4 parámetros) y todos tienen un término de temperatura positivo: bio1 en set1 y bio6 en set3. Por eso proyectan aumento con el calentamiento (Fase 5, "Auditoría").
  - **Bloques**: 10 seleccionados, menos regularizados (rm 0.1-2). Con franjas, el criterio de 0 omisiones favorece los modelos más simples.
- **Brasil**: los 3 puntos se predicen presentes con todos los seleccionados. Es evidencia débil por la baja especificidad.
- Tablas: `tables/calibracion_*`, `seleccionados_*`, `evaluacion_independiente_*`, `sensibilidad_thin_*`, `coeficientes_seleccionados_*`.

## Fase 5 — Modelo final y proyecciones
- 10 réplicas bootstrap por modelo seleccionado (presencias con reemplazo, background fijo; criterio propio, pendiente de revisión del autor). Mapa = mediana de las réplicas y los modelos; incertidumbre = IQR.
- Proyección sin clamping a todo el Neotrópico (−120 a −30, −25 a 25). Que el área de proyección sea todo el Neotrópico es criterio propio, pendiente de revisión del autor. MOP (Owens et al. 2013) con referencia en el background de M1.

| Especie / M | Umbral | Área idónea presente (millones de km²) | SSP2-4.5 2041-60 | SSP2-4.5 2061-80 | SSP5-8.5 2041-60 | SSP5-8.5 2061-80 |
|---|---|---|---|---|---|---|
| *M. roreri* M1 | 0.335 | 11.70 | −8.0 % (−14.8 a −3.7) | −8.1 % (−20.1 a −2.1) | −12.4 % (−22.0 a −3.7) | −22.4 % (−37.4 a −7.6) |
| *M. roreri* M1, background con sesgo (sensibilidad) | 0.264 | 14.42 | +3.5 % (+0.8 a +4.2) | +4.0 % (+2.1 a +5.2) | +4.4 % (+2.2 a +5.3) | +5.8 % (+3.8 a +6.7) |
| *M. roreri* M2 | 0.506 | 9.19 | +7.4 % (+6.2 a +9.8) | +10.6 % (+9.4 a +14.3) | +9.9 % (+8.4 a +14.5) | +16.3 % (+12.6 a +22.3) |
| *T. cacao* | 0.287 | 10.13 | +4.6 % (−1.3 a +8.3) | +7.5 % (−0.9 a +10.9) | +6.4 % (−0.6 a +11.0) | +11.0 % (+2.4 a +17.8) |

Cambio = cambio del área idónea del **mapa de consenso**, es decir, la mediana celda a celda de la idoneidad de los 3 GCM binarizada con el umbral del presente. Es el mismo mapa que usan el riesgo y el cruce con el MOP. Entre paréntesis va el rango de los 3 GCM. Por GCM, IPSL es el más extremo (M1: hasta −37 %) y MIROC6 el más moderado; con MIROC6 el cacao casi no cambia.

Versiones anteriores de este resumen daban la **mediana de los 3 cambios por GCM**:
- M1: −6.5 %, −7.9 %, −13.2 % y −21.5 %;
- M2: +7.7 %, +9.7 %, +8.9 % y +15.9 %;
- cacao: +5.2 %, +8.1 %, +6.7 % y +9.7 %.

Las dos cifras no coinciden porque la mediana de los mapas no es el mapa de la mediana. Tabla: `tables/cambio_area_ensamble.csv` (`scripts/05b_cambio_ensamble.R`).

- **MOP (M1)**: extrapolación estricta de 1.3 millones de km² en el presente (desierto costero peruano y chileno, norte de México, sur de Brasil). En el futuro va de 2.1 a 9.0 millones de km²; el máximo es IPSL SSP5-8.5 2061-2080, con gran parte de la Amazonía y del centro de Brasil con 1 variable fuera de rango. Las zonas idóneas en extrapolación se interpretan con cautela (`figs/finales/fig6_MOP_mroreri.png`).
- **Auditoría de la reducción de *M. roreri* (M1; 2026-12-06/07)**:
  - **Cruce con el MOP** (`scripts/07c_extrapolacion_M1.R`): en las celdas sin extrapolación ni en el presente ni en el futuro (criterio: extrapolación en ≥ 1 GCM), el área idónea se reduce −8.7 % a −6.8 %. La reducción existe sin extrapolación, pero en SSP5-8.5 2061-2080 se queda en −8.6 % en lugar de −22.4 %. En ese escenario, el 78 % de la pérdida y el 82 % del riesgo en retroceso caen en extrapolación, y las celdas sin extrapolación son solo el 40 % del área. Por GCM, el cambio es negativo en todos (−24.0 % a −2.3 %).
  - **Clamping** (cada variable recortada al rango de presencias + background): sí se aplicó. La mediana cambia hasta 0.14 en las celdas extrapoladas (diferencia absoluta media 0.015-0.035), pero casi solo en celdas por debajo del umbral. En SSP5-8.5 2061-2080 cruzan el umbral 56-524 celdas por GCM, frente a 57 967-150 996 celdas aptas en extrapolación. El área cambia como mucho 0.1 punto porcentual: la reducción no se debe a la extrapolación de las curvas fuera de rango.
  - **Background con sesgo** (modelos seleccionados con ese background, sin bio14): el área **aumenta** en los 12 escenarios (tabla de arriba). El modelo da como idóneos 14.42 millones de km² en el presente (91 % del Neotrópico), así que discrimina todavía menos. También aumenta en las celdas sin extrapolación (+3.2 % a +5.8 %).
    - El aumento viene de la temperatura: si en el futuro solo cambia bio1 (set1) o bio6 (set3), el área sube +2.6 % a +6.9 %.
    - La caída de bio3 (menor isotermalidad) lo compensa en parte: si solo cambia bio3, el área baja −0.1 % a −8.6 %.
    - Tablas: `tables/contribucion_variables_bgsesgo_area.csv` y `_link.csv` (`scripts/05c_contribucion_bgsesgo.R`).
  - **Background con sesgo + clamping**: el área también aumenta en los 12 escenarios (por GCM, +0.8 % a +5.7 %; consenso +3.3 % a +5.4 %). El clamping modera un poco el aumento, pero no cambia la dirección.
  - **Conclusión**: la reducción con M1 es robusta al clamping y a la extrapolación (aunque menor sin extrapolación), pero **no al background**. La dirección del cambio depende de qué variables entran al modelo (bio14 y bio3 cuadráticas frente a temperatura lineal), y las dos opciones de contraste son defendibles.
- Colinealidad futura (Feng et al. 2019): estable (set2 |r| ≤ 0.80; set3 ≤ 0.71).
- Figuras: `figs/finales/fig4_idoneidad_mroreri.png`, `fig5_idoneidad_tcacao.png` (futuros = mapa de consenso; puntos grises = extrapolación estricta en ≥ 1 GCM) y `figS_cambio_area_background.png`. Tablas: `tables/proyecciones_*.csv`, `colinealidad_futuro_*.csv`.

## Fase 6 — Espacio ambiental (dualidad de Hutchinson)
- Una PCA estandarizada sobre el fondo común (background de M1 + background de Mtc) con la **unión** de los sets seleccionados (bio12, bio14, bio6, bio2, bio3, bio13, bio17, bio4). Solo bio6 y bio2 eran comunes. Usar la unión es criterio propio, pendiente de revisión del autor. PC1-3 explican 85.5 % de la varianza.
- Elipsoides de volumen mínimo al 95 % (ntbox; Osorio-Olvera et al. 2020) y Jaccard por Monte Carlo (Qiao et al. 2017):

| Análisis | Vol. *M. roreri* / *T. cacao* | Jaccard | Elipsoide de *M. roreri* dentro del de *T. cacao* | Presencias de *M. roreri* dentro |
|---|---|---|---|---|
| Todas (31) | 0.38 | 0.33 | 89 % | 100 % |
| Sin *T. bicolor* (30) | 0.40 | 0.34 | 88 % | 100 % |

- **Modelo nulo** (1000 muestras al azar de 31 presencias de cacao; p bilateral = 2(k + 1)/(n + 1), con k = réplicas al menos tan extremas en el lado más extremo; el p mínimo posible es 0.002). La media de *M. roreri* difiere en:
  - bio3, más isotermal: bio3 (p = 0.002); sin *T. bicolor*, bio3 sin T. bicolor (p = 0.002);
  - bio4, menos estacional: bio4 (p = 0.006); bio4 sin T. bicolor (p = 0.010);
  - bio2, mayor rango diurno: bio2 (p = 0.016); bio2 sin T. bicolor (p = 0.026);
  - bio13, menos lluvia en el mes más húmedo: bio13 (p = 0.022); bio13 sin T. bicolor (p = 0.018).

  No difiere en bio14: bio14 (p = 0.725); bio14 sin T. bicolor (p = 0.937). Tampoco difiere en bio17, bio12 ni bio6. Las cuatro diferencias se mantienen sin *T. bicolor*. Solo bio3 y bio4 tienen p ≤ 0.01; bio2 y bio13 quedan alrededor de 0.02.

  **Desviaciones estándar** (Fig. 8): en las 8 variables, la DE de *M. roreri* es menor que la media de las DE nulas, es decir, ocupa un rango más estrecho que una muestra al azar del cacao. La diferencia solo es significativa en:
  - bio13: 77 frente a 113 mm; p = 0.038 (sin *T. bicolor*, p = 0.018);
  - bio3, en el límite: 7.2 frente a 9.1; p = 0.050 (sin *T. bicolor*, p = 0.080).

  En las demás, p = 0.09-0.54. La DE menor en todas las variables es coherente con un nicho más estrecho (elipsoide de ~38 % del volumen), pero individualmente casi nunca es significativa con 31 presencias.
- **Corrección (auditoría, 2026-12-06)**: con 100 réplicas y el cálculo anterior (sin + 1), el p de bio2 sin *T. bicolor* salió 0.06 y se concluyó que "bio2 deja de ser significativa". Con 1000 réplicas es 0.026: aquella conclusión era ruido de Monte Carlo. Además, "0 de 100 réplicas" no permitía afirmar p ≤ 0.01 en una prueba bilateral (el mínimo con 100 réplicas es 2/101 ≈ 0.02).
- Lectura conjunta con la prueba de bio14: el patógeno ocupa un subconjunto no aleatorio del nicho del hospedero. bio14 no lo distingue del hospedero.
- Figuras: `figs/finales/fig7_elipsoides_3d.png`, `fig8_modelo_nulo.png`. Tablas: `tables/elipsoides_jaccard.csv`, `modelo_nulo_1000.csv` (reemplaza a `modelo_nulo.csv`, de 100 réplicas), `pca_cargas_fase6.csv`.

## Fase 7 — Mapa de riesgo
- Suma de binarios (umbral 5 %), adaptada de Ramírez-Gil et al. 2021 (Fig. 4); criterio propio, decisión del autor (2026-12-06). El hospedero es siempre el del escenario. Futuros: mediana de los 3 GCM, binarizada con el umbral del presente.
  - Presente: 0 = sin hospedero; 1 = riesgo bajo (cacao apto, patógeno no); 2 = riesgo actual (ambos aptos).
  - Futuro: 0 = sin hospedero; 1 = riesgo bajo (patógeno no apto ni hoy ni en el futuro); 2 = **riesgo persistente** (patógeno apto hoy y en el futuro); 3 = **riesgo nuevo** (apto solo en el futuro); 4 = **riesgo en retroceso** (apto hoy, no en el futuro).

Área por categoría: millones de km² y % del Neotrópico; en Colombia, miles de km² y % del país.

| Escenario | Sin hospedero | Riesgo bajo | Actual / persistente | Nuevo | En retroceso |
|---|---|---|---|---|---|
| Presente | 5.72 (36.1 %) | 2.28 (14.4 %) | 7.85 (49.5 %) | — | — |
| SSP2-4.5 2041-2060 | 5.26 (33.1 %) | 2.34 (14.8 %) | 7.47 (47.1 %) | 0.13 (0.8 %) | 0.66 (4.2 %) |
| SSP5-8.5 2041-2060 | 5.07 (32.0 %) | 2.42 (15.3 %) | 6.97 (44.0 %) | 0.16 (1.0 %) | 1.23 (7.8 %) |
| SSP2-4.5 2061-2080 | 4.96 (31.3 %) | 2.45 (15.5 %) | 7.49 (47.2 %) | 0.13 (0.8 %) | 0.83 (5.2 %) |
| SSP5-8.5 2061-2080 | 4.61 (29.1 %) | 2.51 (15.9 %) | 6.20 (39.1 %) | 0.21 (1.3 %) | 2.33 (14.7 %) |
| **Colombia** | | | | | |
| Presente | 61 (5.3 %) | 62 (5.3 %) | 1 038 (89.4 %) | — | — |
| SSP2-4.5 2041-2060 | 69 (6.0 %) | 53 (4.6 %) | 964 (83.0 %) | 5 (0.4 %) | 70 (6.0 %) |
| SSP5-8.5 2041-2060 | 82 (7.0 %) | 44 (3.8 %) | 926 (79.8 %) | 14 (1.2 %) | 96 (8.2 %) |
| SSP2-4.5 2061-2080 | 69 (6.0 %) | 52 (4.5 %) | 961 (82.7 %) | 6 (0.5 %) | 74 (6.3 %) |
| SSP5-8.5 2061-2080 | 86 (7.4 %) | 36 (3.1 %) | 817 (70.4 %) | 21 (1.8 %) | 202 (17.4 %) |

- El riesgo nuevo es pequeño y se concentra en Centroamérica y Yucatán, el piedemonte andino y el oriente de Brasil. El riesgo en retroceso es mayor y crece con el forzamiento: en la Amazonía central y el sur de la Amazonía (Bolivia, Mato Grosso), con manchas en el oriente de Colombia. En el escenario más extremo (SSP5-8.5 2061-2080) es 11 veces el riesgo nuevo en el Neotrópico y 10 veces en Colombia.
- El riesgo persistente baja respecto al actual (Colombia: de 89.4 % a 70.4-83.0 %), coherente con la reducción del área idónea del patógeno con M1. Las categorías futuras dependen del modelo principal de M1 (background uniforme). Con el background con sesgo, el patógeno ganaría área (Fase 5, "Auditoría"), así que el predominio del retroceso sobre el riesgo nuevo **no es robusto**. Además, en SSP5-8.5 2061-2080 el 82 % del retroceso está en extrapolación.
- **Mapa continuo de idoneidad conjunta** (presente; criterio propio, pendiente de revisión del autor): el mínimo de las idoneidades cloglog de *M. roreri* (M1) y *T. cacao* (principal) y su producto (alternativa). Con el mínimo, el 81.7 % del Neotrópico queda por debajo de 0.5 y solo el 0.3 % llega a ≥ 0.75. En Colombia, el 66.5 % queda por debajo de 0.5 y el 3.2 % llega a ≥ 0.75. Según la figura, las zonas de mayor idoneidad conjunta son los Andes colombianos (vertientes, valles interandinos y piedemontes), Panamá y Costa Rica, y el sur de Venezuela y el norte de la Amazonía. La costa pacífica de Colombia tiene idoneidad conjunta baja.
- Figuras: `figs/finales/fig9_riesgo.png` (categórico) y `fig10_riesgo_continuo.png` (continuo). Tablas: `tables/riesgo_areas.csv`, `riesgo_continuo_areas.csv`.

## Limitaciones
1. **Discriminación baja** del modelo de *M. roreri* en las tres particiones, que es una propiedad de los datos y no de la partición. Puede reflejar un nicho amplio o la falta de un nicho climático propio del patógeno, distinto del del hospedero (Nair, Nakazawa & Peterson 2024). La especificidad baja infla el riesgo.
2. **n pequeño** (31 presencias; 15-16 de evaluación). En la partición por franjas el paso de omisión equivale a 0 presencias omitidas, así que es muy discreto.
3. **La dirección del cambio futuro de *M. roreri* depende de M y del background**: con M1 y background uniforme el área idónea se reduce; con background con sesgo (Fase 5, "Auditoría") y con M2, aumenta. El MOP de M2 muestra que gran parte del área idónea futura de M2 está en extrapolación (0.9-8.9 millones de km²; con IPSL SSP5-8.5 2061-2080, 8.9 de 10.65), frente a 0.3-3.2 en M1. **El aumento en M2 cae casi todo en extrapolación**: depende de proyectar a climas fuera del rango de calibración. El mismo criterio aplicado a M1 muestra que la mayor parte de su pérdida en SSP5-8.5 2061-2080 también está en extrapolación (78 %). Por tanto, el MOP no basta para preferir la dirección de M1, aunque M1 sigue siendo la M principal. Cacao: área idónea en extrapolación de 0.06 a 5.0 millones de km² (el máximo con IPSL SSP5-8.5 2061-2080).
4. La M1 depende del kernel elegido (5.0 a 13.1 millones de km²). La dispersión humana no sigue un kernel de difusión.
5. Desfase temporal: clima 1970-2000 frente a registros de 2008-2023. WorldClim no tiene humedad relativa. CHELSA podría representar mejor la precipitación en los Andes (Karger et al. 2017).
6. Background con sesgo: cambia los sets seleccionados (sensibilidad del modelo al contraste elegido) y **invierte la dirección del cambio futuro** (+0.8 % a +6.7 % por GCM, frente a −2.1 % a −37.4 % con background uniforme).
7. **El riesgo actual (89 % de Colombia) está inflado** por la baja especificidad del modelo de *M. roreri* (~0.09 sobre el background): casi todo el clima apto para el cacao resulta apto también para el patógeno. Por eso el mapa se presenta como **idoneidad climática conjunta, no como presencia de la enfermedad**, y siempre junto al mapa continuo (`fig10_riesgo_continuo.png`), que muestra que la mayor parte de esa área tiene idoneidad conjunta intermedia (Colombia: 66.5 % < 0.5). No incluye otros hospederos (1 sola localidad) ni factores de manejo.
8. **El modelo del cacao es débil**: se seleccionó con tolerancia de omisión (≤ 0.081, porque ninguno cumplía el 5 %), es complejo (set3 lp rm 0.1, 15 parámetros) y discrimina poco (AUC de evaluación 0.59, TSS 0.05). Esto afecta al componente del hospedero en el mapa de riesgo y a la comparación de cambios futuros entre las dos especies.
9. **El umbral del 5 % es optimista**: se calcula con las mismas presencias de calibración sobre las que se ajustó el modelo, de modo que la omisión real en presencias nuevas probablemente es mayor que 5 %.
10. Las decisiones marcadas como "pendiente de revisión del autor" (bootstrap, área de proyección, unión de variables en la Fase 6 y mapa continuo de idoneidad conjunta) esperan su revisión. Las categorías del riesgo futuro las definió el autor el 2026-12-06.

## Decisiones tomadas después de ver resultados
Para transparencia (auditoría del 2026-12-06). Ninguna se tomó para obtener un resultado concreto, pero todas se tomaron conociendo resultados previos:
1. **Categorías del riesgo futuro.** Se redefinieron (persistente, nuevo, en retroceso) después de ver que el código 2 original incluía celdas donde el patógeno deja de ser apto (8-27 %). Decisión del autor, 2026-12-06.
2. **Tolerancia de omisión en *T. cacao* (≤ 0.081) y en *M. roreri* M2.** Se aplicó la regla de kuenm2 (omisión mínima + 0.01) cuando ningún candidato cumplía el 5 %. No hay registro de que esta regla estuviera fijada antes de ver que ninguno cumplía.
3. **Mapa continuo con el mínimo de las idoneidades.** El mínimo se eligió como principal antes de correrlo, pero el mapa se hizo después de ver el 89 % de Colombia en riesgo actual, con el objetivo explícito de matizarlo.
4. **Unión de variables en la Fase 6.** Se usó después de ver que solo bio6 y bio2 eran comunes a los modelos de las dos especies (la regla "unión si hay menos de 3 comunes" se escribió conociendo ya los sets seleccionados de las dos especies, aunque antes de ver los elipsoides y el modelo nulo).
5. **Uso del MOP para comparar M1 y M2.** M1 era la M principal desde antes, pero el argumento de que el aumento con M2 se debe a extrapolación se construyó después de ver que M1 y M2 daban direcciones opuestas. La auditoría aplicó luego el mismo criterio a M1 (ver Fase 5, "Auditoría").

## Para discutir
- **Hallazgo central**: la dirección del cambio futuro de *M. roreri* no es robusta, porque depende de M y del background.
  - Con M1 y background uniforme, el área idónea se reduce (consenso −8.0 % a −22.4 %). Es robusto al clamping y se mantiene sin extrapolación (−8.7 % a −6.8 %).
  - Con el background con sesgo aumenta (+3.5 % a +5.8 %; +3.2 % a +5.8 % sin extrapolación), y con M2 también aumenta (+7.4 % a +16.3 %).
  - Las dos respuestas se explican por variables distintas: bio14 y bio3 cuadráticas con background uniforme, frente a temperatura lineal (bio1 o bio6) con sesgo. Ni bio14 ni la respuesta a la temperatura son robustas entre backgrounds.
  - Lo más consistente es un leve aumento del cacao (consenso +4.6 % a +11.0 %; con MIROC6, −1.3 % a +2.4 %).
  - No se puede afirmar que el clima futuro sea menos (ni más) favorable para el patógeno.
- El MOP muestra que el aumento con M2 se debe sobre todo a extrapolación (hasta 8.9 de 10.65 millones de km² idóneos fuera del rango de calibración). Pero la pérdida de M1 en el escenario extremo también está mayormente en extrapolación (78 %), así que el MOP no decide entre las dos direcciones.
- Lo robusto entre análisis es el nicho presente: el patógeno ocupa un subconjunto más isotermal (bio3) del nicho del cacao (modelo nulo, background uniforme y con sesgo).
- A diferencia de *P. cinnamomi* en Ramírez-Gil et al. 2021, que se distribuye al azar dentro del nicho del aguacate, *M. roreri* ocupa un **subconjunto no aleatorio** del nicho del cacao: más isotermal, menos estacional y sin meses extremadamente lluviosos. Además, su nicho es más estrecho que el del hospedero y está contenido en él (89 % del elipsoide; volumen ~38 %).
- El riesgo actual (89 % de Colombia) refleja idoneidad climática conjunta inflada por la baja especificidad; se muestra con el mapa continuo para distinguir zonas de idoneidad alta de las intermedias.
- Ruido eltoniano (Peterson et al. 2011): con un hospedero obligado, el componente biótico sí importa a escala geográfica.
- Comparación con Másmela-Mendoza 2019 (*Agron. Mesoam.*) y Plasencia-Vázquez et al. 2022 (*Terra Latinoam.*).
