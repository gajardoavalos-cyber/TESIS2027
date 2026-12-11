# EMS / control terciario con MPC, horizonte deslizante, pronósticos y esquemas de dos etapas: literatura de soporte para la tesis

> Contexto de tesis: controlador terciario central para un alimentador BT trifásico de 4 hilos con Micro-redes DC residenciales por fase (PV, BESS, EV), cada una con su convertidor de interconexión monofásico grid-following. El terciario corre cada 15 min con horizonte de 12 h, pronóstico simple (naive estacional), LP que SOLO minimiza energía comprada, recibe de cada secundario una envolvente de flexibilidad (P mín/máx, energía acumulada mín/máx), asigna margen a un lazo rápido de balance por fase (~1 s, PI) que corrige el error de pronóstico, re-planifica con SoC medido, tiene objetivo de SoC terminal y cuenta los EV como almacenamiento mientras están enchufados.
>
> Decisiones que se buscan respaldar: **V3** (terciario cada 15 min con pronóstico), **V5** (terciario = energía, envolvente por Micro-red, pronóstico simple); propuestas **D11** (SoC terminal) y **D13** (EV como almacenamiento).
>
> **Nivel de lectura por paper** (honestidad de fuentes):
> - Hans et al. 2019 (TSTE), MPC jerárquico distribuido: **texto completo leído** (preprint Bayreuth, extraído con pdftotext).
> - Hans et al. 2020 (TCST), MPC risk-averse: **texto completo leído** (arXiv 1809.06062).
> - Parisio y Glielmo 2011 (CDC-ECC, versión preliminar del paper de TCST 2014): **texto completo leído**. **Parisio, Rikos y Glielmo 2014 (TCST)**: **solo metadatos y abstract**; el texto completo no fue accesible.
> - Elkazaz et al. 2020 (Applied Energy): **solo abstract** (el repositorio de Nottingham y ScienceDirect devolvieron 403).
> - Bustos et al. 2023 (Applied Energy): **solo abstract** (IDEAS/RePEc).
> - Palma-Behnke et al. 2013 (TSG): **solo abstract y metadatos**.
> - Cortés, Tabares y Franco 2025 (arXiv): **solo abstract**. Lee et al. (ACN, arXiv 2020): **solo abstract**. Rao, Kupzog y Kozek 2018 (Energies): **solo snippet de búsqueda; no verificado**.

---

## Pregunta 1: ¿qué paso (15 min) y horizonte (12–24 h) se usan y cómo se justifican?

### Takeaway
En la literatura de EMS con MPC, el paso va de 15 min a 1 h y el horizonte de 4 h a 48 h. Lo que mejor justifica el par "paso + horizonte" es el argumento de Hans et al.: el horizonte debe alcanzar para que el almacenamiento pueda hacer una carga o descarga completa (K·Ts ≥ capacidad/potencia nominal), y el paso debe ser lo bastante largo para que las capas inferiores operen autónomamente durante ese tiempo. Con ese criterio, 15 min y 12 h quedan dentro del rango habitual y se pueden defender explícitamente.

### Cited Findings

**Fichas de papers (referencias en estilo IEEE)**

