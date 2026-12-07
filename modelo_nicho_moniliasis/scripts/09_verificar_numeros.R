# =============================================================================
# 09_verificar_numeros.R — Verifica que los números de outputs/RESUMEN_RESULTADOS.md y outputs/ODMAP.md
# coinciden con las tablas de outputs/tables/ (auditoría, 2026-12-06).
#
# Cada comprobación calcula un valor desde un CSV, lo formatea como aparece en el texto y busca ese texto
# (búsqueda literal) en el documento. Una FALLA significa que el texto esperado no está: o el número del
# documento está mal, o está escrito de otra forma; hay que revisarlo a mano.
# Límite: solo verifica las afirmaciones de la lista; no interpreta frases. Al final lista los números del
# RESUMEN que ninguna comprobación cubre, para revisarlos a mano.
#
# Uso (desde modelo_nicho_moniliasis/): Rscript scripts/09_verificar_numeros.R   (sale con código 1 si hay fallas)
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(terra)
})
stopifnot("Ejecuta desde la raíz del proyecto" = dir.exists("scripts"))
T <- function(f) read_csv(file.path("outputs/tables", f), show_col_types = FALSE)
DOC <- list(R = paste(readLines("outputs/RESUMEN_RESULTADOS.md", encoding = "UTF-8"), collapse = "\n"),
            O = paste(readLines("outputs/ODMAP.md", encoding = "UTF-8"), collapse = "\n"))

f0 <- function(x) formatC(x, format = "f", digits = 0, big.mark = " ")
f1 <- function(x) sprintf("%.1f", x); f2 <- function(x) sprintf("%.2f", x); f3 <- function(x) sprintf("%.3f", x)
mill <- function(x) f2(x / 1e6)                                 # millones de km², 2 decimales
mil  <- function(x) f0(x / 1e3)                                 # miles de km²
pct  <- function(x, d = 1) paste0(sprintf(paste0("%.", d, "f"), x), " %")
sg   <- function(x) paste0(ifelse(x < 0, "−", "+"), f1(abs(x)), " %")   # −6.5 % / +5.2 %
rng  <- function(a, b, fmt = f1) paste0(fmt(a), "-", fmt(b))

chk <- list()
add <- function(doc, texto, fuente) for (d in strsplit(doc, "")[[1]])
  chk[[length(chk) + 1]] <<- tibble(doc = d, texto = texto, fuente = fuente)

# Fase 1 --------------------------------------------------------------------------------------------
bl <- T("bitacora_limpieza.csv")
add("R", paste0(bl$n_restantes[1], " registros"), "bitacora_limpieza: descarga GBIF")
add("R", paste0(bl$n_restantes[!is.na(bl$paso) & bl$paso == 15], " registros limpios"), "bitacora_limpieza: limpios")
add("R", paste0(bl$n_restantes[!is.na(bl$paso) & bl$paso == 16], " presencias"), "bitacora_limpieza: 5 km")
add("R", paste0("10 km: ", bl$n_restantes[grepl("spThin 10 km", bl$filtro)]), "bitacora_limpieza: 10 km")
add("R", paste0("20 km: ", bl$n_restantes[grepl("spThin 20 km", bl$filtro)]), "bitacora_limpieza: 20 km")
add("R", f0(nrow(T("bitacora_limpieza_tcacao.csv"))), "bitacora_limpieza_tcacao: registros finales")

# Fase 3: área de las M ---------------------------------------------------------------------------
ar <- function(f) sum(expanse(vect(f), unit = "km")) / 1e6
add("R", f2(ar("data/processed/M1_grinnell.gpkg")), "M1_grinnell.gpkg: área (millones de km²)")
add("R", f2(ar(list.files("data/processed", "^Mtc_.*\\.gpkg$", full.names = TRUE)[1])), "Mtc: área (millones de km²)")

