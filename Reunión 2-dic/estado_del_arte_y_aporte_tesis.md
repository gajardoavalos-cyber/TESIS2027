# Estado del arte y diferenciación del aporte: balance de fases con Micro-redes DC monofásicas

**Preparado:** 1-dic-2026. **Alcance:** búsqueda dirigida a la novedad del lazo rápido (opción C). No es una revisión sistemática.
**Nivel de verificación de cada trabajo:**
- **L**: leído (texto completo o casi completo);
- **R**: solo resumen o metadatos;
- **B**: solo fragmentos del buscador. Un trabajo marcado B **no debe citarse en la tesis sin leerlo antes**.

---

## 1. Qué se buscó

Se buscaron trabajos que hagan alguna de estas tres cosas:
1. compensar desbalance en redes de baja tensión con convertidores o baterías monofásicos;
2. compensar desbalance con Micro-redes híbridas AC/DC y sus IC;
3. repartir una corrección entre varios recursos con límites de energía.

Para cada uno interesa:
- dónde mide;
- qué equilibra;
- cómo reparte entre varios recursos de una misma fase;
- cómo trata la energía disponible;
- en qué escala de tiempo actúa;
- si demuestra alguna garantía.

---

## 2. Tabla comparativa

| Trabajo | Ver. | Recurso | Medición / objetivo | Reparto entre varios recursos de la misma fase | Energía / SoC | Escala | Garantías |
|---|---|---|---|---|---|---|---|
| Pinthurat y Hredzak, arXiv:2011.06181 (2020, preprint) | L | baterías domiciliarias monofásicas con FV | potencia activa por fase en una barra, para reducir corriente de neutro; agrupamiento distribuido de los hogares por fase (consenso) | **no da regla**: solo fija la meta por fase (mín. de los intercambios, o $\min\sum\lvert P_b\rvert$) | límites de SoC mencionados sin fórmula; heurística "preferir SoC cercano a 50 %"; excluye a los que no quieren participar | tiempo real, sin período declarado | **ninguna** |
| Duan et al., *Energies* 19(10):2373 (2026) | L* | 6 BESS monofásicas | factor de desbalance de corriente (IUF) en el PCC, en la recompensa | **no hay regla**: coordinación implícita por una política aprendida (MADDPG) | SoC y rampas por recorte de la acción | tiempo real; entrenamiento fuera de línea | **ninguna** (solo simulación, un día) |
| Fang et al., arXiv:2611.13173 (2026, preprint) | R | baterías distribuidas | límites de tensión e inyección en red desbalanceada (envolventes dinámicas, DOE) | no indicado | dentro de una programación de 24 h | **programación horaria**, no lazo | exactitud de la relajación SDP |
| Mexis et al., IEEE (2022), "Coordinated control of three single-phase BESS inverters…" | B | 3 BESS monofásicas, una por fase | controlador superior con corrientes del alimentador; mitiga desbalance de tensión | aparentemente una por fase: sin reparto | sin verificar | sin verificar | sin verificar |
| "Strategy for compensation of unbalanced powers in LV residential networks using distributed single-phase battery systems", *EPSR* (2022) | B | baterías domiciliarias agrupadas por fase | compensa potencias desbalanceadas en una barra, minimizando el intercambio con la red | control cooperativo por grupo; regla sin verificar | límites de carga y disposición a participar | sin verificar | sin verificar |
| Micro-redes híbridas AC/DC con IC que compensan secuencia negativa (p. ej. TSG 2024; tesis U. Windsor) | B | IC de **una** Micro-red híbrida | secuencia negativa del lado AC **dentro** de la Micro-red | reparto de la carga desbalanceada entre IC (droop o consenso) | no es el foco | control primario y secundario (ms a s) | estabilidad del control |
| Espina et al., TPEL 2021; tesis doctoral (Waterloo, 2021) | R | IC de una Micro-red híbrida (uno o varios) | tensión y frecuencia AC, tensión DC; reparto sin corrientes circulantes | consenso entre IC | no es el foco | secundario | estabilidad; validación experimental |
| Hao et al., TPWRS 2015 | R | flotas de cargas o baterías | — | — | **batería equivalente** de una flota (potencia y energía) | planificación | caracterización del agregado |
| Lu et al., TIE 2014 | R | baterías en Micro-red DC | — | droop adaptativo según potencia del SoC | equilibrio de SoC | primario | estabilidad |

\* Duan et al.: el resumen y la primera parte del cuerpo se leyeron textualmente; el resto, mediante un resumen.

---

