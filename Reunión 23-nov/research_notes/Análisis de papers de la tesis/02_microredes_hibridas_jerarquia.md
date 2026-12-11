# Micro-redes híbridas AC/DC, convertidores de interconexión (IC) monofásicos por fase, control jerárquico y modos de control de convertidores

> Contexto de la tesis: alimentador BT trifásico de cuatro hilos ya desbalanceado; en cada fase hay N_φ Micro-redes DC residenciales (PV, BESS, VE, cargas), cada una conectada a UNA fase mediante su propio IC monofásico grid-following (Q_ref = 0), sin bus DC común (referencias 0V_a, 0V_b, 0V_c independientes y no unidas al neutro). Jerarquía validada: primario por convertidor (droop V_dc–P en los DER; el IC sigue P_ref), secundario por Micro-red, terciario central cada 15 min (solo energía) y lazo rápido de balance por fase que actúa solo sobre los IC.
>
> Convención de decisiones validadas: **V1** Micro-red por fase con IC propio, sin bus DC común; **V2** secundario por Micro-red; **V4** IC grid-following; **V6** Micro-red DC con primario + secundario.
>
> Nivel de lectura: **[TC]** = texto completo leído; **[PARCIAL]** = secciones leídas; **[ABS]** = solo resumen/metadatos; **[MEM]** = dato bibliográfico de conocimiento previo NO verificado en esta sesión (verificar en IEEE Xplore antes de citar).

---

## Pregunta 0 (objetivo): ¿Qué aporta cada paper clave y qué decisión validada respalda?

### Takeaway
El núcleo metodológico lo dan los trabajos de Espina (droop por fase en 4 hilos 2017/2020 y secundario por consenso con IC 2021), que aportan la idea de un secundario que fija el P_ref del IC; Brandao et al. (TSG 2017) es el antecedente más cercano a la arquitectura de la tesis (inversores monofásicos por fase en red de 4 hilos, controlados como esclavos por un controlador central que redistribuye potencia entre fases). Rocabert, Bidram, Guerrero, Olivares, Dragičević y Unamuno dan el marco conceptual (modos de convertidor y jerarquía).

### Cited Findings