# Fase 4 ------------------------------------------------------------------------------------------
for (x in list(c("calibracion_M1_franjas.csv", "M1"), c("calibracion_M2_franjas.csv", "M2"),
               c("calibracion_Mtc_tcacao_franjas.csv", "Mtc"))) {
  d <- T(x[1])
  add("R", paste0("| ", sum(d$paso1_pROC), "/", nrow(d), " | "), paste(x[2], "pasan pROC"))
  add("R", paste0(" | ", sum(d$paso2_omision), if (x[2] == "Mtc") " (tolerancia" else " | "), paste(x[2], "pasan omisión"))
}
s <- T("seleccionados_franjas.csv") |> filter(adelgazamiento == "5km")
for (m in c("M1", "M2")) {
  sm <- filter(s, M == m)
  add("R", paste0(" | ", nrow(sm), " | "), paste(m, "seleccionados"))
  add("R", rng(min(sm$AUC_eval), max(sm$AUC_eval), f2), paste(m, "AUC eval"))
}
add("R", f2(mean(filter(s, M == "M1")$TSS)), "M1 TSS")
add("R", rng(min(filter(s, M == "M2")$TSS), max(filter(s, M == "M2")$TSS), f2), "M2 TSS")
add("R", f2(mean(filter(s, M == "M1")$especificidad_background)), "M1 especificidad")
s1 <- filter(s, M == "M1"); tc1 <- T("seleccionados_tcacao_franjas.csv")
add("O", paste0("pROC ratio ", f2(mean(s1$pROC_AUCratio_5)), "; omisión 5 % = ", max(s1$omision_5), "; AUC eval ",
                rng(min(s1$AUC_eval), max(s1$AUC_eval), f2), "; Boyce ", rng(min(s1$Boyce), max(s1$Boyce), f2), "; TSS ",
                f2(mean(s1$TSS)), "; sensibilidad ", f2(mean(s1$sensibilidad)), "; especificidad (bg) ",
                f2(mean(s1$especificidad_background))), "ODMAP: métricas M1")
add("O", paste0("pROC ratio ", f2(tc1$pROC_AUCratio_5), "; omisión 5 % = ", f3(tc1$omision_5), "; AUC eval ", f2(tc1$AUC_eval),
                "; Boyce ", f2(tc1$Boyce), "; TSS ", f2(tc1$TSS), "; sensibilidad ", f2(tc1$sensibilidad),
                "; especificidad (bg) ", f2(tc1$especificidad_background)), "ODMAP: métricas cacao")
tcs <- T("seleccionados_tcacao_franjas.csv")
add("RO", paste0(tcs$n_parametros, " parámetros"), "cacao n parámetros")
add("R", paste0("AUC eval 0.59"), "texto")  # se completa abajo
add("R", f2(tcs$AUC_eval), "cacao AUC eval"); add("R", f2(tcs$TSS), "cacao TSS")
add("R", sub(".*<= ", "≤ ", sub("\\s*\\(.*", "", T("calibracion_Mtc_tcacao_franjas.csv")$criterio_omision[1])), "cacao tolerancia")