## 3. Qué muestra la tabla

**El problema existe y está activo.** Compensar desbalance en baja tensión con baterías monofásicas distribuidas es un tema vigente, con trabajos de 2020 a 2026. Eso juega a favor de la tesis: el problema es relevante y no es una invención. También significa que no puedes decir "nadie ha usado almacenamiento monofásico para equilibrar fases". Eso sería falso.

**Los hogares coordinados son los que han estudiado.** Ninguno de los trabajos leídos usa **Micro-redes DC completas** detrás de un IC monofásico, con su propio balance interno (FV, cargas, BESS, EV) y una envolvente que informan hacia afuera. En los trabajos de Micro-redes híbridas, el IC compensa el desbalance **dentro** de su propia Micro-red, no el de un alimentador compartido por varias.

**El vacío más claro es el reparto con garantía.** En los dos trabajos leídos que tienen varios recursos por fase, el reparto dentro de la fase no tiene regla explícita. Pinthurat y Hredzak usan una heurística de SoC; Duan et al., una política aprendida. Ninguno demuestra que una batería no se vacía. La opción C aporta tres cosas que ahí no aparecen:
1. una regla explícita, deducida de un requisito (utilización igual);
2. una cota de potencia firme con una demostración de no agotamiento (Teorema 2′);
3. un precio por fase que resume el estado.

**La escala intermedia está poco cubierta.** Los trabajos se reparten entre control en tiempo real sin garantías de energía (Duan, Pinthurat) y programación horaria con garantías de red (Fang). Tu lazo de 1 s con cotas de energía demostradas queda entre los dos.

---

## 4. Cómo enunciar el aporte con lo que se sabe hoy

Las tres frases siguientes se pueden sostener con lo leído. Están escritas para no afirmar más de lo verificado.

1. Se propone un lazo rápido por fase que equilibra la potencia activa en la cabecera de un alimentador de baja tensión usando solo los convertidores de interconexión de Micro-redes DC conectadas a fases distintas. El control interno de cada Micro-red no se modifica, y cada una informa solo una envolvente.
2. Se define la potencia firme de cada Micro-red, que une en una cota el límite del convertidor y la energía disponible en un horizonte. Se demuestra que acotar el aporte por ella impide que alguna Micro-red agote su energía antes del fin del compromiso.
3. El reparto dentro de cada fase se formula como un despacho por igual costo incremental. Su solución generaliza los factores de participación clásicos, iguala la utilización de la potencia firme y entrega un precio por fase como interfaz hacia un control superior.

**Frase que no se puede escribir todavía:** "es el primer trabajo que…". Para eso faltan los trabajos marcados B y una búsqueda más sistemática (sección 5).

**Aportes posibles que aún no están hechos:**
- la coordinación entre fases cuando una satura (hallazgo del 27-nov);
- el consenso entre IC de una misma fase acoplado al PI de cabecera.

Si se resuelven, se suman como cuarto y quinto aporte.

---

## 4bis. Hallazgos de la segunda búsqueda (1-dic, tarde)

| Trabajo | Ver. | Qué hace | Relación con la tesis |
|---|---|---|---|
| M. Xiao, H. Zheng, *Energies* 19(13):2995 (2026) | L* | Convertidor trifásico de cuatro ramas en la **cabecera** de un área de transformador de BT. Mide la potencia por fase en la cabecera y fija $P_{\mathrm{ref},i}=\bar P-P_i$. Un PI genera la potencia total. Sin baterías ni límites de energía; sin garantías formales. | **Respalda tu medición** $e_\phi=P_{h,\phi}-\bar P_h$: es la misma ley de error de fase, publicada en 2026. Se diferencia en que usa un solo convertidor trifásico, sin energía que cuidar ni reparto entre recursos. |
| M. U. Hashmi et al., arXiv:2002.04177 (2020, preprint) | L* | Almacenamiento en un alimentador de BT: una batería con selector de fase, o tres baterías, una por fase. La fase más cargada descarga y la menos cargada carga. **Horarios fijos**, sin modelo de SoC; los algoritmos de control quedan como trabajo futuro. | Confirma el vacío: el control en tiempo real con límites de energía era trabajo futuro para ellos. |
| "Interphase power flow control via single-phase elements in distribution systems" (ResearchGate 348450872) | B | Control simple en la cabecera que equilibra la potencia activa entre fases con elementos monofásicos. | Muy cercano en la idea de "equilibrar en cabecera". **Hay que leerlo** (403 en línea). |
| "Intra- and inter-phase power management and control of a residential microgrid" (ResearchGate 332384044) | B | Convertidores monofásicos *back-to-back* entre fases, más una capa secundaria de balance. | Otra forma de mover potencia entre fases: por convertidores entre fases, no por Micro-redes con energía propia. |
| Regla de capacidad de 4 horas para almacenamiento (NREL; CPUC/CAISO) | R | En los mercados de capacidad de EE. UU., el almacenamiento recibe crédito completo si puede sostener su potencia durante 4 h. | **Respaldo para la potencia firme y para $\Theta=4$ h**: la industria ya mide la capacidad de una batería como la potencia que puede sostener durante una duración fijada. Tu $F_k=\min(\Pi_k,W_k/\Theta)$ es la misma idea, aplicada en línea. La fórmula exacta de los mercados no se verificó. |

