# Modelo de nicho ecológico de *Moniliophthora roreri*

Bitácora de decisiones del proyecto (insumo para el reporte ODMAP; Zurell et al. 2020) e instrucciones de trabajo para Claude. Es el único documento del proyecto.

## Instrucciones para Claude
- Responder en español, al grano, sin pasos de verificación innecesarios.
- No generar archivos ni código que no se pidan.
- Al proponer un método, separar lo respaldado en literatura (con cita) de lo que es criterio propio.
- **Forma de trabajo hasta el 10 de diciembre de 2026** (decisión del autor, 2026-12-05; reemplaza "no pasar a la siguiente fase sin confirmación explícita del autor"). El computador debe estar ocupado de día y de noche:
  - Encadenar las tareas sin esperar al autor cuando el paso siguiente no requiera una decisión nueva: aplicar las reglas ya fijadas en este archivo y seguir con la siguiente tarea del orden de prioridad (sección "Alcance y prioridades").
  - Detenerse y esperar al autor **solo** si: (a) una regla da un resultado ambiguo o no se puede aplicar; (b) ningún modelo pasa la selección ni con tolerancia; (c) algo falla dos veces; (d) aparece una decisión de método que no está en este archivo.
  - Mientras una corrida larga ocupa los núcleos, adelantar tareas livianas que no compitan por ellos (descargas, limpieza de datos, código de las fases siguientes, figuras).
  - Avisar siempre el tiempo estimado de las corridas largas.
  - **Memoria** (equipo de 7.8 GB de RAM; decisión del autor, 2026-12-05): 4 procesos paralelos en vez de 6 (`NCORES`, 4 por defecto en `04_calibracion.R`). **Nunca dos tareas pesadas a la vez**: van en cola, una tras otra. Antes de lanzar cada una, revisar la memoria libre; **si hay menos de 2 GB, esperar y avisar al autor**. Alternativa (autor, 2026-12-05, tras reiniciar el equipo): si no hay 2 GB, usar **3 procesos y mínimo 1.5 GB**. La cola nocturna espera hasta 20 min a que se cumpla alguno de los dos mínimos.
  - Commit local al terminar cada tarea (sin push salvo que el autor lo pida) y resumen corto en la sección "Bitácora de avance": qué se hizo, resultados clave y qué sigue.
- Toda decisión nueva se documenta en este archivo (CLAUDE.md), en la sección de su fase.
- Las corridas largas (calibración, descargas) van en segundo plano, avisando el tiempo estimado; no dejar al autor esperando sin noticias.
- Métricas obligatorias en las fases de modelado: ROC parcial, omisión (5 % y 10 %), AICc, Boyce continuo, TSS, AUC; para mapas binarizados, matriz de confusión con FP y FN, sensibilidad, especificidad y F1, indicando el umbral.
- Gráficas: título en negrita, sin texto dentro del área de datos; las aclaraciones van al pie.

## Objetivo y fases
ENM de *M. roreri* en el Neotrópico (énfasis en Colombia), clima actual y futuro (SSP2-4.5 y SSP5-8.5), comparado con el modelo del hospedero *Theobroma cacao*.

Curso de Joaquín Guillermo Ramírez-Gil (profesor). Metodología de referencia: Ramírez-Gil, Morales-Osorio & Peterson 2021, *Phytopathologia Mediterranea* 60(3):521-534, doi:10.36253/phyto-12327; y Ramírez-Gil & Peterson 2019, *J. Plant Prot. Res.* 59(2):214-228.

1. Presencias — **confirmada**
2. Variables ambientales — **confirmada** (reproducida en el equipo nuevo el 2026-12-05 y reconfirmada por el autor; ver Fase 2)
3. Área M — **confirmada**
4. Calibración (kuenm2) — **en curso**: `scripts/04_calibracion.R` modificado el 2026-12-05 (particiones, umbral de 5 %, matriz de confusión por bloque, evaluación independiente, opción `BG_SESGO`). La prueba reducida anterior (`PRUEBA=1`, bloques de `get.block`, umbral de 10 %) **terminó en M1** (12 candidatos, `outputs/tables/calibracion_M1.csv`) y **no tiene salida en M2**. El 2026-12-05 se relanzó por error una prueba reducida antes de la instrucción del autor; se detuvo en M1/set3 sin escribir salidas. La corrida completa no se ha hecho. Siguiente paso: prueba reducida con las tres particiones en M1 y M2, tras la confirmación de la Fase 2 por el autor; **el autor elige la partición**.
5. Modelo final, proyecciones a futuro y MOP — plan documentado (en el plan del 2026-12-05 cubre a *M. roreri* y a *T. cacao*)
6. Espacio ambiental: elipsoides de volumen mínimo (ntbox) y modelo nulo — plan documentado
7. Modelo de *T. cacao*, componente B del BAM y mapa de riesgo — plan documentado
8. Reporte ODMAP

## Alcance y prioridades (decisión del autor, 2026-12-05)
Exposición: **jueves 10 de diciembre de 2026**; el artículo ya está atrasado. **No se recorta nada**: 12 escenarios CMIP6, M de *T. cacao* con grinnell (como para *M. roreri*) y sensibilidad al adelgazamiento.

Orden de prioridad:
1. **Núcleo**
   - *M. roreri*: calibración completa con la partición y el background principales → modelo final → proyecciones a los 12 escenarios + MOP.
   - *T. cacao*: Fases 1 a 5, con M simulada con grinnell.
   - Fase 6: elipsoides, Jaccard, modelo nulo y sensibilidad con y sin la presencia sobre *T. bicolor*.
   - Fase 7: mapa de riesgo.
2. **Sensibilidades** (después del núcleo): la partición no elegida, el background con sesgo y el adelgazamiento a 10 y 20 km.

## Trabajo sin el autor (decisión del autor, 2026-12-06)
Reglas mientras el autor no puede responder (reemplazan las condiciones de parada anteriores durante ese periodo):
- Una tarea pesada a la vez. Si algo se corta por memoria, se reintenta con menos procesos (hasta 1) sin preguntar.
- Si una tarea falla dos veces por otra razón, **no** se detiene el trabajo: se anota como pendiente en la Bitácora de avance (con el error) y se sigue con la siguiente tarea que no dependa de ella.
- Si aparece una decisión de método nueva, se elige la opción más simple y defendible, se anota como **"criterio propio, pendiente de revisión del autor"** y se sigue.
- Commit local al terminar cada tarea, con su entrada en la Bitácora de avance.

Orden de tareas:
1. Terminar el MOP de M1 de *M. roreri* y las tablas de resumen de la Fase 5 (área idónea por escenario, cambio %, colinealidad futura).
2. Proyecciones de M2 (presente y 12 escenarios). MOP de M2 solo si queda tiempo al final.
3. *T. cacao*, Fases 3 a 5: M con grinnell (estimación previa; respaldo ecorregiones + 250 km), background de 10 000 puntos, colinealidad de los 3 sets, calibración completa (franjas, background uniforme, selección en tres pasos), modelo final (mediana de los seleccionados, bootstrap) y proyecciones al presente y a los 12 escenarios. MOP del cacao solo si queda tiempo.
4. Fase 6: instalar ntbox (si no se instala, elipsoides de volumen mínimo con `MASS::cov.mve`, mismo método, y anotarlo); una sola PCA sobre un fondo común a ambas especies con las variables comunes a los modelos seleccionados; elipsoides en los 3 primeros componentes, volumen e índice de Jaccard, figura 3D como la Fig. 3 de Ramírez-Gil et al. 2021; modelo nulo como la Fig. 2 (100 muestras de *T. cacao* del tamaño de *M. roreri*; histogramas por variable común con la media y la DE reales); sensibilidad con y sin la presencia sobre *T. bicolor* (Loreto).
5. Fase 7: mapa de riesgo por suma de mapas binarios (umbral del 5 %), 4 categorías, presente y cada SSP y periodo (mediana de los 3 GCM); tabla de área por categoría, total y en Colombia.
6. Figuras finales (títulos en negrita, aclaraciones al pie) en `outputs/figs/finales/`: presencias, M, curvas de respuesta, idoneidad presente y futura de las dos especies, MOP, elipsoides, modelo nulo y riesgo.
7. `outputs/RESUMEN_RESULTADOS.md`: resumen por fase con números clave, figuras, tablas, decisiones (literatura frente a criterio propio) y limitaciones.
7b. Fase 8: borrador del reporte ODMAP (Zurell et al. 2020) en `outputs/ODMAP.md`, con todas sus secciones llenadas a partir de CLAUDE.md y los resultados; lo no documentado se marca con "[REVISAR]".
7c. `outputs/referencias.md`: todas las referencias citadas en CLAUDE.md y en RESUMEN_RESULTADOS.md (autores, año, título, revista, DOI), verificadas con la información disponible (paquetes de R, DOI en los datos, búsqueda); las no confirmadas se marcan con "[VERIFICAR]".
8. Push a GitHub al terminar (sin `.Renviron` ni `data/env/`).
Opcional si sobra tiempo: MOP de M2 y MOP del cacao.

## Bitácora de avance
Resumen corto por tarea terminada: qué se hizo, resultados clave y qué sigue. Lo más reciente va al final.