# Fase 5 ------------------------------------------------------------------------------------------
P <- list(M1 = T("proyecciones_mroreri_M1.csv"), M2 = T("proyecciones_mroreri_M2.csv"), Mtc = T("proyecciones_tcacao_Mtc.csv"))
ESC <- c("ssp245_2041-2060", "ssp245_2061-2080", "ssp585_2041-2060", "ssp585_2061-2080")
for (m in names(P)) {
  p <- P[[m]]; pres <- filter(p, escenario == "presente")
  add("R", paste0("| ", f3(pres$umbral), " | ", mill(pres$area_idonea_km2), " |"), paste(m, "umbral y área presente"))
  add("O", mill(pres$area_idonea_km2), paste(m, "área presente"))
  med <- sapply(ESC, function(e) median(p$cambio_area_pct[grepl(e, p$escenario)]))
  add("R", paste(sg(med), collapse = ", ") |> sub(", ([^,]*)$", " y \\1", x = _), paste(m, "mediana de los cambios por GCM (versión anterior)"))
  fut <- filter(p, escenario != "presente")
  if (m == "M1") {
    add("R", paste0(f1(pres$area_extrapolacion_km2 / 1e6), " millones de km² en el presente"), "M1 MOP presente")
    add("R", paste0(f1(min(fut$area_extrapolacion_km2) / 1e6), " a ", f1(max(fut$area_extrapolacion_km2) / 1e6)), "M1 MOP futuro")
    add("R", paste0(f1(min(fut$area_idonea_en_extrapolacion_km2) / 1e6), "-", f1(max(fut$area_idonea_en_extrapolacion_km2) / 1e6), " en M1"),
        "M1 idóneo en extrapolación")
    add("R", paste0("hasta −", round(abs(min(fut$cambio_area_pct))), " %"), "M1 GCM más extremo")
  }
  if (m == "M2") {
    add("R", paste0(f1(min(fut$area_idonea_en_extrapolacion_km2) / 1e6), "-", f1(max(fut$area_idonea_en_extrapolacion_km2) / 1e6),
                    " millones de km²"), "M2 idóneo en extrapolación")
    i <- which.max(fut$area_idonea_en_extrapolacion_km2)
    add("R", paste0(f1(fut$area_idonea_en_extrapolacion_km2[i] / 1e6), " de ", f2(fut$area_idonea_km2[i] / 1e6)), "M2 máximo (idóneo en extrap. de idóneo)")
  }
  if (m == "Mtc") add("R", paste0(f2(min(fut$area_idonea_en_extrapolacion_km2) / 1e6), " a ", f1(max(fut$area_idonea_en_extrapolacion_km2) / 1e6)),
                      "cacao idóneo en extrapolación")
}
# Cambio del mapa de consenso (05b_cambio_ensamble.R): fila de la tabla y rangos del texto
sgn <- function(x) sub(" %", "", sg(x))
de_a <- function(a, b) paste0(sgn(a), " % a ", sg(b))      # "−8.0 % a −22.4 %"
ce <- T("cambio_area_ensamble.csv")
ce$esc <- paste(ce$ssp, ce$periodo, sep = "_")
P$M1_bgsesgo <- T("proyecciones_mroreri_M1_bgsesgo.csv")
for (m in c("M1", "M1_bgsesgo", "M2", "Mtc")) {
  d <- ce[ce$M == m, ][match(ESC, ce$esc[ce$M == m]), ]
  pres <- filter(P[[m]], escenario == "presente")
  add("R", paste0("| ", f3(pres$umbral), " | ", mill(pres$area_idonea_km2), " | ",
                  paste(sprintf("%s (%s a %s)", sg(d$cambio_mapa_mediana), sgn(d$min_gcm), sgn(d$max_gcm)), collapse = " | "), " |"),
      paste(m, "fila de la tabla de proyecciones (consenso y rango por GCM)"))
  cm <- d$cambio_mapa_mediana; fut <- filter(P[[m]], escenario != "presente")
  if (m == "M1") {
    add("RO", de_a(max(cm), min(cm)), "M1 consenso: rango")
    add("RO", de_a(max(fut$cambio_area_pct), min(fut$cambio_area_pct)), "M1 por GCM: rango")
  } else {
    add("RO", de_a(min(cm), max(cm)), paste(m, "consenso: rango"))
    if (m == "M1_bgsesgo") add("RO", de_a(min(fut$cambio_area_pct), max(fut$cambio_area_pct)), "M1 con sesgo por GCM: rango")
    if (m == "M1_bgsesgo") add("R", paste0(mill(pres$area_idonea_km2), " millones de km²"), "M1 con sesgo: área presente")
  }
}
mi <- filter(P$Mtc, grepl("MIROC6", escenario))
add("RO", paste0("MIROC6, ", de_a(min(mi$cambio_area_pct), max(mi$cambio_area_pct))), "cacao con MIROC6: rango")
# Clamping: diferencia máxima del cambio de área frente al original
cl <- T("proyecciones_mroreri_M1_clamp.csv")
add("R", paste0("como mucho ", f1(max(abs(cl$cambio_area_pct - P$M1$cambio_area_pct[match(cl$escenario, P$M1$escenario)]))), " punto"),
    "clamping: diferencia máxima del cambio de área")