\* Lectura parcial: la página se truncó y el resto se obtuvo mediante un resumen.

---

## 5. Qué falta leer (prioridad)

1. **EPSR 2022**, "Strategy for compensation of unbalanced powers in LV residential distribution networks using distributed single-phase battery systems" (ScienceDirect PII S0378779622004539). Es el más cercano en planteamiento: grupos de baterías por fase, límites de carga y disposición a participar. Hay que ver si tiene una regla de reparto dentro del grupo y alguna garantía de energía. Es posible que sea la versión publicada del trabajo de Pinthurat y Hredzak; hay que confirmarlo. Acceso por el proxy de la biblioteca USACH.
2. **Mexis et al., 2022**, IEEE Xplore doc. 9870860. Usa un controlador superior con medición del alimentador, que es lo más parecido a tu cabecera. Hay que ver si trata la energía.
3. **Phase balancing using energy storage in power grids under uncertainty** (ResearchGate 276296549) y **Towards phase balancing using energy storage** (ResearchGate 339199664). Tienen un algoritmo distribuido en tiempo real con almacenamiento. No se pudieron abrir (403).
4. **Búsqueda sistemática** en IEEE Xplore y Scopus con estas cadenas:
   - `("phase balancing" OR "phase unbalance" OR "current unbalance") AND ("single-phase" AND (storage OR battery OR microgrid)) AND ("low voltage" OR feeder)`;
   - `("DC microgrid" AND "interlinking converter" AND unbalance)`;
   - `("participation factor" AND (battery OR storage) AND "state of charge")`.

   Filtra de 2015 en adelante y registra cada trabajo en esta misma tabla.

Cuando estén leídos los tres primeros, esta tabla se convierte directamente en la sección de estado del arte del capítulo 2 de la tesis.

---

## Fuentes

- W. Pinthurat, B. Hredzak, "Dynamic power balancing algorithm for single-phase energy storage systems in LV distribution network with unbalanced PV systems distribution," arXiv:2011.06181, 2020. https://arxiv.org/abs/2011.06181
- Duan et al., "Coordinated energy storage optimization for power quality in high-renewable distribution networks," *Energies*, vol. 19, no. 10, 2373, 2026. https://www.mdpi.com/1996-1073/19/10/2373
- Fang et al., "DOE-constrained distributed battery coordination in unbalanced distribution networks," arXiv:2611.13173, 2026. https://arxiv.org/abs/2611.13173
- Mexis et al., "Coordinated control of three single-phase BESS inverters using local measurements to mitigate voltage unbalance," IEEE, 2022. https://ieeexplore.ieee.org/document/9870860/
- "Strategy for compensation of unbalanced powers in LV residential distribution networks using distributed single-phase battery systems," *Electric Power Systems Research*, 2022. https://www.sciencedirect.com/science/article/abs/pii/S0378779622004539
- "Coordinated control strategy of hybrid AC/DC microgrid for power quality improvement under unbalanced AC conditions," IEEE Trans. Smart Grid, 2024. https://upcommons.upc.edu/server/api/core/bitstreams/39d12286-f60d-4d02-8851-f52fb5d98b13/content
- "Decentralized control of unbalanced hybrid AC/DC microgrids for maximum loadability," tesis, U. Windsor. https://uwindsor.scholaris.ca/items/8e59b7aa-48e2-404f-b0d9-de91b3c09e8e
- Kongtrakul et al., "Comprehensive review and a novel technique on voltage unbalance compensation," *IET Smart Grid*, 2023. https://ietresearch.onlinelibrary.wiley.com/doi/10.1049/stg2.12106
- E. Espina et al., TPEL 2021. https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf ; tesis doctoral: https://uwspace.uwaterloo.ca/handle/10012/17668