#### F1. Espina, Cárdenas-Dobson, Espinoza-B., Burgos-Mellado, Sáez (TPEL 2020) — [ABS]
- **Referencia IEEE:** E. Espina, R. Cárdenas-Dobson, M. Espinoza-B., C. Burgos-Mellado y D. Sáez, "Cooperative regulation of imbalances in three-phase four-wire microgrids using single-phase droop control and secondary control algorithms," *IEEE Trans. Power Electron.*, vol. 35, no. 2, pp. 1978–1992, 2020, doi: 10.1109/TPEL.2019.2917653. Acceso abierto (CC BY-NC-ND) en el repositorio U. de Chile: https://repositorio.uchile.cl/handle/2250/177613 — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/177613); [ADS](https://ui.adsabs.harvard.edu/abs/2020ITPE...35.1978E/abstract)
- **Problema:** el control colaborativo de convertidores en Micro-redes con cargas monofásicas desbalanceadas es difícil porque tensiones y corrientes tienen componentes de secuencia positiva, negativa y cero. — [ADS](https://ui.adsabs.harvard.edu/abs/2020ITPE...35.1978E/abstract)
- **Método:** esquema para Micro-redes con convertidores de cuatro piernas (four-leg) que reparte potencia de secuencias +, − y 0 usando droop P–ω y Q–V (aplicado por fase), sin comunicación de alto ancho de banda ni impedancias virtuales; además, tres sistemas de control secundario que regulan frecuencia, tensión y fase en el PCC para obtener tensión trifásica balanceada de 50 Hz en régimen permanente. — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/177613)
- **Resultado:** validación experimental en prototipo de ~5 kW con dos convertidores de 3 kW; incluye modelado de pequeña señal. — [ADS](https://ui.adsabs.harvard.edu/abs/2020ITPE...35.1978E/abstract)
- **Supuestos/limitaciones (desde el resumen):** Micro-red AC aislada formada por convertidores grid-forming de 4 piernas (trifásicos), no IC monofásicos independientes; el balance se logra regulando variables en el PCC.
- **Qué toma la tesis:** (i) el concepto de control *por fase* en red de 4 hilos y que el desbalance se corrige cooperativamente entre convertidores; (ii) que el secundario puede tener un objetivo explícito de balance en el PCC → base metodológica del "lazo de balance por fase". Respalda conceptualmente **V1** (tratar cada fase como subsistema controlable) y el lazo de balance.
- **En qué difiere la tesis:** Espina 2020 usa convertidores trifásicos four-leg *grid-forming* con droop P–ω/Q–V en una Micro-red AC aislada; la tesis usa IC *monofásicos grid-following* (Q_ref = 0) conectados a un alimentador conectado a la red, cada uno con su Micro-red DC aislada (sin bus DC común), por lo que la potencia entre fases no puede transferirse internamente por un bus DC compartido: solo puede "redistribuirse" modulando P_ref de cada IC.

#### F2. Espina, Cárdenas-Dobson, Simpson-Porco, Sáez, Kazerani (TPEL 2021) — [PARCIAL: intro, Sec. II completa, conclusión]
- **Referencia IEEE:** E. Espina, R. Cárdenas-Dobson, J. W. Simpson-Porco, D. Sáez y M. Kazerani, "A consensus-based secondary control strategy for hybrid AC/DC microgrids with experimental validation," *IEEE Trans. Power Electron.*, vol. 36, no. 5, pp. 5971–5984, 2021, doi: 10.1109/TPEL.2020.3031539. PDF abierto (versión autor): https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf); [BibTeX](https://www.control.utoronto.ca/~jwsimpson/bib/2020c.bib)
- **Problema:** el secundario en Micro-redes híbridas se había diseñado por separado para cada lado, ignorando la interacción AC–DC por la potencia del IC, lo que degrada el reparto de potencia y la dinámica; con múltiples IC aparecen corrientes circulantes. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Método:** primario estándar P/V droop en lado DC y P/f, Q/V droop en lado AC. Secundario distribuido por consenso (peer-to-peer, matriz de adyacencia A): ac-DSC restaura ω y E y hace consenso de P y Q en p.u.; dc-DSC restaura V_dc (V_i = V* + M_dc·P_dc + Ω_i) con consenso de P en p.u. que incluye términos cruzados con DG AC; ic-DSC actualiza la referencia de potencia del IC por integración de la diferencia de potencias p.u. AC vs DC (ec. 6), y con múltiples IC agrega un término de consenso entre IC (ec. 8) que evita corrientes circulantes. La dinámica de la red de comunicación determina la velocidad (A densa → rápido). — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Clave para la tesis:** el IC **no** es droop/grid-forming en el secundario: recibe un P_ref calculado por el secundario ("The power reference P*_IC-k for the single IC ... is updated as ..."); si el IC falla, el control se divide en dos sub-Micro-redes con secundarios independientes. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Resultado:** prototipo de laboratorio de 24 kW (U. de Chile) con 5 convertidores Triphase; ensayos de impactos de carga, plug-and-play y falla del IC; voltajes dentro de ±5 % y frecuencia dentro de banda; simulación con múltiples IC muestra consenso entre IC. Se deriva un modelo de lazo cerrado para análisis de pequeña señal (se desprecian lazos internos de corriente/tensión). — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Supuestos/limitaciones:** Micro-red trifásica balanceada; IC trifásicos; un bus DC común compartido por todos los DG DC; el terciario (p.ej., OPF para fijar razón de reparto entre IC) queda fuera de alcance ("The tertiary control level is outside the scope of this paper"). — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Qué toma la tesis:** primario droop V_dc–P en DG DC + secundario que restaura V_dc (**V6**); el IC recibe P_ref desde una capa superior (**V4**: IC como seguidor de potencia); la jerarquía primario/secundario/terciario y la separación de tiempos; la idea de que el secundario DC "ve" la potencia del IC como una perturbación/variable coordinada.
- **En qué difiere la tesis:** (a) la tesis no hace consenso global AC+DC: el secundario es local por Micro-red (**V2**), y el P_ref del IC lo fija el lazo de balance por fase y/o la envolvente de flexibilidad, no un consenso de reparto proporcional; (b) IC monofásicos con lado DC aislado por Micro-red, por lo que no existen corrientes circulantes entre IC por un bus DC (no hay camino DC común); (c) la Micro-red AC es el alimentador de distribución conectado a red, no una Micro-red AC aislada con DG droop.

#### F3. Tesis de magíster de E. Espina (U. de Chile, 2017) — [ABS: metadatos y resumen del repositorio; PDF bloqueado por verificación anti-bot]
- **Referencia:** E. A. Espina González, "Control droop por fase aplicado a Micro-Redes de 4 hilos," Tesis de Magíster en Ciencias de la Ingeniería, mención Eléctrica, FCFM, Universidad de Chile, Santiago, 2017. Profesor guía: Jesús Cárdenas Dobson (según el registro). Licencia CC BY-NC-ND 3.0 Chile. Enlace: https://repositorio.uchile.cl/handle/2250/146665 — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/146665)
  - Nota: un buscador atribuyó erróneamente la autoría a "Jesús Cárdenas Dobson"; la ficha del repositorio indica autor Espina González y profesor guía Cárdenas Dobson. — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/146665)