**[1] A. Parisio, E. Rikos y L. Glielmo, "A model predictive control approach to microgrid operation optimization," *IEEE Trans. Control Syst. Technol.*, vol. 22, no. 5, pp. 1813–1827, 2014, doi: 10.1109/TCST.2013.2295737.** Enlaces: [dblp](https://dblp.org/rec/journals/tcst/ParisioRG14), [IRIS Unina](https://www.iris.unina.it/handle/11588/910698), [copia en Academia.edu](https://www.academia.edu/80581609/A_Model_Predictive_Control_Approach_to_Microgrid_Operation_Optimization). *Del paper de TCST solo se leyeron metadatos y abstract; la lectura de texto completo corresponde a la versión preliminar [1b].*
- Problema: optimizar la operación (compra/venta a la red, generadores distribuidos, almacenamiento, cargas curtailables) de una microrred conectada a la red. Método: MPC con formulación MILP resuelta con solvers comerciales, sin heurísticas ni descomposición. Validación en una microrred experimental en Atenas, Grecia. Resultado: el MPC-MILP supera claramente a heurísticas en costo. — [resumen de búsqueda con abstract/dblp](https://dblp.org/rec/journals/tcst/ParisioRG14)
- Un paper relacionado en Applied Energy (2014, vol. 115, pp. 37–46, con Tzamalis como coautor) reporta ahorros de 28,5–34,7 % con MPC-MILP en la microrred experimental. — [EconPapers](https://econpapers.repec.org/RePEc:eee:appene:v:115:y:2014:i:c:p:37-46) (*solo listado, no leído*)

**[1b] A. Parisio y L. Glielmo, "Energy efficient microgrid management using model predictive control," en *Proc. 50th IEEE CDC-ECC*, Orlando, FL, USA, dic. 2011.** [PDF abierto](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf) (*texto completo leído*)
- Plan "usualmente para las 24 horas" basado en predicciones de demanda, renovables y precios. Solo se aplica la primera muestra; en el instante siguiente se mide o estima el estado y se vuelve a resolver, de modo que "el nuevo plan puede compensar cualquier perturbación" ocurrida entretanto. — [Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)
- Paso de 1 h y simulación de un día. Resuelto con CPLEX 12.0 (branch-and-bound); cada MILP tomó como máximo 6,1 s, "mucho menor que el tiempo de muestreo de una hora". Con un paso constante, la relación energía/potencia es fija en cada intervalo. — [Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)
- Supuestos: conocimiento perfecto del estado, de la producción renovable y de las cargas futuras. El error de pronóstico se maneja "embebiendo" el problema en MPC; queda como trabajo futuro la estimación de estado y el modelado de incertidumbre. — [Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)
- Resultado: reducción de pico de demanda de hasta 11 % y reducción de costo de 18 % en el caso de estudio. — [Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)

**[2] M. Elkazaz, M. Sumner, E. Naghiyev, S. Pholboon, R. Davies y D. Thomas, "A hierarchical two-stage energy management for a home microgrid using model predictive and real-time controllers," *Applied Energy*, vol. 269, art. 115118, 2020, doi: 10.1016/j.apenergy.2020.115118.** Enlaces: [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v269y2020ics0306261920306309.html), [registro Nottingham](https://nottingham-repository.worktribe.com/output/4481580), [manuscrito final (preview)](https://nottingham-repository.worktribe.com/preview/4486671/Final%20Manuscript%20_elkazaz%202.pdf). *Solo abstract: los PDF devolvieron 403 al acceso automatizado. El número de artículo 115118 se deduce del DOI.*
- Capa superior: MPC con MILP que programa electrodomésticos desplazables y fija el perfil del almacenamiento para las próximas 24 h. Incluye desplazamiento de carga y costo de degradación de batería. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v269y2020ics0306261920306309.html)
- Capa inferior: controlador en tiempo real basado en reglas que fija la potencia de la batería y "compensa la incertidumbre del pronóstico y la resolución del tiempo de muestreo". — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v269y2020ics0306261920306309.html)
- Resultado: frente a un sistema de una sola capa con la misma batería, reduce el pago anual de energía del hogar en 27,8 % y eleva el autoconsumo PV a 91,1 %. Se valida en un banco de emulación de casa en laboratorio. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v269y2020ics0306261920306309.html)
- El mismo grupo tiene un trabajo previo de "two stage rolling horizon" para controlar un almacenamiento. — [Nottingham repository](https://nottingham-repository.worktribe.com/preview/1881133/Microgrid%20Energy%20Management%20Using%20a%20Two%20Stage%20Rolling%20Horizon%20Technique%20for%20Controlling%20an%20Energy%20Storage%20System.pdf) (*no leído*)

**[3] R. Bustos, L. G. Marín, A. Navas-Fonseca, L. Reyes-Chamorro y D. Sáez, "Hierarchical energy management system for multi-microgrid coordination with demand-side management," *Applied Energy*, vol. 342, art. 121145, 2023, doi: 10.1016/j.apenergy.2023.121145.** [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html) (*solo abstract; número de artículo deducido del DOI*)
- Dos niveles jerárquicos: controladores locales en cada microrred y un controlador supervisor en la red principal, ambos con MPC y gestión de demanda (DSM). — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)
- El nivel supervisor minimiza la potencia importada de la red y las desviaciones respecto de la demanda esperada de cada microrred, y envía referencias agregadas de potencia y de DSM. Cada microrred sigue esas referencias limitando las fluctuaciones de potencia de batería y los cambios de su factor de desplazamiento de carga. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)
- Pronóstico de generación y consumo con modelos difusos Takagi–Sugeno en ambos niveles. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)
- Resultados (simulación con 3 microrredes, comparando con dos EMS convencionales): reducción de al menos 4 veces en la probabilidad de pérdida de suministro (LPSP) de cada microrred, ciclado de batería reducido a la mitad y costo global ~1,5 % menor. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)