- **2026-12-05 — Equipo nuevo y Fase 4 preparada** (commit a5dec0a). R 4.5.3 y paquetes instalados; `renv.lock` completo; Fase 2 reproducida idéntica; script de la Fase 4 con particiones, umbral de 5 %, matriz por bloque, evaluación independiente y `BG_SESGO`; plan de las Fases 5 a 7; tercer modelo excluido (1 localidad). Colinealidad con el background con sesgo: los 3 sets cumplen. **Sigue**: prueba reducida comparativa (en curso), descarga CMIP6 y Fase 1 de *T. cacao*.
- **2026-12-05 — Prueba reducida comparativa (uniforme), limpieza de *T. cacao* y criterios fijados.** Prueba con background uniforme completa: **por la regla del autor, partición principal = franjas** (M1: 9 candidatos cumplen, 6 sin omisión; M2: 6 cumplen, con tolerancia). Criterios de partición, background y mapa de riesgo fijados antes de los resultados. *T. cacao*: 6 032 registros limpios. **Detenido por falta de memoria** (RAM 7.8 GB, ~1 GB libre): prueba con sesgo (solo terminó bloques), descarga CMIP6 (3 de 12 escenarios; se borró un archivo incompleto) y `spThin` de *T. cacao*. **Sigue** (cuando haya memoria): calibración completa de *M. roreri* (franjas, uniforme) → CMIP6 → `spThin` de *T. cacao* → prueba con sesgo (sensibilidad).
- **2026-12-05 19:03 — Calibración completa de *M. roreri* (tarea a de la cola), 14 min con 3 procesos.** M1: 2 seleccionados (set2 q, rm 4 y 3), omisión 0, criterio estricto; M2: 5 seleccionados. Mismos modelos a 10 y 20 km (robusto al adelgazamiento). Discriminación baja (AUC eval ~0.53, TSS ~0.09). Brasil: presente con todos. **Sigue**: tareas b (CMIP6, en curso), c (*T. cacao* por celda) y d (sensibilidad con sesgo); luego Fase 5 de *M. roreri* (modelo final con la mediana de los 2 de M1, bootstrap, proyecciones y MOP).
- **2026-12-05 20:40 — Cola completa (b, c, d, e) y prueba de bio14.** b: 12 escenarios CMIP6 (36 min). c: *T. cacao* 6 032 → **2 416** (1 por celda de 2.5'). d (background con sesgo; falló dos veces por `hinge()` sin cargar, corregido y repetido; 10.5 min): M1 con 3 seleccionados lineales de set1/set3, M2 con 2 de set3. e (bloques; 21 min): M1 con 10 seleccionados menos regularizados (rm 0.1-2). Curvas con background con sesgo: **bio14 desaparece, bio3 se mantiene**, aparece bio13 negativa. **Sigue**: Fase 5 de *M. roreri* (`05_proyecciones.R`).
- **2026-12-05 21:51 → 2026-12-06 03:56 — Fase 5 de *M. roreri* (M1) detenida en el escenario 5 de 13.** El computador entró en suspensión a las 21:51 (registro de energía de Windows, eventos 506/507) y la tarea quedó congelada ~6 h. Al despertar (03:56), Claude Code la cortó por falta de memoria. Para corridas largas: desactivar la suspensión con el equipo conectado. Completos: presente e IPSL (SSP2-4.5 ambos periodos, SSP5-8.5 2041-2060). El MOP con distancia tarda ~31 min por escenario con 1 núcleo y 7-14 min con 4, pero con 4 procesos quedan ~1 GB libres. `05_proyecciones.R` ahora reanuda: omite los escenarios con predicción y MOP ya escritos. Umbral del presente: 0.335. **Pendiente**: relanzar (con confirmación del autor), probablemente con `MOP_CORES=3`.
- **2026-12-06 05:45 — Fase 5 de *M. roreri* en M1 completa (tarea 1).** Relanzada con 3 procesos (cortada otra vez al despertar de una suspensión a las 04:56, con 9 de 13) y terminada con 2 procesos (48 min). Desde entonces las tareas corren con una solicitud temporal de Windows para no suspender el equipo (`SetThreadExecutionState`; no cambia la configuración de energía). Área idónea presente 11.7 millones de km²; **disminuye en todos los escenarios** (mediana de los GCM: −6.5 % a −21.5 %). Colinealidad futura estable. **Sigue**: M2 sin MOP (tarea 2).
- **2026-12-06 06:45 — Proyecciones de M2 (tarea 2), 36 min, sin MOP.** Presente 9.19 millones de km²; **el área aumenta en los 12 escenarios** (mediana +7.7 % a +15.9 %), al revés que en M1. La tendencia futura depende de M. **Sigue**: *T. cacao* (tarea 3), con la prueba de grinnell.
- **2026-12-06 07:20 — *T. cacao*, Fases 3 y 4.** M con grinnell (1.2 min; 14.3 millones de km²; 2 409 de 2 416 presencias dentro); background y colinealidad (los 3 sets cumplen). Calibración completa con franjas (7.4 min): tolerancia de omisión ≤ 0.081, **1 seleccionado: set3 lp rm 0.1** (15 parámetros). **Sigue**: Fase 5 del cacao (modelo final y proyecciones sin MOP).
- **2026-12-06 07:50 — *T. cacao*, Fase 5 (tarea 3 completa).** Umbral 0.287; presente 10.13 millones de km²; aumento leve en el futuro (mediana +5.2 % a +9.7 %). **Sigue**: Fase 6 (tarea 4).
- **2026-12-06 08:10 — Fase 6 (tarea 4).** ntbox instalado. PCA con la unión de los sets (criterio propio, pendiente de revisión del autor: solo 2 variables comunes). Jaccard 0.33; volumen de *M. roreri* = 38 % del del cacao; 89 % de su elipsoide dentro del del cacao. Modelo nulo: difiere en bio13, bio3, bio2 y bio4, **no en bio14**, coherente con la prueba del background con sesgo. Sin *T. bicolor*: igual. **Sigue**: Fase 7 (tarea 5).
- **2026-12-06 08:20 — Fase 7 (tarea 5).** Riesgo actual 7.85 millones de km² (49.5 % del área; 89 % de Colombia); riesgo potencial futuro 0.8-1.3 % (Colombia hasta 1.8 %). **Sigue**: figuras finales (tarea 6).
- **2026-12-06 08:40 — Figuras finales (tarea 6).** `scripts/08_figuras.R` → `outputs/figs/finales/`: fig1 presencias, fig2 áreas M, fig3 curvas de respuesta, fig4-5 idoneidad presente y futura (*M. roreri* M1 y *T. cacao*; futuros = mediana de 3 GCM), fig6 MOP, fig7 elipsoides 3D, fig8 modelo nulo, fig9 riesgo; suplementarias: curvas con background con sesgo y omisión frente a AICc. **Sigue**: RESUMEN_RESULTADOS.md (tarea 7).
- **2026-12-06 09:00 — `outputs/RESUMEN_RESULTADOS.md` (tarea 7).** Mensajes principales, resultados por fase con tablas, figuras, decisiones y limitaciones. **Sigue**: ODMAP (7b).
- **2026-12-06 09:15 — Borrador ODMAP (tarea 7b).** `outputs/ODMAP.md` con las 5 secciones (Overview, Data, Model, Assessment, Prediction); [REVISAR] en autores, contacto, título, palabras clave e hipótesis. **Sigue**: referencias (7c).
- **2026-12-06 09:35 — Referencias (tarea 7c) y `renv.lock`.** `outputs/referencias.md`: 35 referencias verificadas con Crossref (DOI o búsqueda). **[VERIFICAR]**: Núñez-Rodríguez 2020 (hay un candidato de 2023 en AiBi), Ortega-Andrade 2017, Jiménez 2022, Cuervo 2020, spThin, y algunos datos de autores de Cárdenas Pardo 2017, Plasencia-Vázquez 2022 y kuenm2. `renv.lock` actualizado (273 paquetes, ntbox desde GitHub). **Sigue**: push (tarea 8) y luego los MOP opcionales.
- **2026-12-06 09:45 — Push (tarea 8): PENDIENTE.** `git push origin main` falla: `remote: Permission to enmunozj-cyber/Epidemiologia-.git denied to emunozj` (403). La credencial guardada en Windows es de otra cuenta de GitHub. Requiere al autor: iniciar sesión con la cuenta `enmunozj-cyber` (o dar permiso de escritura a `emunozj`) y repetir `git push origin main`. 23 commits locales listos; se verificó que no incluyen `.Renviron`, `data/env/` ni `outputs/rasters/`. **Sigue**: MOP de M2 (opcional).
- **2026-12-06 — MOP de M2 (opcional) completo.** Con 2 procesos lo cortó la falta de memoria; con 1 proceso tardó 117 min. Gran parte del área idónea futura de M2 está en extrapolación (hasta 8.9 de 10.65 millones de km²), lo que explica en parte el aumento en M2 y apoya a M1 como principal. **Sigue**: MOP del cacao (opcional, 1 proceso).
- **2026-12-06 — MOP del cacao (opcional) completo.** La falta de memoria cortó la corrida en el paso final, con los 13 MOP ya escritos; las tablas se rehicieron en 0.9 min. Extrapolación en el presente 0.40 millones de km²; en el futuro el área idónea en extrapolación va de 0.06 a 5.0 millones de km² (el máximo con IPSL SSP5-8.5 2061-2080). **Todas las tareas del plan están terminadas, salvo el push** (pendiente: credencial de GitHub).
- **2026-12-06 — Push hecho por el autor** desde PowerShell (fedfafd..1a86123). En adelante, solo commits locales (ver Entorno).
- **2026-12-06 — Revisión del autor: referencias, resumen y mapa continuo.** `referencias.md`: el autor verificó Ortega Andrade 2017 (queda [VERIFICAR] el dato de bio13), Jiménez 2022 ([VERIFICAR] revista, volumen y páginas) y Núñez-Rodríguez 2020 (la de 2020, no la de 2023). Cuervo 2020 queda [VERIFICAR, consultar al profesor], y se agrega Hutchinson (1978) como cita principal de la clasificación de variables. `RESUMEN_RESULTADOS.md`: limitaciones y puntos de discusión (riesgo inflado, hallazgo central, M2 en extrapolación). Nuevo `scripts/07b_riesgo_continuo.R` → `fig10_riesgo_continuo.png` (criterio propio). Se cuantificó que el código 2 futuro incluye 8-27 % de celdas donde el patógeno deja de ser apto (ver Fase 7). **Sigue**: revisión del autor.
- **2026-12-06 — Categorías de riesgo futuro redefinidas por el autor.** `07_riesgo.R`: el futuro tiene 5 códigos (0 sin hospedero, 1 bajo, 2 persistente, 3 nuevo, 4 en retroceso); el presente sigue con 0-2. Se rehicieron `fig9_riesgo.png` y `riesgo_areas.csv`. El riesgo en retroceso (4.2-14.7 %; Colombia 6.0-17.4 %) supera al nuevo (0.8-1.3 %; Colombia 0.4-1.8 %). `RESUMEN_RESULTADOS.md`: el mensaje 4 queda unificado con la discusión (M1 es la estimación más confiable); los p del modelo nulo se reportan como "0 de 100 réplicas (p ≤ 0.01)"; se agrega a la discusión la comparación con *P. cinnamomi* y a las limitaciones el modelo débil del cacao. Al revisar el modelo nulo se corrigió un error: sin *T. bicolor*, bio2 deja de ser significativa (p = 0.06); antes decía "mismas conclusiones". ODMAP actualizado. **Sigue**: revisión del autor.
- **2026-12-06/07 — Auditoría pedida por el autor (4 comprobaciones).**
  - (1) MOP × pérdida y retroceso de M1 (`07c`): la reducción existe sin extrapolación (−6.8 a −8.7 %), pero en SSP5-8.5 2061-2080 el 78 % de la pérdida está en extrapolación.
  - (2) Clamping: se verificó que se aplica, y deja el área casi igual. **El background con sesgo invierte la dirección** (+0.8 a +6.7 % por GCM), por la respuesta lineal a la temperatura (`05c`).
  - (3) Modelo nulo con 1000 réplicas (`06b`): las cuatro diferencias se mantienen con y sin *T. bicolor*. Se corrigen el "bio2 deja de ser significativa" y el "p ≤ 0.01" anteriores.
  - (4) `scripts/09_verificar_numeros.R` verifica las cifras del RESUMEN y del ODMAP contra los CSV.
  - Además, cifra de cambio de área = mapa de consenso (`05b`; antes, mediana de los cambios por GCM).
  - **El hallazgo central se reescribe** (RESUMEN, ODMAP y este archivo): la dirección del cambio de *M. roreri* no es robusta, porque depende de M y del background. Lo más consistente es un leve aumento del cacao, que con MIROC6 casi no cambia.
  - Se agregan al RESUMEN la sección "Decisiones tomadas después de ver resultados" y la limitación del umbral optimista.
  - La corrida con sesgo + clamping se cortó una vez por falta de memoria y se relanzó a pedido del autor.
  - **Sigue**: revisión del autor.
- **2026-12-07 — Revisión de figuras pedida por el autor.**
  - fig4, fig5 y fig9: puntos grises = extrapolación estricta (MOP) en ≥ 1 GCM; en fig9, del modelo de *M. roreri* o del del cacao. El pie dice que los futuros son el mapa de consenso.
  - fig2: M2 como contorno y pie en 3 líneas.
  - fig7: leyenda debajo del gráfico y pie simplificado. `06_espacio_ambiental.R` con `FIG_ONLY=1` rehace solo la figura; las tablas no cambian.
  - figS_omision_AICc: rehecha desde las tablas de calibración, con los modelos de AICc no válido marcados con x.
  - Nueva `figS_cambio_area_background.png`.
  - T. cacao: 2 416 registros, 2 412 con clima (el número de la fig7 es correcto).
  - **11 registros de cacao en islas oceánicas** (10 Galápagos, 1 Isla del Coco), todos dentro de Mtc (~24 000 km² de Galápagos en Mtc). **Decisión del autor (2026-12-07): se conservan y no se repite el modelo.**
  - RESUMEN: resultado de las DE del modelo nulo (menores en las 8 variables; significativa solo bio13, p = 0.038, y bio3 en el límite, p = 0.050).

## Entorno
- R 4.5.3 (Windows, ucrt): `"C:\Program Files\R\R-4.5.3\bin\Rscript.exe"`. Los scripts se ejecutan **desde `modelo_nicho_moniliasis/`** (raíz del proyecto, dentro del repositorio `Epidemiologia-`; antes se llamaba `proyecto_moniliasis/`, nombre unificado el 2026-12-05 en scripts y en este archivo).
- Credenciales de GBIF (`GBIF_USER`, `GBIF_PWD`, `GBIF_EMAIL`): en `modelo_nicho_moniliasis/.Renviron`. R lee al iniciar el `.Renviron` del directorio de trabajo; si no existe, el de `~` (en Windows, `Documentos`). Está en `.gitignore`; nunca escribirlas en código ni mostrarlas. Solo las usa `01_datos.R`, que las exige aunque reutilice las descargas existentes (la verificación está antes de la reutilización). En el equipo nuevo (2026-12-05) **todavía no existe** el `.Renviron`; lo crea el autor.
- **Push (decisión del autor, 2026-12-06)**: Claude solo hace commits locales y **nunca hace push**. El autor sube los cambios desde una ventana de PowerShell fuera de VS Code, con la cuenta `enmunozj-cyber` (dentro de VS Code, Git usa la sesión de GitHub de VS Code, cuenta `emunozj`, y da error 403). Primer push hecho por el autor el 2026-12-06 (fedfafd..1a86123).
- Repositorio: GitHub `enmunozj-cyber/Epidemiologia-`. Copia local: `C:\Users\DELL\Epidemiologia-`. Datos no versionados (`.gitignore`): `data/env/`, `data/raw/ecoregions/`, `data/raw/gadm/`; se regeneran con los scripts.
- Paquetes fijados con `renv` (`renv.lock`). `terra`, `sf`, `CoordinateCleaner` y `geodata` instalados como binarios de CRAN (la compilación de `terra` desde la fuente falló por falta de GDAL en Rtools 4.5); instalar siempre con `type = "binary"`. `grinnell` viene de GitHub (commit 1c40c96).
- Conflictos de nombres: usar `terra::aggregate()` y `terra::intersect()` cuando hay `dplyr`/`usdm` cargados.
- Scripts: `01_datos.R`, `02_variables.R` (`presente` / `futuro`), `03_M.R`, `04_calibracion.R` (variables de entorno: `PRUEBA=1` prueba rápida con 2 features × 2 multiplicadores; `PARTICION=bloques|franjas|checkerboard`, o varias separadas por comas para compararlas; `BG_SESGO=1` background con sesgo de muestreo).

### Equipo nuevo y `renv.lock` (2026-12-05)
- Instalación en un equipo nuevo: R 4.5.3 (winget), `renv::restore()`. Los paquetes con código compilado del lock anterior (`terra`, `sf`, `curl`, etc.) ya no tienen binario en CRAN para esas versiones y no se pueden compilar sin Rtools; se instalaron los **binarios actuales** de CRAN.
- El `renv.lock` anterior **no incluía** los paquetes de las fases 2 a 4 (`kuenm2`, `ENMeval`, `ecospat`, `usdm`, `grinnell`, `maxnet`, `glmnet`). `renv::snapshot()` del 2026-12-05: 225 paquetes.
- Versiones clave: kuenm2 0.1.4, ENMeval 2.0.6, ecospat 4.1.4, usdm 2.1-7, grinnell 0.0.22 (GitHub fmachados/grinnell@1c40c96), maxnet 0.1.4, glmnet 5.2, terra 1.9-60, sf 1.1-4, geodata 0.6-9, rgbif 3.9.0, CoordinateCleaner 3.0.1, spThin 0.2.0.
- **Cambios respecto al lock anterior**: terra 1.9-50 → 1.9-60; sf 1.1-3 → 1.1-4; DBI 1.3.0 → 1.4.0; curl 8.1.0 → 8.2.0; ggplot2 4.0.4 → 4.0.5; xfun 0.62 → 0.63. Efecto en la Fase 2: ninguno (ver la verificación en la Fase 2).
- `04_calibracion.R` exige kuenm2 0.1.4 (`stopifnot`), porque usa funciones internas (`kuenm2:::glmnet_mx`, `kuenm2:::predict.glmnet_mx`) que pueden cambiar entre versiones.
- `ntbox` 0.7.2 (Fase 6) instalado desde GitHub (luismurao/ntbox) el 2026-12-06; `renv::snapshot()` del 2026-12-06: 273 paquetes (incluye ntbox, mop 0.1.5 y scatterplot3d).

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

**Presencia sobre *T. bicolor* en Loreto, Perú (−73.43, −3.96; gbifID 3968712479) — se conserva en el conjunto principal** (decisión del autor, 2026-12-05). Es un aislamiento confirmado de *M. roreri* (INSDC Host Organism Sequences, `associatedTaxa` = *Theobroma bicolor*) y cumple el criterio de presencia (género *Theobroma*). El modelo es del nicho del patógeno, no del patógeno en cacao. Es la única de las 31 presencias de 5 km que no es sobre *T. cacao*. Su efecto en la comparación con el nicho del cacao se evalúa en la Fase 6 (sensibilidad con y sin ese punto).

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
- bio8, bio9, bio18 y bio19 excluidas: combinan temperatura y precipitación y pueden tener discontinuidades artificiales (Escobar et al. 2014, *Geospatial Health* 9:221-229, el mismo criterio que usa el profesor; Booth 2022, *Austral Ecology*).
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

### Verificación de reproducibilidad en el equipo nuevo (2026-12-05)
`02_variables.R presente` con terra 1.9-60 y sf 1.1-4 (antes 1.9-50 y 1.1-3), tras descargar de nuevo WorldClim 2.1: `correlacion_pearson.csv`, `pares_correlacionados.csv`, `sets_variables.csv`, `valores_presencias.csv` y `vif.csv` son **idénticos byte a byte** a los versionados (solo cambia el fin de línea, LF/CRLF). `correlacion_variables.png` es visualmente idéntica; el archivo cambia (82 → 171 kB) por la versión del dispositivo gráfico. Se conservaron las versiones del repositorio. Sets: set1 0.468 / 2.08; set2 0.772 / 4.15; set3 0.510 / 2.14 (max |r| / max VIF en las presencias). **Confirmado por el autor el 2026-12-05.**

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
Diseño (sin resultados de la corrida completa todavía):
- maxnet con `kuenm2` (`prepare_user_data()` + `calibration()`); features l, q, lq, lp, lqp, lqh; multiplicadores de regularización 0.1, 0.25, 0.5, 1, 2, 3, 4; 3 sets → 126 candidatos por M. Solo el set completo de variables (`min_number` = número de variables del set).
- Presencias del conjunto de 5 km dentro de cada M (M1: 30, sin Tabasco; M2: 31) y los 10 000 puntos de background de cada M.
- Se usa kuenm2 y no ENMeval porque kuenm2 acepta particiones definidas por el usuario (`kuenm2::replace_partition()`).
- Selección en tres pasos (Cobos et al. 2019, PeerJ 7:e6281), entre los 3 sets de cada M: pROC p < 0.05 → omisión (5 %) ≤ 5 % → ΔAICc ≤ 2. Si ningún candidato cumple el paso 2, tolerancia de kuenm2 (omisión mínima + 0.01), marcada en la columna `criterio_omision`. La selección interna de kuenm2 (por set) no se usa.
- AUC de calibración y evaluación, AUCdiff, Boyce continuo y TSS se calculan por bloque con la misma función de ajuste de kuenm2 (`glmnet_mx`), porque kuenm2 no los reporta.
- Calibración en M1 y M2 por separado; sensibilidad al adelgazamiento (10 y 20 km) con la M principal (M1) y el set del mejor modelo (Lamboley & Fourcade 2024). Con varias particiones a la vez (modo comparación) la sensibilidad no se corre: va en la corrida final, con la partición elegida.

### Cambios del 2026-12-05 (instrucciones del autor; script modificado, sin correr la versión completa)

**Particiones (`PARTICION`)** — el autor elige la partición tras la prueba reducida comparativa; no la elige Claude.
| Opción | Método | Respaldo |
|---|---|---|
| `bloques` | 4 bloques de `ENMeval::get.block()` (cortes de latitud y longitud con igual número de presencias) | diseño previo |
| `franjas` | 4 franjas de latitud con igual número de presencias (de sur a norte); **calibración en las franjas 1 y 3, evaluación en la 2 y la 4** (una sola partición) | Ramírez-Gil et al. 2021. Asignar el background con los mismos cortes de latitud: criterio propio |
| `checkerboard` | `ENMeval::get.checkerboard()` jerárquico (4 grupos), `aggregation.factor = c(10, 2)`: celdas de 25′ (~46 km) agregadas ×2 (~93 km) | método de ENMeval; el factor de agregación es criterio propio |

- La evaluación es **deliberadamente transferencia espacial**: los datos de evaluación están en otra región que los de calibración. El AUC de evaluación se reporta, pero **no se usa para seleccionar**; la selección sigue siendo pROC → omisión → ΔAICc ≤ 2.
- En `franjas`, `kuenm2::replace_partition()` exige al menos 2 particiones; el script la aplica con las 4 franjas y luego reemplaza `part_data` por una sola partición de evaluación (franjas 2 y 4). `calibration()` recorre `part_data` con `lapply`, así que funciona con una sola partición.
- Prueba de funciones (2026-12-05, sin calibrar; set2): presencias por grupo.

| M | bloques | franjas (sur → norte) | checkerboard |
|---|---|---|---|
| M1 (n = 30) | 8/7/8/7 | 8/7/7/8 (evaluación: 15 presencias, 4 802 bg) | 6/11/7/6 |
| M2 (n = 31) | 8/8/8/7 | 8/8/7/8 (evaluación: 16 presencias, 5 693 bg) | 5/4/7/15 (desbalanceado) |

**Umbral**: 5 % de omisión de las presencias de calibración (antes 10 %), para binarizar, para el TSS y para la matriz de confusión (Ramírez-Gil & Peterson 2019; Ramírez-Gil et al. 2021).

**Matriz de confusión por bloque**: antes se ajustaba y evaluaba con los mismos datos, y la sensibilidad salía ≈ 0.95 por construcción. Ahora, por cada bloque: se entrena con los k−1 restantes, el umbral es el 5 % de omisión de las presencias de entrenamiento y se evalúa en el bloque que queda fuera; se suman los conteos (VP, FN, FP, VN) y se promedian sensibilidad, especificidad y F1 (criterio propio). Con datos de solo presencia, FP y especificidad se calculan sobre el background, no sobre ausencias reales, así que la "especificidad" mide qué fracción del background queda por debajo del umbral, y F1 sale muy bajo porque el background es mucho mayor que las presencias.

**Evaluación independiente (Brasil)**: para cada modelo seleccionado se ajusta el modelo completo (todas las presencias y el background de la M), se aplica el umbral de 5 % y se predicen los 3 puntos de `data/raw/evaluacion_independiente.csv` (Cruzeiro do Sul, Tabatinga, Benjamin Constant). Los 3 quedan **dentro de M1 y fuera de M2** (verificado con los polígonos el 2026-12-05). En M2 la predicción es una extrapolación fuera del área de calibración (criterio propio: interpretarla con cautela y revisarla con el MOP de la Fase 5). Salida: `outputs/tables/evaluacion_independiente*.csv`.

**Sesgo de muestreo (`BG_SESGO=1`)**: background alternativo, ponderado por la densidad de registros de *T. cacao* (descarga GBIF 0012519-261118162104854) y muestreado **solo dentro de cada M**. No reemplaza el background uniforme.
- Respaldo: background con el mismo sesgo que las presencias, enfoque de grupo objetivo (Phillips et al. 2009, *Ecol. Appl.* 19:181-197). Aplicarlo con la densidad del hospedero es **criterio propio**.
- Detalles (criterio propio): limpieza mínima de *T. cacao* (sin FOSSIL/LIVING_SPECIMEN, para excluir jardines botánicos; incertidumbre ≤ 5 km con NA conservados; `cc_val`, `cc_zero`, `cc_cen`, `cc_cap`, `cc_inst`; una coordenada por sitio). Conteo de registros a 10′, suavizado con un kernel gaussiano (σ = 50 km), remuestreado a 2.5′, enmascarado a M, y 10 000 celdas muestreadas sin reemplazo con probabilidad proporcional a la densidad (`set.seed(2026)`). El margen de 3σ alrededor de M deja que los registros justo fuera de M aporten densidad.
- Prueba (2026-12-05, archivo temporal): 10 048 registros → 7 012 coordenadas únicas; celdas con densidad > 0: 221 851 en M1 y 56 063 en M2; 10 000 puntos en cada M. El script lo guarda en `data/processed/background_<M>_sesgo_tcacao.csv` la primera vez que se usa.
- Colinealidad de los sets sobre el background con sesgo (2026-12-05; mismos criterios que en la Fase 3): **los tres sets cumplen |r| ≤ 0.8 en ambas M**.

| Set | M1 con sesgo: max abs(r) | M1: max VIF | M2 con sesgo: max abs(r) | M2: max VIF |
|---|---|---|---|---|
| set1 | 0.43 (bio13–bio14) | 1.60 | 0.46 (bio1–bio13) | 1.78 |
| set2 | 0.78 (bio12–bio14) | 3.13 | 0.61 (bio12–bio14) | 2.68 |
| set3 | 0.47 (bio13–bio17) | 1.59 | 0.50 (bio6–bio13) | 2.06 |

  Con el background uniforme se reprodujeron los max abs(r) de la Fase 3; los VIF varían en el segundo decimal (p. ej. M1/set2: 3.71 frente a 3.59) porque `usdm::vif` calcula sobre una submuestra aleatoria de 5 000 puntos. Backgrounds guardados en `data/processed/background_M1_sesgo_tcacao.csv` y `background_M2_sesgo_tcacao.csv`.

**Salidas**: llevan el sufijo de la partición, más `_bgsesgo` y `_prueba` cuando corresponde (p. ej. `calibracion_M1_franjas_prueba.csv`). En modo comparación: `comparacion_particiones_comparacion*.csv` (presencias por bloque, pROC, omisión 5 %, AICc, AUC de evaluación, Boyce, TSS y sensibilidad por bloque de los seleccionados). `outputs/tables/calibracion_M1.csv` (sin sufijo) es la prueba reducida anterior: bloques y umbral de 10 % para el TSS.

### Criterios de decisión fijados ANTES de ver la prueba reducida comparativa (decisión del autor, 2026-12-05)
No es posible consultar al profesor; los criterios se fijan de antemano.
1. **Partición.** Principal: **franjas de latitud** (método de Ramírez-Gil et al. 2021), si al menos un candidato tiene pROC p < 0.05 y omite **como máximo 1 presencia de evaluación** (1/16 = 6.25 %, 1/15 = 6.7 %). Justificación (corregida el 2026-12-05): Ramírez-Gil et al. 2021 seleccionaron modelos con OR < 6.2 % (el 7.3 % de su Tabla 1 era un candidato no seleccionado). Con 15-16 presencias de evaluación, la menor omisión posible distinta de cero es 6.3-6.7 %, así que ese corte equivaldría a exigir 0 omisiones; aceptar 1 omisión es una **flexibilización mínima de ese umbral (criterio propio)**. Si ningún candidato cumple, la principal son los **bloques** (`get.block`). La partición no elegida se reporta como sensibilidad. **Checkerboard se descarta** por el desbalance de presencias en M2 (5/4/7/15).
2. **Background.** Principal: **uniforme** (como en el artículo, que solo menciona el sesgo de muestreo como limitación). El background con sesgo de *T. cacao* se reporta como **sensibilidad**: si el modelo seleccionado y las métricas son similares, se reporta robustez al sesgo de muestreo; si no, se discute como limitación.
3. Mapa de riesgo: ver Fase 7.

### Prueba reducida comparativa — background uniforme (2026-12-05, 22.6 min)
`PRUEBA=1 PARTICION=bloques,franjas,checkerboard`; 12 candidatos por partición y M (3 sets × l, lq × rm 1, 2). Salidas: `outputs/tables/calibracion_<M>_<partición>_prueba.csv`, `comparacion_particiones_comparacion_prueba.csv`, `seleccionados_comparacion_prueba.csv`, `evaluacion_independiente_comparacion_prueba.csv`.

| Partición | M | Presencias por grupo | Paso 1 (pROC) | Paso 2 (omisión) | Seleccionados | Criterio de omisión |
|---|---|---|---|---|---|---|
| bloques | M1 | 8/7/8/7 | 12/12 | 2 | 1 | estricto |
| bloques | M2 | 8/8/8/7 | 12/12 | 6 | 1 | estricto |
| franjas | M1 | 8/7/7/8 (evaluación 15) | 12/12 | 6 | 5 | estricto (6 candidatos omiten 0) |
| franjas | M2 | 8/8/7/8 (evaluación 16) | 12/12 | 6 | 1 | tolerancia: ≤ 0.072 (ninguno omite 0; mínimo 1/16) |
| checkerboard | M1 | 6/11/7/6 | 11/12 | 7 | 1 | tolerancia: ≤ 0.093 |
| checkerboard | M2 | 5/4/7/15 | 12/12 | 6 | 1 | estricto |

Seleccionados (mejor AICc de cada partición y M):

| Partición | M | Modelo | pROC ratio | Omisión 5 % | AICc | ΔAICc (todos) | AUC eval | AUCdiff | Boyce | TSS | Sensib. por bloque |
|---|---|---|---|---|---|---|---|---|---|---|---|
| bloques | M1 | set2 lq rm2 | 1.21 | 0.031 | 544 | 6.4 | 0.63 | 0.10 | 0.42 | 0.10 | 0.90 |
| bloques | M2 | set1 l rm2 | 1.27 | 0.031 | 573 | 2.2 | 0.57 | 0.06 | −0.04 | 0.15 | 0.94 |
| franjas | M1 | set2 l rm1 (+4 con ΔAICc ≤ 2) | 1.13 | 0 | 545 | 7.4 | 0.61 | 0.17 | 0.48 | 0.09 | 1.00 |
| franjas | M2 | set1 lq rm1 | 1.16 | 0.063 | 570 | 0 | 0.52 | 0.20 | 0.60 | 0.01 | 0.81 |
| checkerboard | M1 | set2 lq rm1 | 1.21 | 0.083 | 537 | 0 | 0.72 | 0.02 | 0.71 | 0.05 | 0.88 |
| checkerboard | M2 | set1 l rm2 | 1.24 | 0.017 | 573 | 2.2 | 0.58 | 0.04 | 0.02 | 0.20 | 0.95 |

**Aplicación de la regla de partición**: con franjas, candidatos con pROC p < 0.05 y ≤ 1 presencia de evaluación omitida: **9 en M1** (6 con 0 omitidas) y **6 en M2** (todas con 1 omitida). La regla se cumple en ambas M → **partición principal: franjas**; bloques como sensibilidad; checkerboard descartado. Background principal: uniforme (regla 2). Los 3 puntos de Brasil se predicen presentes con todos los seleccionados (dentro de M1; fuera de M2).
**Confirmado por el autor (2026-12-05): partición principal franjas y background uniforme**, por las reglas fijadas. Bloques y el background con sesgo se reportan como sensibilidad.
Observación (sin decisión nueva): con franjas el AUC de evaluación es bajo (0.52-0.61) y el TSS casi 0 (0.01-0.10), con sensibilidad ~1 y especificidad sobre el background ~0.1: el umbral de 5 % de omisión de calibración deja casi todo el background por encima del umbral en las franjas de evaluación. Es esperable en una transferencia espacial con datos de solo presencia, pero debe discutirse.

**Prueba con background con sesgo (`BG_SESGO=1`)**: incompleta. El primer intento falló al crear el clúster paralelo (2 de 6 procesos no conectaron, con el sistema sin memoria libre); el segundo lo detuvo Claude Code por falta de memoria del sistema tras terminar bloques en M1 y M2. Pendiente de relanzar cuando haya memoria (equipo de 7.8 GB de RAM).

### Calibración completa — franjas, background uniforme (2026-12-05, 13.6 min, 3 procesos)
Salidas: `outputs/tables/calibracion_<M>_franjas.csv`, `seleccionados_franjas.csv`, `evaluacion_independiente_franjas.csv`, `comparacion_particiones_franjas.csv`, `sensibilidad_thin_franjas.csv`; figura `outputs/figs/omision_vs_AICc_franjas.png`.

| M | Paso 1 (pROC) | Paso 2 (omisión ≤ 5 %) | Paso 3 (ΔAICc ≤ 2) | Criterio |
|---|---|---|---|---|
| M1 (30 presencias; 8/7/7/8) | 109 de 126 | 34 | **2** | estricto (0 omitidas) |
| M2 (31 presencias; 8/8/7/8) | 104 de 126 | 18 | **5** | estricto (0 omitidas) |

Seleccionados (umbral de 5 %; matriz de confusión en la franja de evaluación, 15-16 presencias y ~4 800-5 700 puntos de background):

| M | Modelo | Parám. | pROC ratio | Omisión 5 % / 10 % | AICc | ΔAICc | AUC cal / eval | Boyce | TSS | Sensib. | Especif. (bg) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M1 | set2 q rm4 | 2 | 1.15 | 0 / 0.067 | 540 | 0 | 0.74 / 0.53 | 0.55 | 0.09 | 1.00 | 0.09 |
| M1 | set2 q rm3 | 3 | 1.15 | 0 / 0.067 | 541 | 1.3 | 0.77 / 0.57 | 0.56 | 0.09 | 1.00 | 0.09 |
| M2 | set1 l rm3 | 2 | 1.16 | 0 / 0.063 | 570 | 0 | 0.70 / 0.50 | −0.33 | 0.10 | 0.94 | 0.17 |
| M2 | set2 lq rm4 | 2 | 1.16 | 0 / 0.125 | 571 | 1.05 | 0.70 / 0.51 | −0.23 | 0.11 | 0.94 | 0.17 |
| M2 | set2 q rm2 | 2 | 1.16 | 0 / 0.063 | 572 | 1.27 | 0.70 / 0.52 | 0.17 | 0.10 | 0.94 | 0.16 |
| M2 | set2 q rm3 | 2 | 1.16 | 0 / 0.063 | 572 | 1.67 | 0.69 / 0.51 | −0.03 | 0.10 | 0.94 | 0.16 |
| M2 | set1 q rm4 | 2 | 1.16 | 0 / 0.063 | 572 | 1.72 | 0.69 / 0.51 | −0.03 | 0.10 | 0.94 | 0.16 |

- **M1 (M principal)**: 2 seleccionados, ambos set2 (bio12, bio14, bio6, bio2, bio3) con respuesta cuadrática y regularización alta (rm 3-4); modelos muy simples (2-3 parámetros). Para la Fase 5 se combinan con la mediana (decisión del autor).
- **Sensibilidad al adelgazamiento (M1, set2)**: a 10 km (27 presencias) y 20 km (26) se seleccionan los mismos modelos (set2 q, rm 3-4; 2 seleccionados en cada caso); omisión 5 %: 0.071 y 0. La estructura del modelo es **robusta al adelgazamiento**.
- **Brasil**: los 3 puntos se predicen presentes con los 7 seleccionados (dentro de M1; fuera de M2, extrapolación). Evidencia débil por la baja especificidad.
- Discriminación baja, como en la prueba: AUC de evaluación 0.50-0.57, TSS ~0.1; Boyce negativo en 3 de los 5 de M2.
- **Coeficientes y curvas de respuesta de los 2 seleccionados de M1** (`scripts/04b_respuesta_M1.R`; ajuste con todas las presencias y el background de M1; `outputs/tables/coeficientes_seleccionados_M1_franjas.csv`, `outputs/figs/curvas_respuesta_M1_franjas.png`). Solo términos cuadráticos; bio6 y bio2 quedan en 0 en ambos modelos:

| Término | set2 q rm 4 | set2 q rm 3 |
|---|---|---|
| bio14² (precipitación del mes más seco) | −3.09 × 10⁻⁵ | −3.51 × 10⁻⁵ |
| bio3² (isotermalidad) | +5.81 × 10⁻⁴ | +6.53 × 10⁻⁴ |
| bio12² (precipitación anual) | 0 | −7.18 × 10⁻⁹ |

  Curvas marginales (demás variables en su mediana; criterio propio): la idoneidad **baja** al aumentar la precipitación del mes más seco (máxima con 0 mm; casi nula sobre ~300 mm) y **sube** con la isotermalidad (de ~0.15 con 62 % a ~1 con 95 %); bio12 tiene un efecto mínimo. Para discutir (sin decisión nueva): la respuesta a bio14 sugiere que las presencias se asocian a sitios con un mes seco marcado en comparación con el background de M1, que incluye la Amazonía muy húmeda. Eso no es lo mismo que una preferencia por la sequía, y contrasta en apariencia con el papel de la humedad en la epidemiología de *M. roreri* (Jiménez et al. 2022). bio3 y bio14 tienen r = 0.62 en el background de M1, así que sus efectos no son del todo separables.
- Nota técnica: los candidatos lqh con rm 0.1-0.25 tienen más parámetros que presencias (k = 32-49 con n = 30-31), así que su AICc no es válido (en M2, −477). Ninguno pasa el paso 2 (omisión 19-47 %), así que no afectan la selección, que usa el ΔAICc entre los filtrados; pero la columna `dAICc_todos` no es interpretable. 8 candidatos en M1 y 18 en M2 tienen AICc NA (ajustes sin convergencia, sobre todo con rm altos y features simples); quedan fuera en el paso 1.

### Discusión (anotación del autor, 2026-12-05; no cambia decisiones)
- La discriminación es baja en las **tres** particiones (AUC de evaluación 0.52-0.72, TSS ~0, especificidad sobre el background ~0.1 en franjas), así que es una propiedad de los datos y no de la partición. Discutir con Nair, Nakazawa & Peterson 2024 (*PLoS ONE*), sobre nichos amplios frente a ausencia de nicho en modelos solo del patógeno.
- La predicción positiva de los 3 puntos de Brasil es **evidencia débil**, por la baja especificidad.
- Con franjas, el criterio de 0 omisiones favorece los modelos **más regularizados y amplios** (2-3 parámetros, rm 3-4, especificidad sobre el background ~0.09). Se compara con la partición por bloques (tarea e de la cola) para mostrar el efecto de la partición en la complejidad del modelo seleccionado. No cambia la decisión, que se fijó antes de ver los resultados (anotación del autor, 2026-12-05).
- **¿La respuesta a bio14 refleja sesgo de muestreo o la distribución del hospedero?** (pregunta del autor, 2026-12-05). Prueba: repetir `04b_respuesta_M1.R` con los modelos seleccionados con el background con sesgo de *T. cacao* (tarea d; `BG_SESGO=1`) y comparar con el background uniforme. Si el efecto de bio14 (y de bio3) **se mantiene**, la respuesta no se explica solo por dónde hay cacao (y registros): el patógeno se concentra en una parte del ambiente del hospedero. Si **desaparece o se invierte**, la respuesta reflejaba la distribución del hospedero o el sesgo de muestreo asociado.
  **Resultado (2026-12-05; `outputs/tables/coeficientes_seleccionados_M1_franjas_bgsesgo.csv`, `outputs/figs/curvas_respuesta_M1_franjas_bgsesgo.png`):**
  - **bio14 desaparece.** Con el background con sesgo, los 2 modelos del set1, que incluyen bio14, le dan coeficiente 0. El tercero (set3) no la incluye.
  - **bio3 se mantiene, con el mismo signo**: la idoneidad sube con la isotermalidad (lineal, +0.054 a +0.061; de ~0.15 con 62 % a ~0.7 con 94 %).
  - Aparecen otras variables: **bio13** (precipitación del mes más húmedo) con efecto negativo en los 3 modelos (máxima por debajo de ~200 mm, casi nula sobre ~750 mm); **bio2** (rango diurno) positiva en los 3; y temperatura positiva (bio1 en set1, bio6 en set3).
  - Distribuciones (mediana [p10-p90]):

    | Variable | Presencias | Background uniforme | Background con sesgo |
    |---|---|---|---|
    | bio14 (mm) | 59 [21-115] | 55 [10-177] | 66 [14-172] |
    | bio3 (%) | 85 [73-90] | 81 [70-89] | 82 [72-90] |
    | bio13 (mm) | 281 [177-364] | 307 [194-430] | 338 [214-480] |

  - **Interpretación** (para discutir; no cambia decisiones): la forma de la respuesta a bio14 (máxima con 0 mm) **no es robusta**. Al tomar como contraste el ambiente donde hay cacao y registros, ya no aparece, así que reflejaba sobre todo el contraste con la Amazonía muy húmeda del background uniforme (y el sesgo asociado a la distribución del hospedero). Sí se mantiene una señal de **evitar los ambientes más húmedos**, ahora a través de bio13: las presencias están en sitios menos lluviosos que los cacaotales en general (bio13 de 281 frente a 338 mm). También se mantiene la isotermalidad alta. Lo más defendible es que *M. roreri* ocupa la parte menos extremadamente húmeda y más isotermal del ambiente del cacao. Esto se contrasta con el modelo nulo de la Fase 6.
- **La selección es sensible al background** (anotación del autor, 2026-12-05). En M1, con el background con sesgo, los seleccionados cambian de **set2 (q, rm 3-4)** a **set1 (l, rm 2 y 3) y set3 (l, rm 1)**, todos lineales con 4 parámetros. También cambia la discriminación: AUC de evaluación 0.63-0.66 frente a 0.53-0.56, TSS 0.22-0.28 frente a 0.09 y especificidad sobre el background 0.29-0.35 frente a 0.09. Pero esas métricas no son comparables entre backgrounds, porque el contraste es otro. El principal sigue siendo el background uniforme (decisión fijada antes de los resultados).
- **Efecto de la partición en la complejidad** (tarea e, bloques, background uniforme, 21 min). M1: 111 de 126 pasan pROC, 14 la omisión (estricto) y **10 seleccionados**: set1 y set2, q y lq/lqp, **rm 0.1-2, 5-6 parámetros**, omisión de 3.1 %. Con franjas eran 2 seleccionados con rm 3-4 y 2-3 parámetros. La especificidad sobre el background es 0.18-0.20 (0.09 con franjas) y el AUC de evaluación 0.61-0.64. M2: 9 seleccionados (l/lq/lp/q, rm 2-4, 2 parámetros). Confirma lo anotado arriba: con bloques (4 bloques, 1 omisión tolerada por bloque en la práctica) la selección admite modelos **menos regularizados**; con franjas, el criterio de 0 omisiones en las franjas de evaluación favorece los más regularizados. Adelgazamiento con bloques (M1, set1): a 10 km 1 seleccionado (lq rm 0.5), a 20 km 2 (lqp y lq, rm 0.5). Tablas: `outputs/tables/*_bloques.csv`.
- **Métricas con NA en candidatos con features h** (corregido el 2026-12-05). En las corridas de franjas (uniforme y con sesgo) y de bloques, los procesos paralelos que calculan AUC_cal, AUC_eval, Boyce y TSS no cargaban `maxnet`, así que esas 4 columnas quedaron en NA para los candidatos lqh. La selección (pROC, omisión, AICc de kuenm2) **no se ve afectada**. Solo afecta a un seleccionado: M2 set3 lqh rm 3 con background con sesgo, que tiene la matriz de confusión pero no AUC, Boyce ni TSS. Corregido en `04_calibracion.R` (`clusterEvalQ` carga `maxnet`); las tablas se completan si se repiten las corridas.
- Columna `aicc_valido` en las tablas de calibración (desde el 2026-12-05): FALSE si el AICc es NA o si parámetros ≥ n − 1 (corrección del AICc indefinida). Los candidatos con AICc no válido no pasan el paso 2 y los NA quedan fuera en el paso 1, así que la selección no cambia (revisado por el autor).

### Limitaciones
- Con ~7-8 presencias por bloque, "omisión ≤ 5 %" (promedio de 4 bloques) equivale a **0 o 1 presencia omitida** en total (1 de 8 en un bloque = 12.5 %, que da 3.1 % de promedio; 2 omitidas ya superan el 5 %). En `franjas`, con una sola partición de 15-16 presencias, equivale a **0 omitidas** (1/15 = 6.7 %). El paso 2 es, por tanto, muy discreto y sensible a una sola presencia.
- El Boyce por bloque es inestable con 7-8 presencias de evaluación (pocas observaciones por clase de idoneidad).
- En la prueba reducida anterior (M1, bloques), el modelo seleccionado (set2, lq, rm 2) tiene **ΔAICc = 6.4** respecto al de menor AICc (set2, lq, rm 1), que quedó descartado en el paso 2 por omisión (10.3 %). Es lo esperado con la selección secuencial de Cobos et al. 2019: el AICc solo ordena a los que pasan los filtros de significancia y omisión.

## Fase 5 — Modelo final, proyecciones y MOP (`scripts/05_proyecciones.R`)

### Implementación (2026-12-06)
- Seleccionados de franjas + background uniforme (M1: set2 q rm 3 y rm 4). **10 réplicas bootstrap** por modelo: se remuestrean las presencias con reemplazo (mismo n) y el background queda fijo (**criterio propio, pendiente de revisión del autor**). Mapa final = **mediana** de las 20 predicciones cloglog (réplicas × modelos); incertidumbre = rango intercuartílico.
- Proyección sin clamping a **toda la extensión de las capas** (Neotrópico, −120 a −30, −25 a 25; 761 583 celdas). La calibración es solo en la M. Área de proyección: **criterio propio, pendiente de revisión del autor** (el objetivo es el Neotrópico; el MOP marca la extrapolación).
- Umbral binario: 5 % de omisión de las presencias sobre la mediana del presente (**0.335** en M1), aplicado a todos los escenarios.
- MOP (Owens et al. 2013; paquete `mop` 0.1.5): referencia = background de la M; extrapolación estricta y distancia al 1 % más cercano, con variables centradas y escaladas. Con 1 núcleo tarda ~31 min por escenario; con 2-4 núcleos, 7-15 min.
- Salidas: `outputs/rasters/mroreri/M1/<escenario>.tif` (mediana, IQR, binario) y `mop_<escenario>.tif` (no versionados); `outputs/tables/proyecciones_mroreri_M1.csv`, `colinealidad_futuro_mroreri_M1.csv`.

### Resultados de *M. roreri* en M1 (2026-12-06)
- Presente: **11.70 millones de km²** idóneos (umbral 0.335); idoneidad mediana 0.42; IQR medio 0.18. Extrapolación estricta: 1.32 millones de km² (0.17 millones idóneos).
- Cambio del área idónea frente al presente (IPSL / MIROC6 / MPI; **mediana de los 3 GCM**):

| Escenario | IPSL-CM6A-LR | MIROC6 | MPI-ESM1-2-HR | Mediana |
|---|---|---|---|---|
| SSP2-4.5 2041-2060 | −14.8 % | −3.7 % | −6.5 % | **−6.5 %** |
| SSP2-4.5 2061-2080 | −20.1 % | −2.1 % | −7.9 % | **−7.9 %** |
| SSP5-8.5 2041-2060 | −22.0 % | −3.7 % | −13.2 % | **−13.2 %** |
| SSP5-8.5 2061-2080 | −37.4 % | −7.6 % | −21.5 % | **−21.5 %** |

- **El área idónea se reduce en los 12 escenarios**, más con SSP5-8.5 y hacia 2061-2080. IPSL es el GCM más extremo (mayor sensibilidad climática).
- La extrapolación crece en el futuro: de 1.3 a 2.1-9.0 millones de km² (9.0 con IPSL SSP5-8.5 2061-2080). Parte del área idónea futura está en extrapolación (0.3-3.2 millones de km²), así que esas zonas se interpretan con cautela.
- **Colinealidad futura del set2** (Feng et al. 2019, D7): |r| máx. 0.75-0.80, VIF máx. 2.9-4.2. Solo MIROC6 SSP5-8.5 2061-2080 llega a |r| = 0.801, apenas por encima de 0.8. La estructura de correlación se mantiene casi igual.

### Auditoría de la reducción de *M. roreri* en M1 (2026-12-06/07)
- **Hallazgo central revisado: la dirección del cambio futuro de *M. roreri* no es robusta, porque depende de M y del background. Lo más consistente es un leve aumento del cacao.**
- **Cifra para el artículo**: cambio del área del **mapa de consenso** (mediana celda a celda de los 3 GCM, binarizada con el umbral del presente), con el rango por GCM. Es el mapa que usan el riesgo y el cruce con el MOP. M1: −8.0 / −8.1 / −12.4 / −22.4 % (SSP2-4.5 2041, SSP2-4.5 2061, SSP5-8.5 2041, SSP5-8.5 2061). La tabla de arriba da la mediana de los 3 cambios por GCM (−6.5 a −21.5 %); no coinciden porque la mediana de los mapas no es el mapa de la mediana. Script: `scripts/05b_cambio_ensamble.R` → `outputs/tables/cambio_area_ensamble.csv`.
  - M2: +7.4 / +10.6 / +9.9 / +16.3 %.
  - Cacao: +4.6 / +7.5 / +6.4 / +11.0 %. **Con MIROC6 el cacao cambia −1.3, −0.9, −0.6 y +2.4 %**: el aumento no se da en todos los GCM.
- **MOP** (`scripts/07c_extrapolacion_M1.R` → `extrapolacion_M1_perdida_retroceso.csv`):
  - Sin extrapolación (en ≥ 1 GCM, ni en el presente ni en el futuro), el área de M1 cambia −8.7 / −6.8 / −8.4 / −8.6 %.
  - En SSP5-8.5 2061-2080, el 78 % de la pérdida y el 82 % del retroceso están en extrapolación, y las celdas sin extrapolación son el 40 % del área.
  - Por GCM, el cambio es negativo en todos (−24.0 a −2.3 %).
- **Clamping** (`CLAMP=1` en `05_proyecciones.R`; recorte manual de cada variable al rango de presencias + background; `predict.glmnet_mx` tiene `clamp = FALSE` por omisión, así que la proyección principal no tiene clamping):
  - Se verificó que se aplicó: la mediana cambia hasta 0.14 en las celdas extrapoladas (diferencia absoluta media 0.015-0.035).
  - Casi todo el cambio ocurre por debajo del umbral. En SSP5-8.5 2061-2080 cruzan el umbral 56-524 celdas por GCM, todas de apto a no apto.
  - El cambio de área difiere ≤ 0.1 punto porcentual del original.
- **Background con sesgo** (`BG_SESGO=1`; seleccionados set1 l rm 2, set1 l rm 3, set3 l rm 1, todos sin bio14). Umbral 0.264; presente 14.42 millones de km² (91 % del Neotrópico).
  - Consenso +3.5 / +4.0 / +4.4 / +5.8 %; por GCM +0.8 a +6.7 %, positivo en los 12.
  - Sin extrapolación: +3.2 / +3.3 / +3.7 / +5.8 % (`extrapolacion_M1_bgsesgo_perdida_retroceso.csv`).
  - `scripts/05c_contribucion_bgsesgo.R` (modelo completo, una variable futura a la vez): el aumento viene de la temperatura, con bio1 en set1 (solo bio1: +2.6 a +5.7 %) y bio6 en set3 (solo bio6: +3.2 a +6.9 %). La caída de bio3 lo compensa en parte (solo bio3: −0.1 a −8.6 %); bio13, bio2 y bio17 aportan poco.
- **Con sesgo + clamping** (`BG_SESGO=1 CLAMP=1`; la primera corrida se cortó por falta de memoria con 4 de 13 escenarios, y la segunda terminó en 32 min el 2026-12-07):
  - Presente: 14.46 millones de km² (umbral 0.264).
  - El área **aumenta** en los 12 escenarios: por GCM, +0.8 a +5.7 %; consenso +3.3 / +3.8 / +4.1 / +5.4 %; sin extrapolación +3.2 / +3.3 / +3.7 / +5.8 % (`extrapolacion_M1_bgsesgo_clamp_perdida_retroceso.csv`).
  - El clamping solo modera un poco el aumento: la dirección no cambia.

### Resultados de *M. roreri* en M2 (comparación; sin MOP; 2026-12-06)
- 5 seleccionados (set1 l rm 3; set2 lq rm 4, q rm 2 y 3; set1 q rm 4), 50 ajustes. Umbral 0.506. Presente: **9.19 millones de km²** idóneos.
- Cambio del área idónea (IPSL / MIROC6 / MPI; mediana): SSP2-4.5 2041-2060 +6.2 / +9.8 / +7.7 (**+7.7 %**); SSP2-4.5 2061-2080 +9.7 / +14.3 / +9.4 (**+9.7 %**); SSP5-8.5 2041-2060 +8.4 / +14.5 / +8.9 (**+8.9 %**); SSP5-8.5 2061-2080 +15.9 / +22.3 / +12.6 (**+15.9 %**).
- **La dirección del cambio depende de M**: con M1 (principal) el área idónea **se reduce** en los 12 escenarios; con M2 **aumenta** en los 12. Interpretación (para discutir): los seleccionados de M2 son lineales o casi (2 parámetros), sin la respuesta unimodal de M1 a bio14 y bio3, así que extrapolan monótonamente hacia los climas más cálidos. Con discriminación tan baja (AUC de evaluación ~0.5) y sin MOP en M2, **la tendencia futura no es robusta a la elección del área de calibración**. Es una limitación central para el artículo y para la exposición. Refuerza la importancia de M (Barve et al. 2011) y de reportar el MOP.
- **MOP de M2** (opcional; 2026-12-06, 117 min con 1 proceso, tras un corte por memoria con 2). Referencia: background de M2.
  - Extrapolación estricta en el presente: 0.87 millones de km² (0.09 idóneos).
  - Extrapolación en el futuro: 1.7-10.8 millones de km². El **área idónea en extrapolación** es de 0.9-8.9 millones de km², frente a 0.3-3.2 en M1. Con IPSL SSP5-8.5 2061-2080, 8.9 de los 10.65 millones de km² idóneos están en extrapolación.
  - **El aumento del área idónea en M2 ocurre sobre todo en climas fuera del rango de calibración.** M2 es más pequeña y menos diversa climáticamente que M1, y sus modelos lineales extrapolan monótonamente. Esto apoya usar M1 como principal y tomar la tendencia de M2 con mucha cautela.
  - Colinealidad futura en M2: |r| ≤ 0.69. `outputs/tables/proyecciones_mroreri_M2.csv` actualizado.

### Plan original
- Modelo(s) seleccionado(s) en la Fase 4, con 10 réplicas bootstrap; mapa de la **mediana** de las réplicas (plan del autor).
- **Varios seleccionados** (p. ej. M1 con franjas en la prueba: 5 con ΔAICc ≤ 2): se combinan con la **mediana de sus predicciones** (criterio propio; decisión del autor, 2026-12-05).
- Proyección al clima actual y a los 12 escenarios CMIP6 (3 GCM × 2 SSP × 2 periodos) **sin clamping** (plan del autor), con análisis **MOP** de extrapolación (Owens et al. 2013, *Ecol. Model.* 263:10-18; cita aprobada por el autor).
- Revisar el cambio de la colinealidad de los sets con las capas CMIP6, porque la estructura de correlación puede cambiar en el futuro (ítem D7 de Feng et al. 2019, *Nat. Ecol. Evol.*).
- Antes de proyectar: descargar el clima futuro (`02_variables.R futuro`, 12 archivos de ~440 MB) en el equipo nuevo.

## Fase 6 — Espacio ambiental, dualidad de Hutchinson (`scripts/06_espacio_ambiental.R`)

### Implementación y resultados (2026-12-06)
- `ntbox` 0.7.2 instalado desde GitHub (luismurao/ntbox; sin código compilado, dependencias como binarios de CRAN). Registrado en `renv.lock`. Elipsoides con `ntbox::cov_center` (MVE, nivel 0.95; el nivel es criterio propio, pendiente de revisión del autor).
- **Variables**: las comunes a los seleccionados serían solo bio6 y bio2 (*M. roreri* M1: set2; *T. cacao*: set3), menos de 3. Se usa la **unión de los dos sets** (bio12, bio14, bio6, bio2, bio3, bio13, bio17, bio4): **criterio propio, pendiente de revisión del autor**.
- PCA estandarizada sobre el fondo común (background de M1 + background de Mtc, 20 000 puntos). Varianza explicada: PC1 57.3 %, PC2 14.9 %, PC3 13.3 % (85.5 %). Presencias: *M. roreri* 31 (todas las de 5 km, no solo las de M1; criterio propio) y *T. cacao* 2 412.
- **Elipsoides** (PC1-3; Jaccard por Monte Carlo con 100 000 puntos; Qiao et al. 2017):

| Análisis | Vol. *M. roreri* | Vol. *T. cacao* | Razón | Jaccard | Fracción del elipsoide de *M. roreri* dentro del de *T. cacao* | Presencias de *M. roreri* dentro del elipsoide de *T. cacao* |
|---|---|---|---|---|---|---|
| Todas (31) | 68.2 | 180.9 | 0.38 | **0.33** | 0.89 | 100 % |
| Sin *T. bicolor* (30) | 70.2 | 175.1 | 0.40 | 0.34 | 0.88 | 100 % |

- **Modelo nulo, versión final** (auditoría, 2026-12-06; `scripts/06b_modelo_nulo_1000.R` → `outputs/tables/modelo_nulo_1000.csv`, que reemplaza a `modelo_nulo.csv`): 1000 muestras de 31 presencias de *T. cacao*; p bilateral = 2(k + 1)/(n + 1), con k = réplicas al menos tan extremas en el lado más extremo (p mínimo 0.002).
  - La media de *M. roreri* difiere de la del cacao en:
    - **bio3** (82.7 frente a 76.2 %; más isotermal): p = 0.002 (0.002 sin *T. bicolor*);
    - **bio4** (66 frente a 94; menos estacional): p = 0.006 (0.010 sin *T. bicolor*);
    - **bio2** (10.2 frente a 9.5 °C): p = 0.016 (0.026 sin *T. bicolor*);
    - **bio13** (285 frente a 334 mm; menos lluvia en el mes más húmedo): p = 0.022 (0.018 sin *T. bicolor*).
  - **No difiere en bio14** (p = 0.725; 0.937 sin *T. bicolor*), bio17, bio12 ni bio6. La DE es menor en bio13 (p = 0.038; 0.018 sin *T. bicolor*).
  - **Las cuatro diferencias se mantienen sin *T. bicolor*.**
  - **Corrección**: con 100 réplicas y sin el + 1 se había escrito que bio2 dejaba de ser significativa sin *T. bicolor* (p = 0.06). Era ruido de Monte Carlo. También era inválida la forma "0 de 100 réplicas (p ≤ 0.01)", porque el mínimo bilateral con 100 réplicas es ≈ 0.02.
- **Lectura conjunta con la prueba de bio14 de la Fase 4** (como pidió el autor): ambos análisis coinciden. *M. roreri* ocupa un **subconjunto no aleatorio** del nicho del cacao: el más isotermal, menos estacional y sin los meses extremadamente lluviosos (bio13). **bio14 no distingue** al patógeno del hospedero, en línea con que su respuesta en el modelo con background uniforme reflejaba el contraste con la Amazonía y no al patógeno. El nicho de *M. roreri* queda casi completamente dentro del del cacao (89 %; todas sus presencias dentro), con un volumen de ~38 %. Es coherente con un parásito obligado restringido por el hospedero, con una restricción climática adicional. La sensibilidad sin *T. bicolor* no cambia esta lectura (con 1000 réplicas se mantienen las cuatro variables).
- Figuras: `outputs/figs/elipsoides_3d.png`, `outputs/figs/modelo_nulo.png` (rehecha con 1000 réplicas). Tablas: `elipsoides_jaccard.csv`, `modelo_nulo_1000.csv`, `pca_cargas_fase6.csv`.

### Plan original
- **Elipsoides de volumen mínimo** de *M. roreri* y *T. cacao* (como la Fig. 3 de Ramírez-Gil et al. 2021) en los 3 primeros componentes de **una sola PCA** sobre un fondo común a ambas especies, con las variables comunes a los modelos seleccionados. Volumen de cada elipsoide e índice de Jaccard de su traslape (Qiao et al. 2017). Con `ntbox` en R (por instalar).
- **Modelo nulo** (como la Fig. 2 de Ramírez-Gil et al. 2021): 100 muestras aleatorias de registros de *T. cacao* del mismo tamaño que las presencias de *M. roreri*; por variable común, histograma de las medias nulas con la media y la desviación estándar reales de *M. roreri*. Hipótesis nula: el patógeno cae al azar dentro del nicho del cacao.
- El modelo nulo contra *T. cacao* debe **interpretarse junto con la prueba de bio14 de la Fase 4** (background uniforme frente a background con sesgo de *T. cacao*): ambos preguntan si el patógeno ocupa una parte no aleatoria del ambiente del hospedero o si su respuesta refleja la distribución del cacao (decisión del autor, 2026-12-05).
- **Sensibilidad a la presencia sobre *T. bicolor*** (Loreto, Perú; ver Fase 1): repetir el modelo nulo y los elipsoides contra *T. cacao* con y sin ese punto, y reportar si cambian las conclusiones (decisión del autor, 2026-12-05).
- **Clasificación de variables** (Hutchinson; Cuervo 2020):

| Variable | Clase | Respaldo |
|---|---|---|
| Temperatura (bio1-bio7) | scenopoética directa | Hutchinson; Cuervo 2020 |
| Precipitación (bio12-bio17) | scenopoética indirecta, proxy de humedad | criterio propio (WorldClim no tiene humedad relativa; ver Fase 2) |
| Elevación | indirecta (actúa a través de la temperatura); refuerza su exclusión de los sets | Hutchinson; Cuervo 2020 |
| *T. cacao* | bionómica (recurso) | Hutchinson; Cuervo 2020 |

## Fase 7 — Componente B del BAM: modelo de *T. cacao* y mapa de riesgo
- Modelo de *T. cacao* con el mismo flujo que *M. roreri* (Fases 1 a 5), con M simulada con grinnell.

### *T. cacao* — Fase 1, presencias (`scripts/01b_datos_tcacao.R`, 2026-12-05)
- Descarga GBIF 0012519-261118162104854 (DOI 10.15468/dl.skvdtj; 10 048 registros; ver `data/raw/gbif_descarga_tcacao.txt`). No requiere credenciales: usa la descarga existente.
- Mismo criterio y orden que *M. roreri*: `cc_val`; sin FOSSIL_SPECIMEN ni LIVING_SPECIMEN (para el cacao, los LIVING_SPECIMEN son jardines botánicos y colecciones vivas; no hay excepción como la de CMCL); `cc_zero`; caja de América tropical; incertidumbre ≤ 5 km (NA conservados); `cc_cen`, `cc_cap`, `cc_inst`; mar (GADM + 2 km); > 2000 m en el DEM; duplicados de coordenadas. No aplican el filtro de ADN ambiental ni las exclusiones manuales de *M. roreri*.
- Resultado de la limpieza (`outputs/tables/bitacora_limpieza_tcacao.csv`): 10 048 → **6 032** coordenadas únicas (`data/processed/tcacao_limpio.csv`). Mayores pérdidas: fuera de la caja tropical 1 255 (cacao cultivado fuera del Neotrópico), duplicados 2 074, incertidumbre > 5 km 294, capitales 169, LIVING/FOSSIL 166. Por país: Colombia 2 400, Costa Rica 751, Ecuador 507, Brasil 477, México 391, Perú 275.
- **Adelgazamiento: un registro por celda de 2.5′** (~5 km, la resolución de las capas), elegido al azar con `set.seed(2026)` tras ordenar por coordenada. **Criterio propio** (decisión del autor, 2026-12-05), equivalente en escala al adelgazamiento a 5 km de *M. roreri*. Motivo: `spThin` no cabe en memoria con 6 032 registros (matriz de distancias de ~280 MB y copias; falló por memoria el 2026-12-05). Salida: `data/processed/tcacao_celda2.5m.csv`. Diferencia con *M. roreri*: spThin garantiza ≥ 5 km entre registros; una celda por registro permite registros a menos de 5 km si están en celdas vecinas.
- **Antes de grinnell para el cacao**: estimar memoria y tiempo con ese número de presencias y avisar al autor si no cabe (decisión del autor, 2026-12-05).

### *T. cacao* — Fase 3, M (`scripts/03b_M_tcacao.R`, 2026-12-06)
- Estimación previa (1 réplica × 2 eventos): 0.1 min y ~0.6 GB, así que cabe y se usa **grinnell** (no hizo falta el respaldo de ecorregiones). Mismos parámetros que M1 de *M. roreri*: kernel lognormal, sdlog 1.0 píxeles de 10′, 4 dispersores, 25 eventos, 10 réplicas, umbrales de 5 %, `starting_proportion` 0.5, mismas 10 variables de la PCA.
- Resultado (1.2 min): **Mtc_grinnell, 14.34 millones de km²**, con 2 409 de 2 416 presencias dentro. Cubre casi toda la tierra del área de estudio, coherente con la amplia distribución del cultivo. `data/processed/Mtc_grinnell.gpkg`.
- Background: 10 000 puntos al azar en Mtc (`data/processed/background_Mtc_grinnell.csv`).
- Colinealidad de los 3 sets en ese background (`outputs/tables/colinealidad_background_tcacao.csv`): set1 0.61 / 1.79; set2 0.73 / 2.79; set3 0.68 / 2.36 (|r| máx. / VIF máx.). Los 3 cumplen.
- Calibración: misma partición (franjas, calibración 1 y 3, evaluación 2 y 4) y misma selección en tres pasos. Prueba reducida: 2 405 presencias en Mtc con datos completos (601/601/602/601 por franja), 2.1 min para 12 candidatos.

### *T. cacao* — Fase 4, calibración (`ESPECIE=tcacao PARTICION=franjas`, 2026-12-06, 7.4 min con 3 procesos)
- Paso 1: 126 de 126 con pROC p < 0.05. Paso 2: **ningún candidato llega a ≤ 5 % de omisión**, así que se aplica la tolerancia de kuenm2 (mínima + 0.01 → omisión ≤ 0.081, regla fijada): 28 pasan. Paso 3: **1 seleccionado**.
- Seleccionado: **set3 (bio13, bio17, bio6, bio4, bio2), features lp, rm 0.1, 15 parámetros**; pROC AUC ratio 1.07; omisión 5 % = 0.081 y 10 % = 0.117; AUC cal / eval 0.83 / 0.59; Boyce 0.97; TSS 0.05. Matriz de confusión en las franjas de evaluación: VP 1 119, FN 83 (sensibilidad 0.93), especificidad sobre el background 0.12. Tablas: `outputs/tables/*_tcacao_franjas.csv`.
- Lectura: con 2 405 presencias la omisión de 5 % es difícil de cumplir en transferencia espacial entre franjas. El seleccionado es mucho más complejo que los de *M. roreri* (15 frente a 2-3 parámetros; rm 0.1), algo esperable con un n 80 veces mayor. La especificidad baja (0.12) refleja que la M del cacao cubre casi toda el área de estudio y el cultivo está muy extendido. Boyce alto (0.97): la idoneidad predicha ordena bien las presencias de evaluación.

### *T. cacao* — Fase 5, modelo final y proyecciones (`ESPECIE=tcacao MOP=0`, 2026-12-06, 21 min; sin MOP)
- 1 seleccionado × 10 réplicas bootstrap; umbral de 5 % de omisión = **0.287**. Presente: **10.13 millones de km²** idóneos; IQR medio 0.016 (muy estable con n = 2 405).
- Cambio del área idónea (IPSL / MIROC6 / MPI; mediana): SSP2-4.5 2041-2060 +8.3 / −1.3 / +5.2 (**+5.2 %**); SSP2-4.5 2061-2080 +10.9 / −0.9 / +8.1 (**+8.1 %**); SSP5-8.5 2041-2060 +11.0 / −0.6 / +6.7 (**+6.7 %**); SSP5-8.5 2061-2080 +17.8 / +2.4 / +9.7 (**+9.7 %**). Aumento leve en el cultivo; MIROC6 casi sin cambio.
- Colinealidad futura del set3: |r| máx. 0.59-0.71, VIF ≤ 2.5. Estable.
- **MOP del cacao** (opcional; 2026-12-06, 1 proceso). Claude Code cortó la corrida por falta de memoria después de escribir los 13 MOP; las tablas se completaron en una segunda corrida que solo leyó los archivos (0.9 min). Referencia: background de Mtc.
  - Extrapolación estricta en el presente: 0.40 millones de km² (0.01 idóneos).
  - Futuro: 0.5-5.6 millones de km²; área idónea en extrapolación 0.06-5.0 millones de km². El máximo es IPSL SSP5-8.5 2061-2080: 5.0 de 11.9 millones de km² idóneos.
  - Con MPI y MIROC6 en 2041-2060 la extrapolación es poca (≤ 0.3 millones de km² idóneos). El aumento del cacao con IPSL depende en parte de la extrapolación.
- Tablas: `outputs/tables/proyecciones_tcacao_Mtc.csv`, `colinealidad_futuro_tcacao_Mtc.csv`; rásters en `outputs/rasters/tcacao/Mtc/`.
- **Mapa de riesgo por suma de mapas binarios**, adaptado a dos especies; se describe como "adaptado de Ramírez-Gil et al. 2021, Fig. 4" (decisión del autor, 2026-12-05, fijada antes de ver los resultados porque no es posible consultar al profesor). La ausencia del tercer modelo (patógeno sobre otros hospederos) se justifica con el conteo de la sección Exploratorio: 1 localidad a 5 km.

| Código | Categoría | Definición |
|---|---|---|
| 0 | sin hospedero | *T. cacao* no apto |
| 1 | riesgo bajo | *T. cacao* apto, *M. roreri* no apto |
| 2 | riesgo actual (presente) / riesgo persistente (futuro) | cacao apto; *M. roreri* apto en el presente (y, en el futuro, también en el escenario) |
| 3 | riesgo nuevo (solo futuro) | cacao apto; *M. roreri* apto solo en el futuro |
| 4 | riesgo en retroceso (solo futuro) | cacao apto; *M. roreri* apto en el presente pero no en el futuro |

Categorías redefinidas por el autor el 2026-12-06 (criterio propio, adaptado de Ramírez-Gil et al. 2021, Fig. 4): antes el código 2 futuro usaba solo *M. roreri* del presente y no existía el 4. El presente conserva los códigos 0-2. En el futuro, 1 = *M. roreri* no apto ni en el presente ni en el futuro.

### Mapa de riesgo (`scripts/07_riesgo.R`, 2026-12-06)
- Binarios con el umbral de 5 % de cada especie (*M. roreri* M1: 0.335; *T. cacao*: 0.287). Futuros: mediana de la idoneidad de los 3 GCM, binarizada con el umbral del presente. En cada escenario futuro el hospedero es el del escenario.
- Áreas con las categorías del 2026-12-06 (millones de km² y % del Neotrópico; Colombia en miles de km² y %; `outputs/tables/riesgo_areas.csv`):

| Escenario | Sin hospedero | Riesgo bajo | Actual / persistente | Nuevo | En retroceso | Colombia: actual / persistente | Colombia: nuevo | Colombia: en retroceso |
|---|---|---|---|---|---|---|---|---|
| Presente | 5.72 (36.1 %) | 2.28 (14.4 %) | 7.85 (49.5 %) | — | — | 1 038 (89.4 %) | — | — |
| SSP2-4.5 2041-2060 | 5.26 (33.1 %) | 2.34 (14.8 %) | 7.47 (47.1 %) | 0.13 (0.8 %) | 0.66 (4.2 %) | 964 (83.0 %) | 5 (0.4 %) | 70 (6.0 %) |
| SSP5-8.5 2041-2060 | 5.07 (32.0 %) | 2.42 (15.3 %) | 6.97 (44.0 %) | 0.16 (1.0 %) | 1.23 (7.8 %) | 926 (79.8 %) | 14 (1.2 %) | 96 (8.2 %) |
| SSP2-4.5 2061-2080 | 4.96 (31.3 %) | 2.45 (15.5 %) | 7.49 (47.2 %) | 0.13 (0.8 %) | 0.83 (5.2 %) | 961 (82.7 %) | 6 (0.5 %) | 74 (6.3 %) |
| SSP5-8.5 2061-2080 | 4.61 (29.1 %) | 2.51 (15.9 %) | 6.20 (39.1 %) | 0.21 (1.3 %) | 2.33 (14.7 %) | 817 (70.4 %) | 21 (1.8 %) | 202 (17.4 %) |

- Lectura: con el clima actual, casi la mitad del Neotrópico (y ~89 % de Colombia) tiene hospedero apto y clima apto para el patógeno. En el futuro el riesgo persistente baja (Colombia: 70-83 %) y el riesgo en retroceso (4-15 %; Colombia 6-17 %) supera al nuevo (0.8-1.3 %; Colombia 0.4-1.8 %). El retroceso se concentra en la Amazonía central y el sur de la Amazonía, con manchas en el oriente de Colombia; el riesgo nuevo, en Centroamérica y Yucatán, el piedemonte andino y el oriente de Brasil. La baja especificidad del modelo de *M. roreri* (Fase 4) infla el riesgo actual; el mapa indica idoneidad climática conjunta, no presencia de la enfermedad.
- Figura: `outputs/figs/riesgo.png`; rásters en `outputs/rasters/riesgo/`.
- Observación (2026-12-06): como el código 2 futuro usa *M. roreri* del presente, incluye celdas donde el patógeno deja de ser apto en el escenario: 0.66-2.33 millones de km² (8-27 % del código 2; Colombia 70-202 mil km², 7-20 %; el máximo con SSP5-8.5 2061-2080). El autor decidió separarlas como código 4, "riesgo en retroceso" (ver la tabla de categorías).
- Auditoría (2026-12-07): las categorías futuras usan M1 con background uniforme. Con el background con sesgo el patógeno ganaría área, así que el predominio del retroceso sobre el riesgo nuevo **no es robusto**. En SSP5-8.5 2061-2080, el 82 % del retroceso está en extrapolación (ver Fase 5, "Auditoría").

### Mapa continuo de idoneidad conjunta (`scripts/07b_riesgo_continuo.R`, 2026-12-06)
- **Criterio propio, pendiente de revisión del autor.** Presente: mínimo de las idoneidades cloglog de *M. roreri* (M1) y *T. cacao* (Mtc) como principal (la especie menos idónea limita el riesgo; misma escala 0-1), y su producto como alternativa (idoneidad conjunta si son independientes). Clases de la tabla: 0-0.25, 0.25-0.5, 0.5-0.75, 0.75-1.
- Mínimo: Neotrópico 36.8 / 44.9 / 18.0 / 0.3 % por clase; Colombia 5.0 / 61.5 / 30.3 / 3.2 %. Producto: Neotrópico 67.3 / 31.5 / 1.1 / 0.04 %; Colombia 25.4 / 64.7 / 9.4 / 0.5 %.
- Lectura: el 89 % de Colombia en riesgo actual (binario) corresponde sobre todo a idoneidad conjunta intermedia. Las zonas más altas están en los Andes colombianos, Panamá y Costa Rica, y el sur de Venezuela; la costa pacífica de Colombia es baja.
- Figura: `outputs/figs/finales/fig10_riesgo_continuo.png`; tabla `outputs/tables/riesgo_continuo_areas.csv`; ráster `outputs/rasters/riesgo/riesgo_continuo_presente.tif` (capas `minimo` y `producto`).
- Discusión: hipótesis del ruido eltoniano (Peterson et al. 2011) y por qué con un hospedero obligado lo biótico sí importa a escala geográfica; comparar con Másmela-Mendoza 2019 (*Agron. Mesoam.* 30(3)) y Plasencia-Vázquez et al. 2022 (*Terra Latinoamericana* 40).

## Exploratorio — tercer modelo: *M. roreri* sobre hospederos distintos de *T. cacao*
**Conteo (2026-12-05; solo reporte, sin modelar).** Hospedero según `associatedTaxa` verbatim (API de GBIF) en los 148 registros crudos: *T. cacao* 92, *T. grandiflorum* 5, *T. bicolor* 2, sin dato 49. Los 7 registros sobre otros hospederos son del dataset INSDC Host Organism Sequences (2016) y caen en **2 coordenadas**:

| Hospedero | Registros | Coordenada | Ubicación | Conjunto limpio | 5 km | ¿También *T. cacao* en la coordenada? |
|---|---|---|---|---|---|---|
| *T. grandiflorum* | 5 | −79.52, −2.55 | Ecuador (costa; GBIF no da provincia) | sí (la coordenada queda representada por el registro 3968715555, sobre *T. cacao*) | **no** | sí |
| *T. bicolor* | 2 | −73.43, −3.96 | Perú, Loreto (cerca de Iquitos; GBIF no da provincia) | sí (gbifID 3968712479) | **sí** | no |

- Localidades únicas sobre otros hospederos: **2 en el conjunto limpio, 1 en el de 5 km** (Perú, *T. bicolor*). La de Ecuador comparte coordenada con registros sobre *T. cacao*, así que no es una localidad exclusiva de otro hospedero.
- Nota: una de las 31 presencias del conjunto principal de 5 km (Perú, −73.43, −3.96) es de *M. roreri* sobre *T. bicolor*, no sobre *T. cacao*. Es coherente con el criterio de presencia de la Fase 1 (*Theobroma* o *Herrania*).

**Plan y criterio fijado de antemano** (autor): si hay 5 o más localidades, evaluar con el jackknife de Pearson et al. (2007, *J. Biogeogr.* 34:102-117), como hicieron Ramírez-Gil & Peterson (2019) con muestras pequeñas, y ajustar sus elipsoides en la PCA común de la Fase 6 (comparación tipo Fig. 3B: sobre cacao / sobre otros hospederos / todos). Se incluye como exploratorio si hay 5 o más localidades y p < 0.05; si no, se excluye y se menciona como limitación.
**Resultado del criterio**: 1 localidad a 5 km (2 en el conjunto limpio) < 5 → **no cumple; el tercer modelo se excluye y se menciona como limitación** (confirmado por el autor el 2026-12-05).