- **Problema/método/resultado:** estrategias de droop monofásico de P y Q (por fase) para Micro-redes de 4 hilos, simuladas en PLECS e implementadas en el sistema experimental de 4 hilos del Laboratorio de Control de Micro-Redes (U. de Chile); contribución principal: reparto de potencia por fase manteniendo condiciones nominales; propone además un lazo secundario que restaura los ángulos entre fases para mantener el sistema balanceado y evitar corriente espuria en el neutro. — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/146665)
- **Relacionado:** el perfil ANID de Espina lista un paper de congreso "Active power angle droop control per phase for unbalanced 4-wire microgrids". — [ANID](https://investigadores.anid.cl/es/public_search/researcher?id=40571)
- **Qué toma la tesis:** antecedente directo del "control por fase" en 4 hilos y de usar un lazo secundario con objetivo de balance/corriente de neutro → respalda **V1** y el lazo de balance por fase. Es también la herramienta (PLECS + droop) que la tesis reutiliza.
- **En qué difiere:** convertidores formadores de red con droop por fase en Micro-red AC; la tesis controla la potencia de IC seguidores de red.

#### F4. Tesis doctoral de E. Espina (2021) — [ABS]
- **Referencia:** E. Espina González, "Distributed Secondary Control of Hybrid ac/dc Microgrids," Tesis doctoral, University of Waterloo, Waterloo, ON, Canadá, 2021 (fecha de emisión 2021-10-25). Enlace: https://uwspace.uwaterloo.ca/handle/10012/17668 — [UWSpace](https://uwspace.uwaterloo.ca/handle/10012/17668)
  - **No verificado:** si es doble grado/cotutela con U. de Chile; el perfil ANID registra "Ingeniería Eléctrica, Universidad de Chile, 2021". No encontré la versión en repositorio.uchile.cl. — [ANID](https://investigadores.anid.cl/es/public_search/researcher?id=40571)
- **Contenido:** Micro-redes híbridas (AC + DC unidas por IC) con secundarios distribuidos que tratan el sistema como una sola entidad; dos variantes: consenso de potencia activa y minimización de costo operativo; dos modelos analíticos de lazo cerrado; validación en prototipo de 24 kW (un IC) y de 33 kW (varios IC). — [UWSpace](https://uwspace.uwaterloo.ca/handle/10012/17668)
- **Qué toma la tesis:** marco jerárquico y la variante económica (costo) como puente hacia el terciario energético de 15 min; respalda **V6** y la idea de que el P_ref del IC es una variable de coordinación de nivel superior (**V4**).
- **Diferencia:** igual que F2 (IC trifásicos, bus DC común, consenso global).

#### F5. Unamuno y Barrena (RSER 2015), Partes I y II — [ABS]
- **Referencias:**
  - E. Unamuno y J. A. Barrena, "Hybrid ac/dc microgrids—Part I: Review and classification of topologies," *Renew. Sustain. Energy Rev.*, vol. 52, pp. 1251–1259, 2015, doi: 10.1016/j.rser.2015.07.194 (DOI tomado del repositorio de Mondragon; **verificar** en Elsevier). Repositorio: https://ebiltegia.mondragon.edu/handle/20.500.11984/5652 — [eBiltegia](https://ebiltegia.mondragon.edu/handle/20.500.11984/5652); [EconPapers](https://econpapers.repec.org/RePEc:eee:rensus:v:52:y:2015:i:c:p:1251-1259)
  - E. Unamuno y J. A. Barrena, "Hybrid ac/dc microgrids—Part II: Review and classification of control strategies," *Renew. Sustain. Energy Rev.*, vol. 52, pp. 1123–1134, 2015, doi: 10.1016/j.rser.2015.07.186. Repositorio: https://ebiltegia.mondragon.edu/handle/20.500.11984/5653 — [EconPapers](https://econpapers.repec.org/RePEc:eee:rensus:v:52:y:2015:i:c:p:1123-1134); [eBiltegia](https://ebiltegia.mondragon.edu/handle/20.500.11984/5653)
  - **Ojo:** el título exacto de la Parte II es "...Review and classification of control strategies" (no solo "control strategies").
- **Contenido:** Parte I revisa topologías que combinan redes AC y DC con la red convencional; Parte II clasifica estrategias de control jerárquico (primario, secundario, terciario) para operación conectada y aislada. — [EconPapers II](https://econpapers.repec.org/RePEc:eee:rensus:v:52:y:2015:i:c:p:1123-1134); [EconPapers I](https://econpapers.repec.org/RePEc:eee:rensus:v:52:y:2015:i:c:p:1251-1259)
- **Qué toma la tesis:** vocabulario y clasificación para ubicar la topología propuesta (Micro-redes DC acopladas a una red AC trifásica de 4 hilos mediante IC monofásicos) y la jerarquía (**V2**, **V6**).
- **Diferencia:** revisión general; no se encontró en el resumen tratamiento de IC monofásicos por fase con lados DC independientes (gap, ver abajo).

#### F6. Loh, Li, Chai, Blaabjerg (TPEL 2013) — [ABS / MEM]
- **Referencia IEEE:** P. C. Loh, D. Li, Y. K. Chai y F. Blaabjerg, "Autonomous operation of hybrid microgrid with AC and DC subgrids," *IEEE Trans. Power Electron.*, vol. 28, no. 5, pp. 2214–2223, May 2013 [MEM: volumen/número/páginas no verificados], doi: 10.1109/TPEL.2012.2214792 (DOI verificado en registro ISC). Ficha AAU: https://vbn.aau.dk/da/publications/autonomous-operation-of-hybrid-microgrid-with-ac-and-dc-sub-grids — [ISC record](https://manuscript.isc.ac/Inventory/49/34703.htm); [AAU VBN](https://vbn.aau.dk/da/publications/autonomous-operation-of-hybrid-microgrid-with-ac-and-dc-sub-grids)
- **Contenido (según la cita que hace Espina 2021 del método de curvas droop normalizadas, ref. [22], cuya identidad con Loh 2013 NO verifiqué):** uso de curvas droop normalizadas a ambos lados del IC para generar el P_ref del IC y lograr reparto de potencia activa en ambos lados, sin control secundario. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Qué toma la tesis:** contraste: en Loh el IC decide autónomamente su potencia comparando frecuencia AC y V_dc normalizadas (IC "bidireccional droop"); la tesis **descarta** esa lógica para el IC y lo deja como seguidor de P_ref (**V4**), porque el lado AC es una red rígida (frecuencia impuesta por la red) donde la comparación normalizada no aporta información de carga local.
- **Diferencia:** Micro-red AC aislada trifásica, un IC, bus DC común.

#### F7. Nejabatkhah (PhD, U. Alberta, 2017) — [ABS]
- **Referencia:** F. Nejabatkhah, "Unbalanced voltage compensation using interfacing converters in hybrid AC/DC microgrids," Tesis doctoral, Dept. Electrical and Computer Engineering, University of Alberta, Edmonton, AB, Canadá, 2017. PDF (redirige a Scholaris): https://era.library.ualberta.ca/files/czk51vh18g/Nejabatkhah_Farzam_201709_PhD.pdf ; ficha: https://ualberta.scholaris.ca/items/7cedc5a9-a8d1-4d07-a77f-30d23bba7de6 — [ERA](https://era.library.ualberta.ca/items/e848c75e-0dbe-4e69-ade0-a3c37681f6a3); [Scholaris](https://ualberta.scholaris.ca/items/7cedc5a9-a8d1-4d07-a77f-30d23bba7de6)
  - Supervisor: **no verificado** (probablemente Y. W. Li, coautor de su libro *Smart Hybrid AC/DC Microgrids*, Wiley 2022, pero no confirmado en la portada). — [O'Reilly (capítulo libro)](https://www.oreilly.com/library/view/smart-hybrid-ac-dc/9781119598374/c09.xhtml)
- **Contenido:** compensación de tensión desbalanceada con convertidores de interfaz (IC) en tres configuraciones: un IC trifásico, IC trifásicos en paralelo e **IC monofásicos**; para el caso monofásico, coordinación de múltiples convertidores para compensar desbalance con nivel de compensación ajustable; reconoce como efectos adversos de operar bajo tensión desbalanceada las oscilaciones de potencia y el rizado de tensión del enlace DC, que busca reducir. — [ERA (vía búsqueda)](https://era.library.ualberta.ca/files/czk51vh18g/Nejabatkhah_Farzam_201709_PhD.pdf)
- **Qué toma la tesis:** antecedente directo de usar IC monofásicos en una Micro-red híbrida para mitigar desbalance (respalda el lazo de balance por fase y **V1**), y advertencia explícita sobre rizado DC/oscilación de potencia.
- **Diferencia:** se centra en compensación de *tensión* desbalanceada (secuencia negativa/cero) con IC que inyectan corrientes desbalanceadas; la tesis balancea *potencia activa por fase* con IC grid-following a Q_ref = 0. No verifiqué si en Nejabatkhah los IC monofásicos comparten un bus DC (probable).

#### F8. Rocabert, Luna, Blaabjerg, Rodríguez (TPEL 2012) — [PARCIAL: Sec. II]
- **Referencia IEEE:** J. Rocabert, A. Luna, F. Blaabjerg y P. Rodríguez, "Control of power converters in AC microgrids," *IEEE Trans. Power Electron.*, vol. 27, no. 11, pp. 4734–4749, Nov. 2012, doi: 10.1109/TPEL.2012.2199334. (Copia leída en SlideShare: https://www.slideshare.net/slideshow/06200347/43811952 ; no es acceso abierto oficial.) — [SlideShare](https://www.slideshare.net/slideshow/06200347/43811952)
- Definiciones: ver Pregunta 3.
- **Qué toma la tesis:** la definición formal de **grid-feeding** (= grid-following) para el IC (**V4**) y la justificación de que el IC necesita que otro elemento forme la tensión (aquí, la red de distribución). — [SlideShare](https://www.slideshare.net/slideshow/06200347/43811952)
- **Diferencia:** se limita a Micro-redes AC; no trata IC ni Micro-redes DC.

#### F9. Olivares et al. (TSG 2014) — [ABS / referencia verificada vía lista de referencias de Espina 2021]
- **Referencia IEEE:** D. E. Olivares *et al.*, "Trends in microgrid control," *IEEE Trans. Smart Grid*, vol. 5, no. 4, pp. 1905–1919, Jul. 2014 (volumen/páginas tal como aparecen en la bibliografía de Espina 2021), doi: 10.1109/TSG.2013.2295514 [MEM: DOI no verificado]. — [U. Toronto PDF (ref. [4])](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- Espina 2021 cita la "arquitectura de control jerárquico estándar" con refs. [3], [15], y Brandao 2017 cita Olivares como ref. [2] para la evolución de BT hacia Micro-redes. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf); [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- **Qué toma la tesis:** marco de jerarquía + funciones de gestión de energía (EMS) para justificar el terciario de 15 min (solo energía). No leí el texto completo en esta sesión; contenido detallado no verificado aquí.

#### F10. Bidram y Davoudi (TSG 2012) — [ABS]
- **Referencia IEEE:** A. Bidram y A. Davoudi, "Hierarchical structure of microgrids control system," *IEEE Trans. Smart Grid*, vol. 3, no. 4, pp. 1963–1976, Dec. 2012, doi: 10.1109/TSG.2012.2197425 (DOI **verificado** en catálogos/dblp). — [dblp](https://dblp.dagstuhl.de/rec/journals/tsg/BidramD12.html); [BVB](https://bvbvf1.bib-bvb.de/vufind/PrimoRecord/cdi_proquest_journals_1759349321)
- **Contenido:** revisión de la estructura jerárquica primario/secundario/terciario que cubre desempeño estático, dinámico y aspectos económicos, compara enfoques y discute la coordinación entre niveles. — [BVB](https://bvbvf1.bib-bvb.de/vufind/PrimoRecord/cdi_proquest_journals_1759349321)
- **Qué toma la tesis:** la separación de niveles y escalas de tiempo para **V2/V6** y el terciario energético.

#### F11. Guerrero et al. (TIE 2011) — [MEM]
- **Referencia IEEE:** J. M. Guerrero, J. C. Vásquez, J. Matas, L. G. de Vicuña y M. Castilla, "Hierarchical control of droop-controlled AC and DC microgrids—A general approach toward standardization," *IEEE Trans. Ind. Electron.*, vol. 58, no. 1, pp. 158–172, Jan. 2011, doi: 10.1109/TIE.2010.2066534. [MEM: autores y páginas desde conocimiento previo; DOI entregado por el usuario, no re-verificado en esta sesión.]
- **Qué toma la tesis:** la jerarquía de tres niveles inspirada en sistemas eléctricos (primario droop local, secundario de restauración, terciario de flujo con la red) aplicada tanto a AC como a DC → respalda **V6** (Micro-red DC con droop + secundario de restauración de V_dc).
- **Gap:** no pude leer el texto en esta sesión.

#### F12. Dragičević, Lu, Vásquez, Guerrero (TPEL 2016) — [referencia verificada vía bibliografía de Espina 2021]
- **Referencia IEEE:** T. Dragičević, X. Lu, J. C. Vasquez y J. M. Guerrero, "DC microgrids—Part I: A review of control strategies and stabilization techniques," *IEEE Trans. Power Electron.*, vol. 31, no. 7, pp. 4876–4891, Jul. 2016, doi: 10.1109/TPEL.2015.2478859 [MEM: DOI no verificado]. — [U. Toronto PDF (ref. [5])](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- Espina 2021 usa "the standard power-voltage (P/V) droop controller [27]" como primario DC, consistente con la línea de Dragičević. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- **Qué toma la tesis:** droop V_dc–P (resistencia virtual) en DER DC, secundario de restauración de V_dc y estabilización (cargas de potencia constante) → **V6**. No leí el texto en esta sesión.

#### F13. Brandao, Caldognetto, Marafão, Simões, Pomilio, Tenti (TSG 2017) — [TC parcial: intro, Sec. IV–VII] — **paper adicional clave**
- **Referencia IEEE:** D. I. Brandao, T. Caldognetto, F. P. Marafão, M. G. Simões, J. A. Pomilio y P. Tenti, "Centralized control of distributed single-phase inverters arbitrarily connected to three-phase four-wire microgrids," *IEEE Trans. Smart Grid*, vol. 8, no. 1, pp. 437–446, Jan. 2017, doi: 10.1109/TSG.2016.2586744. PDF abierto (UNESP): https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- **Problema:** controlar el flujo de potencia **entre fases** de un sistema BT trifásico de 4 hilos usando convertidores monofásicos conectados arbitrariamente (fase-neutro o fase-fase), para mejorar calidad de energía en el PCC, perfil de tensión y pérdidas. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- **Método:** organización maestro/esclavo: los generadores electrónicos (EG) monofásicos son esclavos de un controlador maestro (MC) centralizado. En cada ciclo de control (de "pocos períodos de la tensión de línea") el MC consulta a cada EG su P, Q, P_min/P_max (según el estado de su almacenamiento) y potencia aparente nominal/de sobrecarga; calcula coeficientes de escalamiento por fase (α_Pm, α_Qm) y los difunde a los EG de cada fase. La compensación del desbalance de *corriente activa* requiere EG con almacenamiento; la de reactiva no. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- **Resultado:** caso #4: con P_PCC de referencia (11; 11; 9,5) kW, los EG de la fase a absorben energía (P_Gat = −2,00 kW) y los de b y c inyectan (6,75 y 8,65 kW), las corrientes de red quedan balanceadas y el flujo neto por el PCC prácticamente nulo; las corrientes homopolares solo las compensan los inversores fase-neutro. Requiere un enlace de comunicación confiable pero **no crítico en tiempo**. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- **Limitaciones:** solo simulación (red urbana real); trabajo futuro: inversores en modo fuente de tensión, coexistencia con trifásicos, Micro-redes de 3 hilos. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- **Qué toma la tesis:** es el antecedente más cercano a **V1 + V4 + lazo de balance**: convertidores monofásicos por fase, cada uno con su fuente/almacenamiento propio, controlados como fuentes de corriente que siguen referencias de potencia fijadas por un lazo supervisor que redistribuye potencia entre fases respetando P_min/P_max informados por cada unidad (análogo a la "envolvente de flexibilidad" que el secundario de cada Micro-red entrega).
- **Diferencia:** EG individuales (no Micro-redes DC con primario/secundario propio); compensa también Q y armónicos; maestro único centralizado; no aborda rizado DC de 100 Hz en el texto revisado.

#### F14. Otros adicionales (solo referencia/resumen)
- Q. Sun, J. Zhou, J. M. Guerrero y H. Zhang, "Hybrid three-phase/single-phase microgrid architecture with power management capabilities," *IEEE Trans. Power Electron.*, vol. 30, no. 10, pp. 5964–5977, Oct. 2015 (datos según bibliografía de Brandao 2017). Propone una unidad de reparto de potencia (PSU) en el PCC formada por tres convertidores monofásicos back-to-back. — [UNESP PDF (ref. [5])](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf); [resumen vía búsqueda](https://vbn.aau.dk/files/206548379/DEF_main_document_JOZ.pdf) [ABS]
- S. Peyghami, H. Mokhtari y F. Blaabjerg, "Autonomous operation of a hybrid AC/DC microgrid with multiple interlinking converters," *IEEE Trans. Smart Grid*, vol. 9, no. 6, pp. 6480–6488, 2018, doi: 10.1109/TSG.2017.2713941. Con múltiples IC sobre un bus DC común, los droop basados en V_dc crean potencia circulante por resistencias de línea; proponen superponer una frecuencia en la subred DC. — [AAU VBN PDF](https://vbn.aau.dk/ws/files/265984633/Hybrid.R2.V1.pdf) [ABS]
- P. Siratarnsophon *et al.*, "Interphase power flow control via single-phase elements in distribution systems," *Clean Technol.* (MDPI), vol. 3, no. 1, art. 3, 2021 [revista/año inferidos de la URL, **verificar**]: ruteo de potencia activa entre fases mediante elementos monofásicos. — [MDPI](https://www.mdpi.com/2571-8797/3/1/3) [ABS]

### Inferences
- Ningún trabajo hallado reproduce exactamente la arquitectura de la tesis (N_φ Micro-redes DC por fase, cada una con IC monofásico grid-following, sin bus DC común, con jerarquía completa dentro de cada Micro-red). La combinación Espina (jerarquía + P_ref del IC desde el secundario) + Brandao (monofásicos por fase como esclavos de potencia con límites P_min/P_max) es la base más defendible para el estado del arte.
- Al no existir bus DC común, la tesis evita por construcción las corrientes circulantes entre IC que motivan Espina 2021 (ec. 8) y Peyghami 2018; esto es un argumento a favor de **V1** que puede citarse contrastando con esos trabajos.
- La transferencia "entre fases" en la tesis no es física dentro del sistema de Micro-redes (no hay acople DC), sino que se logra a través de la red AC: subir P en las Micro-redes de una fase y bajarla en otra modifica el desbalance visto aguas arriba (igual que Brandao caso #4, donde los EG de la fase a absorben y los de b/c inyectan).

### Gaps
- No leí el texto completo de Espina 2020 (acceso abierto en repositorio U. Chile, pero WebFetch bloqueado por verificación anti-bot "Anubis"); detalles de los tres secundarios en el PCC sin verificar.
- No pude abrir el PDF de la tesis de magíster 2017 (mismo bloqueo) ni el de Nejabatkhah (403).
- Volumen/número/páginas de Loh 2013, autores/páginas de Guerrero 2011 y DOIs de Olivares 2014 y Dragičević 2016 marcados [MEM]; verificar en IEEE Xplore.
- Supervisor de Nejabatkhah y carácter cotutela de la tesis doctoral de Espina no verificados.

---

## Pregunta 1: ¿Qué trabajos usan IC monofásicos por fase con lados DC independientes (sin bus DC común)? ¿Cómo manejan el rizado de potencia de 100 Hz?

### Takeaway
El trabajo más cercano es Brandao et al. (TSG 2017): inversores monofásicos independientes, cada uno con su propia fuente/almacenamiento, conectados fase-neutro o fase-fase y coordinados para mover potencia entre fases; pero son unidades individuales, no Micro-redes DC. Nejabatkhah (2017) estudia IC monofásicos en Micro-redes híbridas y reconoce el rizado DC como efecto adverso. No encontré ningún trabajo que trate explícitamente el rizado de 100 Hz en IC monofásicos por fase con Micro-redes DC aisladas por fase.

### Cited Findings
- Brandao et al.: cada EG informa al maestro su fase de conexión y su P_min/P_max "on the basis of the state of its energy storage", es decir, cada inversor tiene su propio lado DC; los EG con almacenamiento pueden entregar o absorber potencia activa para balancear. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- Brandao et al. citan como antecedente [13] (Caldognetto *et al.*, COBEP 2015): compensación de desbalance con inversores monofásicos exclusivamente fase-neutro, aplicando el control por potencia independientemente en cada fase con coeficientes por fase. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)
- Sun *et al.* 2015 resuelven el reparto entre fases con un equipo centralizado (PSU de tres convertidores monofásicos back-to-back en el PCC), es decir, *con* acople DC común en el PSU — enfoque opuesto a la tesis. — [resumen vía búsqueda](https://vbn.aau.dk/files/206548379/DEF_main_document_JOZ.pdf)
- Nejabatkhah 2017 incluye configuración de IC monofásicos y señala oscilaciones de potencia y rizado de tensión del enlace DC como efectos adversos de operar con tensión desbalanceada. — [ERA](https://era.library.ualberta.ca/files/czk51vh18g/Nejabatkhah_Farzam_201709_PhD.pdf)
- En sistemas híbridos monofásicos AC/DC, el lado DC recibe corriente de segundo armónico producto de la componente de doble frecuencia de la potencia AC, mientras el IC mantiene V_dc. — [VDE Verlag](https://www.vde-verlag.de/proceedings-en/566262046.html)
- La potencia oscilante de cargas monofásicas aparece como corriente armónica en el lado DC; compensarla localmente permite reducir el condensador DC. — [arXiv 2512.24170](https://arxiv.org/pdf/2512.24170.pdf)
- En el texto revisado de Brandao 2017 no aparece discusión del rizado de 2ω (búsqueda de "ripple"/"double"/"dc-link" sin resultados pertinentes). — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)

### Inferences
- Física básica: un IC monofásico que inyecta P con FP unitario tiene p(t) = P·(1 − cos 2ωt); la componente de 100 Hz de amplitud P debe ser absorbida por el condensador del enlace DC (o por un desacoplamiento activo). En una Micro-red DC aislada por fase, esa ondulación no se cancela con las otras dos fases (como sí ocurre en un IC trifásico balanceado o en un bus DC común trifásico), por lo que la tesis debe: (i) dimensionar C_dc del IC o del bus de la Micro-red para el rizado admisible, (ii) filtrar V_dc (notch/LPF a 100 Hz) en la medición que usan el droop V_dc–P y el secundario, para no propagar 100 Hz a los P_ref de los DER y del BESS/VE, y (iii) opcionalmente usar una etapa de desacoplamiento de potencia. Esto debe declararse como supuesto/limitación del modelo promedio.
- Sin bus DC común, la tesis no puede "transferir" potencia entre fases internamente; ese es un rasgo diferenciador frente a Sun 2015 (PSU back-to-back) y debe justificarse (costo, independencia de cada cliente, referencias DC 0V_a/0V_b/0V_c no unidas al neutro → aislamiento galvánico o al menos ausencia de camino de corriente entre Micro-redes).

### Gaps
- No encontré trabajos con Micro-redes DC completas (con primario/secundario) por fase conectadas a red BT de 4 hilos vía IC monofásicos independientes; tampoco tratamiento explícito del rizado de 100 Hz en esa configuración. Sugerencia de búsqueda futura: "single-phase DC microgrid" + "second-order ripple" + "power decoupling"; "residential DC nanogrid single-phase grid interface".
- No verifiqué si Nejabatkhah usa IC monofásicos con lados DC separados o un bus común.

---

## Pregunta 2: ¿Cómo encaja la arquitectura de la tesis en la jerarquía primario/secundario/terciario y dónde se ubica el "lazo rápido de balance por fase"?

### Takeaway
La tesis sigue la jerarquía clásica (Guerrero 2011, Bidram 2012, Olivares 2014) *dentro* de cada Micro-red DC (primario droop V_dc–P + secundario de restauración de V_dc), con el IC como actuador de potencia cuyo P_ref lo fija una capa superior —exactamente como en el ic-DSC de Espina 2021—. El lazo de balance por fase es funcionalmente un control **secundario de nivel sistema** (objetivo en el PCC/alimentador, como los secundarios de PCC de Espina 2020 y el maestro de Brandao 2017), que corre más rápido que el terciario de 15 min pero más lento que el primario, y que actúa solo sobre los P_ref de los IC dentro de la envolvente de flexibilidad entregada por cada secundario.

### Cited Findings
- Jerarquía de tres niveles (primario, secundario, terciario) que abarca desempeño estático, dinámico y económico, con coordinación entre niveles. — [BVB (Bidram 2012)](https://bvbvf1.bib-bvb.de/vufind/PrimoRecord/cdi_proquest_journals_1759349321)
- Unamuno y Barrena Parte II clasifican el control de Micro-redes híbridas en primario, secundario y terciario para operación conectada y aislada. — [EconPapers](https://econpapers.repec.org/RePEc:eee:rensus:v:52:y:2015:i:c:p:1123-1134)
- Espina 2021: el secundario "is the middle layer of the standard hierarchical control architecture"; su objetivo típico es restaurar frecuencia (AC) y tensión promedio (AC o DC) manteniendo el reparto. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- Espina 2021: el P_ref del IC se actualiza en el nivel secundario (ec. 6/8); la razón de reparto entre IC requiere estudios tipo OPF "typically utilized at the hierarchical tertiary control level". — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- Espina 2021: el modelo de lazo cerrado desprecia lazos internos de corriente/tensión "as they are not relevant on the time-scale of secondary control" → separación de escalas de tiempo. — [U. Toronto PDF](https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf)
- Espina 2020: tres secundarios regulan frecuencia, tensión y **fase en el PCC** para lograr tensión balanceada → el balance es un objetivo legítimo de nivel secundario. — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/177613)
- Espina 2017: lazo secundario que restaura ángulos entre fases para mantener el sistema balanceado y evitar corriente de neutro. — [Repositorio U. Chile](https://repositorio.uchile.cl/handle/2250/146665)
- Brandao 2017: el maestro opera por ciclos de "pocos períodos de la tensión de línea", con comunicación no crítica en tiempo, usando límites P_min/P_max por unidad y negociación con el DSO. — [UNESP PDF](https://repositorio.unesp.br/bitstream/11449/165429/1/WOS000391724500043.pdf)

### Inferences
- Mapa propuesto (para la tesis):
  - **Nivel 0 (lazos internos):** corriente del IC (PLL + PR/dq monofásico) y de los convertidores DC/DC — ms.
  - **Primario (por convertidor):** droop V_dc–P en PV/BESS/VE; IC sigue P_ref (no participa en el droop) — decenas de ms.
  - **Secundario por Micro-red (V2):** restaura V_dc, respeta SoC/límites BESS/VE, calcula envolvente [P_min, P_max] del IC — s.
  - **Lazo de balance por fase (sistema):** usa mediciones del alimentador/PCC y reparte ajustes ΔP_ref entre los IC de cada fase dentro de sus envolventes — s a decenas de s (análogo al maestro de Brandao y a los secundarios de PCC de Espina 2020). Debe ser más lento que el secundario de cada Micro-red (o coordinado vía la envolvente) para evitar interacción dinámica: el secundario "absorbe" el cambio de P_ref del IC restaurando V_dc.
  - **Terciario central (15 min):** despacho energético (puntos de operación base de cada Micro-red); el balance rápido se superpone como corrección.
- Nombrarlo "secundario de sistema" o "control de balance de nivel intermedio" y justificar que en la literatura (Espina 2020; Bidram/Olivares) las funciones de calidad de energía en el PCC se asignan al nivel secundario.

### Gaps
- No verifiqué en texto completo si Bidram 2012 u Olivares 2014 asignan explícitamente la compensación de desbalance al nivel secundario (se recuerda así para Savaghebi *et al.*, pero no se verificó en esta sesión).
- No encontré tiempos de muestreo/ancho de banda recomendados para un lazo de balance de potencia por fase sobre múltiples IC.

---

## Pregunta 3: ¿Cuál es la definición precisa de grid-forming, grid-following (grid-feeding) y grid-supporting según Rocabert et al.?

### Takeaway
Rocabert *et al.* (2012) definen: **grid-forming** = fuente de tensión AC ideal con baja impedancia de salida que fija amplitud y frecuencia; **grid-feeding** (lo que hoy se llama grid-following) = fuente de corriente ideal en paralelo con alta impedancia, diseñada para entregar potencia a una red ya energizada; **grid-supporting** = intermedio, en versión fuente de corriente (necesita un formador de red) o fuente de tensión con impedancia de enlace (puede operar conectado o aislado). El IC de la tesis es grid-feeding (V4).

### Cited Findings
- Grid-forming: "can be represented as an ideal ac voltage source with a low-output impedance", fija magnitud de tensión y frecuencia de la red local mediante lazo cerrado. — [Rocabert 2012, Sec. II (SlideShare)](https://www.slideshare.net/slideshow/06200347/43811952)
- Grid-feeding: "mainly designed to deliver power to an energized grid", representado como "an ideal current source connected to the grid in parallel with high impedance"; como fuente de corriente "needs a generator or a power converter to form the grid voltage", por lo que no puede operar aislado por sí solo. — [Rocabert 2012](https://www.slideshare.net/slideshow/06200347/43811952)
- Grid-supporting fuente de corriente: "an ideal ac-controlled current source in parallel with a shunt impedance"; "needs at least one grid former to operate". — [Rocabert 2012](https://www.slideshare.net/slideshow/06200347/43811952)
- Grid-supporting fuente de tensión: "an ideal ac voltage source in series with a link impedance"; "can operate in both grid-connected and island mode". Objetivo común de los grid-supporting: contribuir a regular frecuencia y amplitud de tensión. — [Rocabert 2012](https://www.slideshare.net/slideshow/06200347/43811952)
- La Fig. 1 del paper presenta (a) grid-forming, (b) grid-feeding, (c) grid-supporting fuente de corriente, (d) grid-supporting fuente de tensión. — [resumen vía búsqueda/USPTO](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/12107509)

### Inferences
- El IC de la tesis (fuente de corriente sincronizada por PLL, P_ref externo, Q_ref = 0) es **grid-feeding** en terminología de Rocabert; "grid-following" es el término moderno equivalente (no aparece como tal en la sección leída de Rocabert). Si en el futuro el lazo de balance modulara P_ref en función de mediciones de tensión/desbalance local, el IC pasaría a ser **grid-supporting tipo fuente de corriente**, que sigue requiriendo un formador de red (el alimentador/red de distribución).
- En el lado DC, los DER con droop V_dc–P actúan como "formadores" colectivos del bus DC de cada Micro-red (análogo DC del grid-forming/supporting de tensión), mientras el IC es una carga/fuente de potencia controlada desde el punto de vista DC.
- Consecuencia: en isla (pérdida de red), el IC grid-feeding no puede sostener la fase AC; la tesis debe declarar operación conectada a red como supuesto.

### Gaps
- Leí solo la Sec. II de Rocabert (primeros ~100 k caracteres de la copia); no verifiqué en la fuente oficial IEEE la redacción exacta. La copia en SlideShare no es acceso abierto oficial.