**[4] R. Palma-Behnke, C. Benavides, F. Lanas, B. Severino, L. Reyes, J. Llanos y D. Sáez, "A microgrid energy management system based on the rolling horizon strategy," *IEEE Trans. Smart Grid*, vol. 4, no. 2, pp. 996–1006, 2013, doi: 10.1109/TSG.2012.2231440.** Enlaces: [dblp](https://dblp.uni-trier.de/rec/journals/tsg/Palma-BehnkeBLSRLS13.html), [REDI CEDIA](https://redi.cedia.edu.ec/document/5784). *Solo abstract. La lista de autores completa se verificó en la referencia [8] del texto completo de Hans et al. 2020 ([arXiv](https://arxiv.org/pdf/1809.06062)).*
- En cada paso de decisión se resuelve un problema de optimización entera mixta basado en modelos de pronóstico. Se compara con unit commitment (UC) estándar y se propone un marco de comparación económica entre rolling horizon y UC. — [resumen dblp/REDI](https://redi.cedia.edu.ec/document/5784)
- Pronóstico solar y eólico con modelos fenomenológicos actualizados con datos; red neuronal para pronóstico de consumo eléctrico a dos días. Microrred aislada con PV, 2 aerogeneradores, diésel y almacenamiento (ESUSCON, Chile). — [REDI CEDIA](https://redi.cedia.edu.ec/document/5784); el sitio Huatacondo aparece en una [presentación de D. Sáez](https://uwaterloo.ca/waterloo-institute-sustainable-energy/sites/default/files/uploads/documents/doris_saez_public_lecture_presentation_051012.pdf), pero no se verificó que corresponda a los datos del paper.

**[5] C. A. Hans, P. Braun, J. Raisch, L. Grüne y C. Reincke-Collon, "Hierarchical distributed model predictive control of interconnected microgrids," *IEEE Trans. Sustain. Energy*, vol. 10, no. 1, pp. 407–416, 2019, doi: 10.1109/TSTE.2018.2802922.** [Preprint abierto](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf) (*texto completo leído*). La revista, el volumen, las páginas y el DOI vienen de una búsqueda (resumen de [eref Bayreuth](https://eref.uni-bayreuth.de/42237)); el PDF no trae metadatos de revista.
- Problema: red de microrredes interconectadas por líneas de transmisión, con el fin de maximizar la inyección renovable. Método: MIQP (binarios por generadores térmicos), descompuesto con ADMM entre controladores locales y una entidad central dueña de las líneas, que impone los límites de transmisión con flujo DC linealizado. Después se hace una actualización entera local. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- **Paso y horizonte con justificación explícita:** "Se usó un tiempo de muestreo Ts = 0,5 h y un horizonte de predicción K = 12 [6 h] para predecir una posible carga o descarga completa de los almacenamientos", que tienen capacidad de 6 pu·h y potencia nominal de 1 pu. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- Justificación del paso: se supone que las unidades de todas las microrredes pueden operar autónomamente durante varios minutos, "por lo que basta con entregar consignas de potencia con un tiempo de muestreo en esa misma escala". — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- **Pronóstico naive:** para carga y renovables se usó un pronóstico naive que supone todos los valores futuros iguales al medido actualmente. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- Usa un factor de descuento γ ∈ (0,1] para dar más peso a los costos inmediatos (menos inciertos) que a los lejanos. Implementado en MATLAB 2015a, YALMIP y Gurobi 6.5.1. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- Resultado: en lazo cerrado, el pronóstico imperfecto sube el costo en ~5 % respecto del pronóstico perfecto. El esquema distribuido se acerca al MIQP central con mucho menor complejidad. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)

**[6] C. A. Hans, P. Sopasakis, J. Raisch, C. Reincke-Collon y P. Patrinos, "Risk-averse model predictive operation control of islanded microgrids," *IEEE Trans. Control Syst. Technol.*, vol. 28, no. 6, pp. 2136–2151, 2020, doi: 10.1109/TCST.2019.2929492.** [arXiv 1809.06062](https://arxiv.org/pdf/1809.06062), [registro QUB](https://pure.qub.ac.uk/en/publications/risk-averse-model-predictive-operation-control-of-islanded-microg/) (*texto completo leído*). El año es 2019 en el registro QUB (publicación online) y 2020 en el registro MPG (número impreso); se usa 2020.
- Escala temporal: la operación/EMS actúa "en una escala de minutos a fracciones de hora", el secundario de segundos a minutos y el primario de milisegundos a segundos. — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)
- MPC risk-averse con AVaR sobre árboles de escenarios generados con ARIMA estacional y Monte Carlo (500 semillas), formulado como MIQCQP y resuelto con Gurobi 7.5.2 en menos de 7 s. Horizonte N = 8 con Ts = 1/2 h (4 h), factor de descuento 0,95, simulación de una semana (K = 336). — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)
- Supuesto II.1: las capas inferiores (primaria y secundaria) permiten que la microrred funcione autónomamente varios minutos y aseguran el reparto de potencia entre las unidades grid-forming. Supuesto II.3: el SoC es medible y accesible para el control de operación. — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)
- Clasifica los MPC según cómo tratan la incertidumbre: equivalente cierto, peor caso, estocástico risk-neutral y risk-averse. Advierte que los enfoques de equivalente cierto pueden producir violaciones importantes de restricciones en microrredes aisladas con alta penetración renovable. — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)

**Papers adicionales (residencial / trifásico desbalanceado / EV, 2018–2026)**

**[7] P. Cortés, A. Tabares y F. Franco, "Advancing MG energy management: A rolling horizon optimization framework for three-phase unbalanced networks integrating convex formulations," arXiv:2503.15394, mar. 2025.** [arXiv](https://arxiv.org/abs/2503.15394) (*solo abstract; preprint, no se verificó si fue publicado*)
- Rolling horizon para microrredes trifásicas desbalanceadas que resuelve ventanas cortas sucesivas con el estado y los pronósticos más recientes, como alternativa a fijar decisiones en un esquema estocástico de dos etapas. Compara un modelo no lineal no convexo (planificación offline), una aproximación cuadrática convexa (day-ahead) y un modelo linealizado. El abstract no menciona EV ni da horizonte ni paso. — [arXiv](https://arxiv.org/abs/2503.15394)

**[8] Z. J. Lee, G. Lee, T. Lee, C. Jin, R. Lee, Z. Low, D. Chang, C. Ortega y S. H. Low, "Adaptive charging networks: A framework for smart electric vehicle charging," arXiv:2012.02636, dic. 2020.** [arXiv](https://arxiv.org/abs/2012.02636) (*solo abstract; arXiv no indica revista. No verificado si se publicó en IEEE TSG*)
- Scheduling de carga de EV con optimización convexa y MPC, con restricciones de infraestructura trifásica desbalanceada, carga no ideal de batería y señales cuantizadas. Desplegado en Caltech desde 2016 y en más de 100 sitios en EE. UU. Aumenta 3,4 veces el beneficio del operador frente a carga no controlada. — [arXiv](https://arxiv.org/abs/2012.02636)

**[9] (NO VERIFICADO) Rao, Kupzog y Kozek, HEMS trifásico con MPC (MIQP) que controla potencia activa y reactiva por fase, *Energies*, 2018.** Solo se tiene un snippet de búsqueda ([DOAJ](https://doaj.org/article/941b31aa48f649bca6e9411736847b9c), que devolvió 403). No usar la referencia sin verificar título, volumen y DOI.

### Inferences
- El horizonte de 12 h de la tesis se justifica con la misma regla de Hans et al. [5]: el horizonte debe cubrir al menos un ciclo completo de carga o descarga de la batería y alcanzar el próximo "evento energético" (por ejemplo, del pico solar a la punta vespertina). Conviene que la tesis calcule E_nom/P_nom para cada BESS y EV y muestre que 12 h ≥ ese valor (para un BESS residencial de razón ~2–4 h, 12 h sobra).
- El paso de 15 min se respalda con el argumento de Hans et al. [5][6] (las capas inferiores son autónomas en la escala de minutos) y con que el EMS opera "de minutos a fracciones de hora" [6]. Además, 15 min es más fino que el de [1b] (1 h) y [5][6] (30 min). La tesis puede añadir que 15 min coincide con el intervalo de medición/facturación habitual (afirmación propia, sin fuente aquí).
- El pronóstico naive de la tesis (V5) tiene precedente directo: Hans et al. [5] usan un naive persistente (aún más simple que el naive estacional) y cuantifican su efecto en ~+5 % de costo. Es el mejor argumento citado para defender V5.
- Respecto del solver, la tesis usa LP sin binarios, mientras casi toda la literatura revisada usa MILP o MIQP por los generadores térmicos con on/off [1][1b][5][6] o los electrodomésticos desplazables [2]. Sin generadores despachables ni cargas discretas, el LP es suficiente y garantiza tiempos de solución muy cortos.

### Gaps
- No se pudo leer el texto completo de Parisio et al. 2014 (TCST) para confirmar su paso y horizonte; se usó la versión CDC-ECC 2011 (1 h, plan de 24 h).
- No se obtuvo el paso, el periodo de actualización ni el horizonte exacto de Elkazaz et al. 2020 más allá de "24 h" (el PDF devolvió 403). Tampoco el paso y horizonte de Bustos et al. 2023 ni de Palma-Behnke et al. 2013 (solo se sabe que este último usa pronóstico de consumo a dos días).
- No se encontró un paper verificado que use exactamente 15 min y 12 h con justificación explícita.

---

## Pregunta 2: ¿cómo concilian los esquemas de dos etapas el plan con las desviaciones en tiempo real (quién absorbe el error de pronóstico y cuánto se reserva)?

### Takeaway
El patrón dominante es: (a) la re-planificación con estado medido absorbe la deriva lenta de energía, y (b) una capa inferior, sea un controlador por reglas en tiempo real [2] o el control primario/secundario [5][6], absorbe la desviación instantánea usando el almacenamiento. Casi nunca se cuantifica cuánto reservar: Hans et al. solo sugieren "apretar las cotas" de potencia o energía del almacenamiento como medida práctica.

### Cited Findings
- **Hans et al. 2019 [5]**: "Se supone que las capas de control subyacentes aseguran que los dispositivos de almacenamiento cubran todas las variaciones dentro de las microrredes locales"; la potencia intercambiada por cada microrred sigue el valor de la capa de operación. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- **Hans et al. 2019 [5]**: "cada almacenamiento cubre las incertidumbres introducidas por el pronóstico imperfecto. En la práctica, las posibles violaciones de restricciones causadas por esto podrían reducirse apretando las cotas de potencia o energía deseadas de los almacenamientos." En la simulación, la energía almacenada sale a veces de las "cotas recomendadas" por pronósticos imprecisos, pero el balance global siempre se mantiene. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- **Elkazaz et al. 2020 [2]**: el MPC (MILP, 24 h) fija el perfil de almacenamiento y un controlador en tiempo real basado en reglas fija la potencia de batería para compensar la incertidumbre del pronóstico y la resolución del muestreo. El esquema de dos capas mejora el costo anual en 27,8 % frente a una sola capa con la misma batería. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v269y2020ics0306261920306309.html)
- **Bustos et al. 2023 [3]**: el supervisor penaliza las desviaciones respecto de la demanda esperada de cada microrred y envía referencias agregadas. Cada microrred sigue la referencia con su batería, penalizando las fluctuaciones de potencia; la reconciliación se reparte entre los dos niveles MPC. — [IDEAS/RePEc](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)
- **Parisio y Glielmo 2011 [1b]**: no hay capa rápida explícita; la compensación de perturbaciones y errores de pronóstico viene solo de la retroalimentación del receding horizon (re-medir el estado y re-optimizar). — [Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)
- **Hans et al. 2020 [6]**: en vez de una capa rápida, incorpora la incertidumbre en el propio MPC (árboles de escenarios y AVaR). Así puede "proteger a la microrred contra eventos de alto efecto y baja probabilidad", como caídas súbitas de renovable o alzas de demanda, cambiando desempeño económico por seguridad. — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)
- **Cortés et al. 2025 [7]**: presenta el rolling horizon como alternativa a fijar decisiones en esquemas estocásticos de dos etapas, para adaptarse a la incertidumbre y corregir desbalances entre fases. — [arXiv](https://arxiv.org/abs/2503.15394)

### Inferences
- La arquitectura de la tesis (planificador LP + lazo PI por fase de ~1 s) es del mismo tipo que Elkazaz [2] (MPC + RTC) y que el supuesto de Hans [5][6] (el almacenamiento en capas inferiores absorbe variaciones). Su aporte es hacer cuantitativa y explícita la reserva que Hans solo sugiere cualitativamente ("tighten the bounds").
- Mapeo directo: "apretar las cotas de potencia o energía del almacenamiento" en [5] equivale a que la tesis estreche la envolvente (P mín/máx, E mín/máx) antes de entregarla al LP y deje la diferencia para el lazo de balance. Es una cita fuerte para respaldar el margen.
- A diferencia de Bustos [3], donde la microrred sigue una referencia agregada, en la tesis el error de pronóstico se corrige por fase. Eso es relevante para un alimentador de 4 hilos con Micro-redes monofásicas, y ninguno de los papers leídos lo trata.

### Gaps
- No se pudo verificar cómo dimensiona Elkazaz [2] la reserva ni qué reglas exactas usa su RTC (texto completo no accesible).
- No se encontró ningún paper que derive el tamaño del margen a partir de la estadística del error de pronóstico naive (por ejemplo, cuantiles). Queda como contribución posible de la tesis.

---

## Pregunta 3: ¿algún EMS reserva explícitamente ENERGÍA (no solo potencia) para un controlador aguas abajo en tiempo real?

### Takeaway
En lo revisado, solo hay menciones indirectas: Hans et al. 2019 proponen apretar las cotas de "potencia **o energía**" del almacenamiento para absorber el error de pronóstico, sin formalizarlo ni dimensionarlo. No se encontró un EMS que reserve una banda de energía (SoC) explícita y dimensionada para un lazo rápido aguas abajo.

### Cited Findings
- "Las posibles violaciones de restricciones causadas por esto podrían reducirse apretando las cotas de potencia o energía deseadas de los almacenamientos." En [5] se usan "cotas recomendadas" de energía, que se violan ocasionalmente. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- En [6] las cotas de energía son duras, x_min ≤ x(k+1) ≤ x_max con x_min = 0, y la seguridad se obtiene por la formulación risk-averse, no por una reserva para otra capa. — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)
- Elkazaz [2] y Bustos [3] describen capas inferiores que absorben desviaciones con la batería, pero sus abstracts no mencionan una reserva de energía explícita. — [IDEAS (Elkazaz)](https://ideas.repec.org/a/eee/appene/v269y2020ics0306261920306309.html); [IDEAS (Bustos)](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)

### Inferences
- Reservar energía acumulada (E mín/máx de la envolvente) para el lazo de balance, además de potencia, es un punto de diferenciación defendible de la tesis. La cita más cercana es la sugerencia cualitativa de [5].
- La reserva de energía debería dimensionarse como el error de energía acumulado esperado entre re-planificaciones (15 min) más la deriva que el receding horizon no alcanza a corregir. Esto es inferencia propia, no tomada de los papers.

### Gaps
- Solo se cubrieron 9 trabajos; puede haber papers sobre reserva de energía en microrredes (por ejemplo, la literatura de "energy reserve" o "headroom" en BESS para regulación de frecuencia) que no se revisaron. Conviene una búsqueda dirigida con "SoC reserve band real-time controller MPC".

---

## Pregunta 4: ¿cómo manejan el problema del SoC terminal?

### Takeaway
Ninguno de los papers leídos en texto completo impone una restricción de SoC terminal. Parisio y Glielmo 2011 titulan una sección "Capacity and terminal constraints", pero solo contiene cotas de capacidad, potencia, curtailment y rampas. Hans et al. usan factor de descuento y horizontes cortos sin restricción terminal. El objetivo de SoC terminal de la tesis (D11) no tiene un respaldo directo en esta muestra; debe justificarse como medida contra el "vaciado miope" de un LP que solo minimiza compra.

### Cited Findings
- La sección III.B "Capacity and terminal constraints" de [1b] contiene solo cotas de almacenamiento (x_b,min ≤ x_b(k) ≤ x_b,max), límites de potencia de generadores, curtailment y rampas. No hay una restricción explícita sobre x_b(k+T). — [Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)
- [5] usa un factor de descuento γ ∈ (0,1] para pesar menos los costos lejanos y un horizonte elegido para permitir una carga o descarga completa, sin restricción terminal de SoC en la formulación leída. — [Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)
- [6] usa N = 8 y γ = 0,95, sin restricción terminal. Introduce un "costo promedio asociado a la energía almacenada" como métrica de evaluación del lazo cerrado y señala que "el régimen de operación está significativamente influenciado por el estado de carga". — [Hans et al. 2020](https://arxiv.org/pdf/1809.06062)

### Inferences
- Con un LP que solo minimiza energía comprada, la solución óptima tiende a descargar la batería hasta el mínimo al final del horizonte, porque la energía remanente no tiene valor. El SoC terminal (D11), sea como restricción o como target, es el remedio estándar en MPC económico. La alternativa de [5][6] (descuento más horizonte "suficientemente largo") no elimina ese incentivo en un LP sin costo terminal.
- Recomendación: presentar D11 como una de dos opciones equivalentes y comparables: (i) restricción blanda SoC(k+N) ≥ SoC_ref con penalización, o (ii) valor terminal de la energía almacenada. Ninguna de las dos se encontró en los papers revisados, así que se deben citar desde la literatura general de MPC económico (gap).
- D13 (EV como almacenamiento mientras está enchufado): el terminal de un EV no es "al final del horizonte" sino a la hora de salida (energía requerida en t_dep). En la envolvente E mín(t) de cada Micro-red, eso aparece como una cota inferior creciente hasta t_dep. Ninguno de los papers revisados modela esto; ACN [8] trata EV con MPC pero en estacionamientos, no como almacenamiento residencial (V2G/V2H).

### Gaps
- No se verificó si Parisio et al. 2014 (TCST), Elkazaz et al. 2020 o Palma-Behnke et al. 2013 imponen SoC terminal (texto completo no accesible). Es probable que alguno lo haga (por ejemplo, SoC final igual al inicial en planificación diaria), pero no está confirmado y no debe afirmarse.
- Falta una referencia verificada de MPC económico sobre costo o restricción terminal para respaldar formalmente D11.

---

## Pregunta transversal: qué toma la tesis de cada paper y en qué se diferencia

### Takeaway
La tesis se apoya en [5] para V3/V5 (pronóstico naive, paso y horizonte justificados por la autonomía de las capas inferiores y por la capacidad del almacenamiento, almacenamiento que absorbe el error), en [2] para la estructura MPC + controlador en tiempo real, en [3] para la jerarquía supervisor–Micro-red con referencias agregadas (y por ser del grupo chileno de Sáez, con [4]), y en [1][1b] como referencia canónica de MPC-EMS con receding horizon. Se diferencia por: LP puro, objetivo solo de energía comprada, envolvente de flexibilidad (potencia y energía) por Micro-red, margen explícito para un lazo PI por fase, topología trifásica de 4 hilos con Micro-redes DC monofásicas, y EV como almacenamiento.

### Cited Findings
- V3 (terciario periódico con pronóstico): respaldado por el receding horizon de [1b] ([Parisio y Glielmo 2011](https://skoge.folk.ntnu.no/prost/proceedings/cdc-ecc-2011/data/papers/1859.pdf)), por la escala "minutos a fracciones de hora" de [6] ([Hans et al. 2020](https://arxiv.org/pdf/1809.06062)) y por la re-optimización en cada paso de [4] ([REDI](https://redi.cedia.edu.ec/document/5784)).
- V5 (terciario = energía, pronóstico simple, información agregada por Micro-red): en [5] cada microrred comparte con la entidad central solo su intercambio p_g,i, y su estructura y costos quedan privados ([Hans et al. 2019](https://epub.uni-bayreuth.de/id/eprint/3264/1/HBRGR2017.pdf)). Es análogo a que cada secundario entregue solo su envolvente. El pronóstico naive del mismo paper respalda el "pronóstico simple".
- Bustos [3] envía referencias agregadas de potencia a cada microrred y cada una las sigue localmente ([IDEAS](https://ideas.repec.org/a/eee/appene/v342y2023ics0306261923005093.html)). La tesis invierte el flujo de información: el terciario recibe la envolvente y devuelve consignas factibles.

### Inferences
- Diferencias que conviene declarar explícitamente frente a cada paper: [1][1b] y [4] son microrredes con generación despachable y formulación MILP, sin capa rápida ni estructura por fase. [2] es un solo hogar con RTC por reglas, sin multi-Micro-red ni fase. [3] usa DSM y pronóstico TS difuso (más sofisticado que el naive) y no es explícitamente trifásico. [5] y [6] tratan microrredes AC interconectadas o aisladas con generadores térmicos, MIQP y MIQCQP, horizonte de 6 h y 4 h, sin EV. [7] es trifásico desbalanceado pero sin la capa rápida ni EV, según su abstract.
- Ninguno de los papers revisados combina el desbalance trifásico del alimentador, Micro-redes DC monofásicas, envolvente de energía y reserva para un lazo rápido por fase. Ese es el espacio de contribución de la tesis.

### Gaps
- Faltan papers verificados de 2018–2026 que combinen MPC residencial, EV como almacenamiento (V2H/V2G) y scheduling por fase. Rao et al. 2018 [9] parece el más cercano en HEMS por fase, pero no está verificado.