# Background con sesgo + clamping
if (file.exists("outputs/tables/proyecciones_mroreri_M1_bgsesgo_clamp.csv")) {
  bc <- filter(T("proyecciones_mroreri_M1_bgsesgo_clamp.csv"), escenario != "presente")
  add("RO", paste0("por GCM, ", de_a(min(bc$cambio_area_pct), max(bc$cambio_area_pct))), "sesgo + clamping: rango por GCM")
  cc <- ce$cambio_mapa_mediana[ce$M == "M1_bgsesgo_clamp"]
  add("R", paste0("consenso ", de_a(min(cc), max(cc))), "sesgo + clamping: rango del consenso")
}
# Contribución de variables (05c_contribucion_bgsesgo.R)
cv <- T("contribucion_variables_bgsesgo_area.csv")
tt <- c(cv$solo_bio1_pct[!is.na(cv$solo_bio1_pct)], cv$solo_bio6_pct[!is.na(cv$solo_bio6_pct)])
add("R", de_a(min(tt), max(tt)), "sesgo: solo bio1 o bio6 (rango)")
b3 <- cv$solo_bio3_pct[!is.na(cv$solo_bio3_pct)]
add("R", de_a(max(b3), min(b3)), "sesgo: solo bio3 (rango)")

add("R", paste0("set2 |r| ≤ ", f2(max(T("colinealidad_futuro_mroreri_M1.csv")$max_abs_r))), "colinealidad futura M1")
add("R", paste0("set3 ≤ ", f2(max(T("colinealidad_futuro_tcacao_Mtc.csv")$max_abs_r))), "colinealidad futura cacao")

# Fase 6 ------------------------------------------------------------------------------------------
ej <- T("elipsoides_jaccard.csv")
for (i in 1:2) add("R", paste0(" | ", f2(ej$razon_volumen[i]), " | ", f2(ej$jaccard[i]), " | ",
                               round(100 * ej$fraccion_mroreri_dentro_de_tcacao[i]), " % | ",
                               round(100 * ej$presencias_mroreri_dentro_elipsoide_tcacao[i]), " % |"), paste("elipsoides fila", i))
nl <- T("modelo_nulo_1000.csv")
for (i in seq_len(nrow(nl))) if (nl$p_media[i] < 0.05 || nl$variable[i] == "bio14")
  add("R", paste0(nl$variable[i], " ", if (nl$analisis[i] == "todas las presencias") "" else "sin T. bicolor ",
                  "(p = ", f3(nl$p_media[i]), ")"), paste("modelo nulo 1000:", nl$analisis[i], nl$variable[i]))

# Fase 7 ------------------------------------------------------------------------------------------
ra <- T("riesgo_areas.csv")
lab <- c(presente = "Presente", `ssp245_2041-2060` = "SSP2-4.5 2041-2060", `ssp585_2041-2060` = "SSP5-8.5 2041-2060",
         `ssp245_2061-2080` = "SSP2-4.5 2061-2080", `ssp585_2061-2080` = "SSP5-8.5 2061-2080")
for (e in names(lab)) {
  d <- filter(ra, escenario == e); cel <- function(c, col) {
    x <- d[d$codigo == c, ]; if (!nrow(x)) return("—")
    if (col == "t") paste0(mill(x$area_km2), " (", pct(x$pct), ")") else paste0(mil(x$area_colombia_km2), " (", pct(x$pct_colombia), ")")
  }
  add("R", paste0("| ", lab[[e]], " | ", paste(sapply(0:4, cel, col = "t"), collapse = " | "), " |"), paste("riesgo Neotrópico", e))
  add("R", paste0("| ", lab[[e]], " | ", paste(sapply(0:4, cel, col = "c"), collapse = " | "), " |"), paste("riesgo Colombia", e))
}
fu <- filter(ra, escenario != "presente")
add("RO", paste0(rng(min(fu$pct[fu$codigo == 4]), max(fu$pct[fu$codigo == 4])), " %"), "retroceso Neotrópico (rango)")
add("RO", paste0(rng(min(fu$pct_colombia[fu$codigo == 4]), max(fu$pct_colombia[fu$codigo == 4])), " %"), "retroceso Colombia (rango)")
add("RO", paste0(rng(min(fu$pct[fu$codigo == 3]), max(fu$pct[fu$codigo == 3])), " %"), "riesgo nuevo Neotrópico (rango)")
add("RO", paste0(rng(min(fu$pct_colombia[fu$codigo == 3]), max(fu$pct_colombia[fu$codigo == 3])), " %"), "riesgo nuevo Colombia (rango)")
rc <- T("riesgo_continuo_areas.csv") |> filter(metodo == "minimo")
bajo <- function(z) sum(rc$pct[rc$zona == z & rc$clase %in% c("0-0.25", "0.25-0.50")])
alto <- function(z) rc$pct[rc$zona == z & rc$clase == "0.75-1"]
add("R", paste0(f1(bajo("Neotropico")), " % del Neotrópico"), "continuo: Neotrópico < 0.5")
add("R", paste0(f1(alto("Neotropico")), " %"), "continuo: Neotrópico >= 0.75")
add("R", paste0(f1(bajo("Colombia")), " %"), "continuo: Colombia < 0.5")
add("R", paste0(f1(alto("Colombia")), " %"), "continuo: Colombia >= 0.75")

