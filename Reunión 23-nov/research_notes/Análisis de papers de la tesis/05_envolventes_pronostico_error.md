# Envolventes de flexibilidad (A) y pronóstico simple LV + error autocorrelacionado para reservar energía (B)

> Notas para la tesis (Micro-red DC residencial: envolvente E_k = {P_min, P_max, W_min, W_max} por Micro-red → terciario LP 15 min / 12 h; pronóstico naive estacional de D_φ; error ξ AR(1); margen σΔt√f(n)).
> Nivel de lectura indicado en cada paper: **[TEXTO COMPLETO]**, **[RESUMEN/METADATOS]**. Ítems no verificados marcados **[NO VERIFICADO]**.

## Pregunta 1 — Envolventes / flexibilidad agregada de DER: qué tomar y en qué se diferencia la tesis

### Takeaway
La forma de la envolvente de la tesis (límites de potencia + límites de energía acumulada) es exactamente el "PE-polytope" de Müller et al.; la tesis usa la versión más simple (caja en potencia + banda de energía acumulada, sin zonotopo) y agrega algo que Müller no hace: endurecer la envolvente por error de pronóstico. Liu–Braslavsky–Mahdavi hacen lo inverso (el operador calcula la envolvente robusta en red trifásica desbalanceada), lo que sirve de contraste.

### Cited Findings