# Auditoría: extrapolación ----------------------------------------------------------------------
if (file.exists("outputs/tables/extrapolacion_M1_perdida_retroceso.csv")) {
  ex <- T("extrapolacion_M1_perdida_retroceso.csv")
  e1 <- filter(ex, grepl(">= 1", tipo)); g <- filter(ex, tipo == "por GCM")
  add("R", paste0(sg(min(e1$cambio_area_sin_extrap_pct)) |> sub(" %", "", x = _), " % a ",
                  sg(max(e1$cambio_area_sin_extrap_pct))), "sin extrapolación (>= 1 GCM): rango")
  add("R", paste0(sg(min(g$cambio_area_sin_extrap_pct)) |> sub(" %", "", x = _), " % a ",
                  sg(max(g$cambio_area_sin_extrap_pct))), "sin extrapolación por GCM: rango")
  x <- filter(e1, escenario == "ssp585_2061-2080")
  add("R", paste0(round(x$perdida_en_extrap_pct), " % de la pérdida"), "SSP5-8.5 2061-2080: pérdida en extrapolación")
  add("R", paste0(round(x$retroceso_en_extrap_pct), " % del retroceso"), "SSP5-8.5 2061-2080: retroceso en extrapolación")
  add("R", paste0("son solo el ", round(x$celdas_sin_extrap_pct_area), " % del área"), "SSP5-8.5 2061-2080: celdas sin extrapolación")
  add("R", paste0("se queda en ", sg(x$cambio_area_sin_extrap_pct)), "SSP5-8.5 2061-2080: cambio sin extrapolación")
}
if (file.exists("outputs/tables/extrapolacion_M1_bgsesgo_perdida_retroceso.csv")) {
  e2 <- filter(T("extrapolacion_M1_bgsesgo_perdida_retroceso.csv"), grepl(">= 1", tipo))
  add("R", de_a(min(e2$cambio_area_sin_extrap_pct), max(e2$cambio_area_sin_extrap_pct)), "sesgo sin extrapolación: rango")
}

chk <- bind_rows(chk) |> filter(fuente != "texto")
chk$ok <- mapply(function(d, t) grepl(t, DOC[[d]], fixed = TRUE), chk$doc, chk$texto)
options(width = 220)
cat(sprintf("\n%d comprobaciones: %d OK, %d FALLA\n\n", nrow(chk), sum(chk$ok), sum(!chk$ok)))
if (any(!chk$ok)) { cat("FALLAS (texto esperado que no está en el documento):\n"); print(as.data.frame(chk[!chk$ok, c("doc", "fuente", "texto")]), row.names = FALSE) }
write_csv(chk, "outputs/tables/verificacion_numeros.csv")

# Números del RESUMEN que ninguna comprobación cubre (revisión manual)
lineas <- readLines("outputs/RESUMEN_RESULTADOS.md", encoding = "UTF-8")
nums <- unique(unlist(regmatches(lineas, gregexpr("[0-9]+(\\.[0-9]+)?", lineas))))
nums <- nums[nchar(nums) >= 3 & !grepl("^(19|20)[0-9]{2}$", nums)]        # sin años ni números cortos
cubiertos <- vapply(nums, function(n) any(grepl(n, chk$texto[chk$doc == "R"], fixed = TRUE)), TRUE)
cat(sprintf("\nNúmeros del RESUMEN (>= 3 caracteres, sin años): %d; cubiertos por alguna comprobación: %d.\n",
            length(nums), sum(cubiertos)))
cat("Sin cubrir (revisar a mano):", paste(nums[!cubiertos], collapse = ", "), "\n")
quit(status = as.integer(any(!chk$ok)))