**A1. F. L. Müller, J. Szabó, O. Sundström, J. Lygeros, "Aggregation and disaggregation of energetic flexibility from distributed energy resources," *IEEE Trans. Smart Grid*, vol. 10, no. 2, 2019. Preprint: arXiv:1705.02815 — [arXiv](https://arxiv.org/abs/1705.02815). [TEXTO COMPLETO del preprint v1, mayo 2017]** (volumen/número/año de la versión IEEE TSG tomados del encargo; el arXiv no lista journal ref → páginas y DOI IEEE **[NO VERIFICADO]**).
- Problema: cuantificar, agregar y desagregar la flexibilidad de muchos DER pequeños (agregador entre recursos y mercado mayorista), con representación compacta — [arXiv](https://arxiv.org/abs/1705.02815).
- Modelo individual: horizonte N pasos de duración t_s; (1) límites de potencia p_k ≤ p_k ≤ p̄_k; (2) límites de energía acumulada e_k − e_0 ≤ t_s Σ_{i=1..k} p_i ≤ ē_k − e_0; (3) rampas; (4) estados lineales. El conjunto factible es un politopo ("resource polytope"); los sistemas con solo (1)+(2) se llaman "PE-systems" y su conjunto "PE-polytope" — [arXiv PDF](https://arxiv.org/pdf/1705.02815).
- Agregación exacta = suma de Minkowski de los politopos individuales; no existe algoritmo eficiente para politopos generales en representación H — [arXiv PDF](https://arxiv.org/pdf/1705.02815).
- Método: aproximación interior de cada PE-polytope por un zonotopo con matriz generadora G_PE (2N−1 generadores: ejes unitarios + diferencias [−1/2, 1/2]), calculada con un LP; los zonotopos son cerrados bajo suma de Minkowski, así que el agregado es Z(G, Σc^(j), Σβ^(j)) y se actualiza sumando centros y factores de escala — [arXiv PDF](https://arxiv.org/pdf/1705.02815).
- Resultado: para 100 PEV (24 h, paso 2 h, ±3 kW, 20–40 kWh, SoC inicial 0,2–0,8) la calidad media de aproximación es 0,31 con caja alineada a ejes y 0,63 con zonotopo. Costo base con r̄ = 0 kW: politopos −77,9 EUR, zonotopos −77,7 EUR, cajas −43,1 EUR; con r̄ = 60 kW: −22,2 / −18,5 / +8,7 EUR — [arXiv PDF](https://arxiv.org/pdf/1705.02815).
- Desagregación: algoritmo de subgradiente proyectado, económicamente "justo", cuyo tamaño no depende de J; brecha de optimalidad < 2,5·10⁻³; el LP directo ya tarda 871,7 s con J = 10³ y N = 288 — [arXiv PDF](https://arxiv.org/pdf/1705.02815).
- Supuestos/limitaciones: determinista (sin incertidumbre ni error de pronóstico), sin restricciones de red ni de fase, dinámica lineal, zonotopos centralmente simétricos (añaden facetas que no tiene el politopo); como trabajo futuro quedan las rampas y la optimización distribuida — [arXiv PDF](https://arxiv.org/pdf/1705.02815).

**A2. H. Hao, B. M. Sanandaji, K. Poolla, T. L. Vincent, "Aggregate flexibility of thermostatically controlled loads," *IEEE Trans. Power Syst.*, vol. 30, no. 1, pp. 189–198, 2015, doi:10.1109/TPWRS.2014.2328865. [RESUMEN/METADATOS]** (páginas y DOI tomados de una lista de referencias secundaria → verificar en IEEE Xplore) — [cita en arXiv 2010.11584](https://arxiv.org/pdf/2010.11584).
- Representa la flexibilidad agregada de una población de TCL como una batería virtual/generalizada (estocástica, con disipación), con límites de potencia y de energía — [arXiv 1310.1693 (versión relacionada de los mismos autores)](https://arxiv.org/pdf/1310.1693); [LBL CERTS](https://certs.lbl.gov/publications/generalized-battery-model-collection.html).
- Un trabajo distinto, que no hay que confundir con este, es Zhao, Zhang, Hao, Kalsi, "A geometric approach to aggregate flexibility modeling of TCLs," IEEE TPWRS 32(6), 2017, doi:10.1109/TPWRS.2017.2674699 — [arXiv 1608.04422](https://ar5iv.arxiv.org/html/1608.04422).

**A3. B. Liu, J. H. Braslavsky, N. Mahdavi, "Linear OPF-based robust dynamic operating envelopes with uncertainties in unbalanced distribution networks," *J. Mod. Power Syst. Clean Energy*, doi:10.35833/MPCE.2023.000653; arXiv:2302.13472 (v5, nov. 2023) — [arXiv](https://arxiv.org/abs/2302.13472). [RESUMEN]** Año, volumen y páginas de JMPCE **[NO VERIFICADO]**.
- Problema: las envolventes dinámicas de operación (DOE) casi nunca consideran incertidumbre (error de pronóstico de carga, parámetros de red imprecisos) — [arXiv](https://arxiv.org/abs/2302.13472).
- Método: OPF trifásico desbalanceado linealizado (UTOPF); incertidumbre acotada por bolas de norma; formulación robusta (RDOE) y discusión de tratabilidad. Validación en una red de 2 barras y una red australiana representativa — [arXiv](https://arxiv.org/abs/2302.13472).

**A4. Envolventes de EV/baterías reportadas a un agregador (2022–2024)**
- N. K. Panda, S. H. Tindemans, "Efficient quantification and representation of aggregate flexibility in electric vehicles," arXiv:2310.02729 (v2, mar. 2024) **[RESUMEN; journal ref no listada]**. Representan la flexibilidad de una flota en una ventana fija de solicitud (p. ej. la congestión vespertina) con un tamaño que solo depende de T. La factibilidad de una señal agregada se verifica con 2T restricciones y la optimización usa 2(2^T−1). La ventana fija evita la incertidumbre de llegadas y salidas fuera de ella — [arXiv](https://arxiv.org/abs/2310.02729).
- Según el snippet de búsqueda, el mismo trabajo advierte que sumar las restricciones individuales da aproximaciones exteriores demasiado optimistas — [arXiv PDF](https://arxiv.org/pdf/2310.02729v1). Solo se vio en el snippet.
- "An efficient method for quantifying the aggregate flexibility of plug-in electric vehicle populations," arXiv:2207.07067, modela cada EV con límites de potencia y de energía neta. Autores **[NO VERIFICADOS]** (solo título visto en búsqueda) — [arXiv](https://arxiv.org/pdf/2207.07067).
- Otros candidatos vistos solo en búsqueda: Al Taha, Vincent, Bitar, modelo multi-batería para EV heterogéneos con límites variables en el tiempo de potencia y SoC agregados ([arXiv 2304.06769](https://arxiv.org/pdf/2304.06769)), y agregación distribucionalmente robusta de flexibilidad EV ([arXiv 2405.08232](https://arxiv.org/html/2405.08232v1)).

### Inferences
- **Qué toma la tesis de Müller (D12/V5):** la definición de flexibilidad como conjunto de trayectorias de potencia factibles con restricciones (1)+(2) justifica formalmente E_k = {P_min(t), P_max(t), W_min(t), W_max(t)}: W_min/W_max son los ē_k/e_k de energía acumulada en el convertidor de interconexión.
- **Diferencias con Müller:** (i) la tesis usa la caja + banda acumulada directamente (sin zonotopo). Es más simple y conservadora en la agregación, pero en la tesis no se agregan Micro-redes por suma de Minkowski: el terciario las trata como restricciones separadas en un LP, así que no hay pérdida por aproximación. (ii) La tesis endurece la envolvente por error de pronóstico, cosa que Müller no considera. (iii) Hay acoplamiento por fase (convertidor monofásico → D_φ), que Müller tampoco considera. (iv) El cálculo es local en cada secundario (bottom-up, igual que Müller).
- **Contraste con Liu et al.:** en las DOE el DSO calcula la envolvente desde la red (top-down) y la robustece ante la incertidumbre de carga. En la tesis es la Micro-red la que calcula su envolvente (bottom-up) y el terciario maneja el desbalance con un pronóstico simple. Se puede citar como trabajo complementario en redes desbalanceadas.
- D13 (EV suma a la batería mientras está enchufado) es coherente con el tratamiento de Müller: la ventana de viaje se impone como p̄ = p = 0. Fuera de ese intervalo, el EV aporta potencia y capacidad de energía al PE-polytope.

### Gaps
- No se obtuvo texto completo de Hao et al. 2015 (ecuaciones exactas del modelo de batería virtual), de Liu et al. ni de los papers EV. Páginas y volumen de Müller (TSG 10(2)) y de Liu (JMPCE) sin verificar en el editor.

## Pregunta 2 — Pronóstico simple de demanda LV por fase y niveles típicos de error

### Takeaway
En 100 feeders LV reales, el naive estacional semanal ("misma hora semana pasada", LW) da un MAPE de ~18,7 %. El promedio de las últimas 4–5 semanas (SMA-4W/5W) baja a ~15,7 %, apenas ~7 % peor en términos relativos que el mejor método (AR con estacionalidad, ~14,6 %). Un promedio estacional de varias semanas es un "pronóstico simple" defendible y casi tan bueno como los sofisticados. La temperatura casi no ayuda en LV.

### Cited Findings

**B1. S. Haben, G. Giasemidis, F. Ziel, S. Arora, "Short term load forecasts of low voltage demand and the effects of weather," *Int. J. Forecasting*, vol. 35, no. 4, pp. 1469–1484, 2019, doi:10.1016/j.ijforecast.2018.10.007; arXiv:1804.02955 — [arXiv](https://arxiv.org/abs/1804.02955). [TEXTO COMPLETO del preprint]**
- Datos: 100 feeders LV de Bracknell (Reino Unido, proyecto Thames Valley Vision), datos **horarios** del 20-mar-2014 al 22-nov-2015 (612 días). Test: 1-oct a 22-nov-2015 (53 días). 83 feeders son puramente residenciales, con 45 hogares en promedio (rango 8–109). La demanda diaria media es ~602 kWh (107–1871 kWh) — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- Benchmarks definidos: LD (mismo período del día anterior, s1 = 24), LW (misma hora de la semana pasada, s2 = 168), LY (año anterior), SMA-pW (media de las últimas p semanas, mejores p = 4, 5), SMA con p óptimo por feeder, y "Empirical" (cuantiles empíricos por período de la semana) — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- MAPE medio en el test, horizonte 1–4 días (Tabla 2; asignación de valores a métodos reconstruida desde el PDF y consistente con el texto): LD 20,26 %, **LW 18,67 %**, LY 23,44 %, **SMA-4W 15,72 %**, SMA-5W 15,73 %, SMA 15,80 %, Empirical 16,19 %, HWT 14,84 %, ARWD 14,65 %, **ARWDY 14,64 %** (el mejor), ST 15,42 %, SnT 15,66 %, métodos KDE ~16,5–17,1 %. Desviación estándar entre feeders ≈ 4,5–5,9 puntos — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- Según los autores, "simple averages SMA are the best [benchmarks]… only has an average MAPE of 7% worse than the best method". También: "LW is the best of the random walk methods", lo que refleja la fuerte periodicidad semanal — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- Probabilístico: el benchmark empírico tiene un RCRPS solo ~20 % mayor que ARWD (12,62 vs 10,30) — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- Horizonte vs hora del día: la pérdida de precisión del día 1 al día 4 es pequeña ("no more than a 4% drop"). El principal factor del error es la **hora del día**, más que el horizonte. Además, el MAPE subestima el error vespertino, porque normaliza por una demanda alta. El tamaño del feeder es otro factor importante: los feeders pequeños son mucho más difíciles de pronosticar, y la autocorrelación a lag 168 crece con la demanda media — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- Clima: la temperatura no fue un factor importante y a menudo empeoró el pronóstico, quizá por su correlación con la estacionalidad — [arXiv PDF](https://arxiv.org/pdf/1804.02955).
- Revisión de literatura citada en el paper: en LV, los MAPE van de 7 % a 85 % según el nivel de agregación, y en otros estudios de 2 % a 30 % — [arXiv PDF](https://arxiv.org/pdf/1804.02955).

**B2. S. Haben, S. Arora, G. Giasemidis, M. Voss, D. Vukadinović Greetham, "Review of low voltage load forecasting: methods, applications, and recommendations," *Applied Energy*, vol. 304, art. 117798, 2021, doi:10.1016/j.apenergy.2021.117798; arXiv:2106.00006. [RESUMEN/METADATOS]**
- Autores verificados (no incluye a Singleton ni a Grindrod). El paper revisa la investigación en pronóstico LV, identifica brechas y entrega recomendaciones y buenas prácticas. Incluye una lista abierta de datasets LV — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v304y2021ics0306261921011326.html); [arXiv](https://arxiv.org/abs/2106.00006v2).

**B3. IEEE European LV Test Feeder (IEEE PES) [solo fuentes secundarias]**
- Según su paper de dataset, es aparentemente el único test feeder IEEE con series de tiempo de carga reales — [arXiv 1906.04078](https://arxiv.org/pdf/1906.04078).
- Los datos de carga tienen resolución de 1 minuto y cubren **un solo día de invierno**. Hay casos de 5 a 55 cargas, y el caso de 55 tiene 703 barras/701 ramas en esa reformulación. No incluye calefacción — [arXiv 2605.04746](https://arxiv.org/pdf/2605.04746).
- Las curvas de 24 h a 1 min sirven para flujo de carga en serie de tiempo — [IEEE DataPort](https://ieee-dataport.org/node/3326). La resolución por minuto se usa en estudios de control. El modelo no trae un conductor neutro explícito — [Uniovi](https://digibuo.uniovi.es/dspace/bitstream/10651/54215/1/NonSysthetic.pdf).
- El total de 906 barras, 0,416 kV y el reparto de cargas por fase son **[NO VERIFICADOS]** (no se leyó la documentación oficial de IEEE PES).

### Inferences
- **D3 (naive estacional con 7 días equivalentes):** si "7 días equivalentes" significa promediar el mismo cuarto de hora de los 7 días tipo anteriores (o de 7 semanas), está en la línea de SMA-pW de Haben (p = 4–5 semanas, ~15,7 % MAPE horario). Es mejor que el naive puro LW (~18,7 %), así que hay respaldo empírico directo para defender un promedio estacional ante el profesor guía. Conviene reportar MAE/RMSE en kW además del MAPE, porque D_φ (desbalance) puede cruzar cero y el MAPE se indefine.
- **Magnitud esperada:** a 15 min y por fase (aprox. 1/3 de los clientes de un feeder y menor agregación), el error relativo debería ser **mayor** que el ~15–19 % horario de feeders completos. Haben muestra que los feeders pequeños son más difíciles. El desbalance D_φ (diferencia entre fases) tiene típicamente una relación señal/ruido aún peor. Esto es inferencia, no un dato.
- **D20 (IEEE European LV Feeder para estimar σ y a):** sirve para estimar a intradía (autocorrelación a lag 1 de 15 min) y para construir D_φ por fase. **No sirve** para un naive estacional de 7 días ni para medir el error de pronóstico día a día, porque trae un solo día. Opciones: (i) usar el generador de perfiles o el pool original de formas de carga, si se documenta; (ii) complementar con datasets LV abiertos listados en Haben et al. 2021; (iii) declarar σ y a como parámetros con análisis de sensibilidad.

### Gaps
- No se verificó en la fuente oficial de IEEE PES el número exacto de perfiles (55 clientes / pool de 100 formas) ni la duración. Tampoco se encontraron cifras de error publicadas para el **desbalance por fase** a 15 min.

## Pregunta 3 — ¿Algún paper deriva la varianza del error acumulado bajo autocorrelación (≈ f(n))? Almacenamiento y riesgo

### Takeaway
En los resúmenes y metadatos revisados no se encontró la fórmula cerrada f(n). Haessig et al. (2015) son la referencia directa de que la autocorrelación horaria del error de pronóstico domina el dimensionamiento energético del almacenamiento (AR + Monte Carlo). f(n) es un resultado estándar de series de tiempo que la tesis puede derivar y verificar por sí misma.

### Cited Findings

**B4. P. Haessig, B. Multon, H. Ben Ahmed, S. Lascaud, P. Bondon, "Energy storage sizing for wind power: impact of the autocorrelation of day-ahead forecast errors," *Wind Energy*, vol. 18, no. 1, pp. 43–57, 2015, doi:10.1002/we.1680; HAL hal-00863901 — [HAL](https://hal.archives-ouvertes.fr/hal-00863901). [SOLO RESUMEN/METADATOS: el texto completo en HAL quedó bloqueado por un anti-bot (Anubis) en 3 intentos.]**
- Los autores ajustan a datos un modelo autorregresivo que captura la correlación del error de pronóstico eólico day-ahead. Con Monte Carlo muestran cómo esa correlación afecta el dimensionamiento del almacenamiento. Según el resumen, la característica estadística con mayor impacto en el desempeño del almacenamiento es que los errores están significativamente correlacionados a lo largo de varias horas — [búsqueda/HAL](https://hal.archives-ouvertes.fr/hal-00863901).
- Trabajo relacionado: "Aging-aware NaS battery model in a stochastic wind-storage simulation framework" (PowerTech 2013), con un trade-off entre la desviación del compromiso y los costos de pérdidas y envejecimiento — [HAL](https://hal.archives-ouvertes.fr/hal-00863903).
- Orden del AR, coeficientes, paso temporal y existencia de una fórmula de varianza acumulada: **[NO VERIFICADO]**. Hay que leer el PDF manualmente.

**B5. H. Bludszuweit, J. A. Domínguez-Navarro, "A probabilistic method for energy storage sizing based on wind power forecast uncertainty," *IEEE Trans. Power Syst.*, vol. 26, no. 3, pp. 1651–1658, 2011. [RESUMEN/METADATOS]** DOI **[NO VERIFICADO]** — [registro](https://manuscript.isc.ac/Inventory/49/1414941.htm).
- Usa la incertidumbre de pronóstico eólico de corto plazo hasta 48 h, con un año de mediciones y pronósticos de dos parques. Dimensiona potencia y energía del almacenamiento en función de la incertidumbre remanente que el operador acepta, medida como energía no servida — [registro](https://manuscript.isc.ac/Inventory/49/1414941.htm).

**B6. J. Lei, C. A. Hans, P. Sopasakis, "Optimal operation of microgrids with risk-constrained state of charge," arXiv:2104.08357, 2021 — [arXiv](https://arxiv.org/abs/2104.08357). [RESUMEN]** Su publicación en ECC 2021 es **[NO VERIFICADA]**: la página de arXiv no lista venue.
- MPC estocástico por escenarios para Micro-redes aisladas con alta penetración renovable. Exige "that the stored energy remains within given bounds with a certain probability" mediante restricciones de riesgo (aproximación convexa de chance constraints), reformulables como restricciones cónicas. Estas controlan tanto la frecuencia como la magnitud media de las violaciones — [arXiv](https://arxiv.org/abs/2104.08357).

### Inferences
- **Fórmula f(n) (verificación propia, no tomada de los papers anteriores):** sea ξ AR(1) estacionario con varianza **marginal** σ² y autocorrelación ρ(k) = a^k. Entonces Var(Σ_{i=1..n} ξ_i) = σ²[n + 2Σ_{k=1..n−1}(n−k)a^k] = σ²[n(1+a)/(1−a) − 2a(1−a^n)/(1−a)²]. Chequeos: n = 1 → 1; n = 2 → 2(1+a). Para a → 0 da n (crecimiento tipo √n). Para n grande, f(n) ≈ n(1+a)/(1−a), un factor de inflación (1+a)/(1−a): con a = 0,8 la varianza crece 9 veces y el margen 3 veces respecto a errores independientes. Es la expresión clásica de la varianza de la suma (o de la media muestral) de un AR(1).
- **Precaución importante para la tesis:** si σ se estima como desviación de la **innovación** (ruido blanco ε del AR(1)), hay que usar σ_ξ = σ_ε/√(1−a²). Si no, el margen queda subestimado.
- Haessig es la cita ideal para justificar *por qué* se modela la autocorrelación (D7). Lei et al. justifican el uso de restricciones probabilísticas o de riesgo sobre el SoC como alternativa más sofisticada (trabajo futuro). La tesis las reemplaza por un margen determinista k·σΔt√f(n), equivalente a una chance constraint gaussiana individual por instante.
- Diferencias: Haessig y Bludszuweit dimensionan (sizing) almacenamiento para eólica con pronóstico day-ahead. La tesis **reserva** energía de operación (W_min/W_max) en un LP de 12 h para desbalance de carga LV por fase, con la fórmula cerrada en lugar de Monte Carlo.

### Gaps
- No se confirmó si Haessig et al. 2015 o Bludszuweit 2011 presentan explícitamente una fórmula cerrada como f(n). Se necesita leer los PDF completos (HAL bloqueado en esta sesión; Bludszuweit sin acceso abierto encontrado).
- No se encontró una fuente bibliográfica primaria de f(n) en este contexto. Se sugiere citar un texto de series de tiempo (p. ej. Box–Jenkins o Brockwell–Davis), cuya referencia exacta no fue verificada aquí.
