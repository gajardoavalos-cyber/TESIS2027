# Propuesta de nuevo control del IC monofásico, basada en la tesis de magíster del Prof. Espina

**Fecha:** 18 de diciembre de 2026
**Modelo de partida:** `Simulación/Alimentador_BT4H_IC_fase_1.plecs` (y su `.autosave` del 18-dic)
**Fuente metodológica:** E. Espina, *Control droop por fase aplicado a Micro-redes de 4 hilos*, tesis de Magíster en Ciencias de la Ingeniería, mención Eléctrica, Universidad de Chile, 2017 (profesor guía J. R. Cárdenas). Capítulo III, pp. 20–40 del documento (pp. 30–50 del PDF).

> **Cómo usar este documento.** La sección 0 es lo que dices en los primeros dos minutos de la reunión. La sección 1 explica tu modelo actual bloque a bloque, para que puedas responder si el profesor apunta a cualquier bloque. La sección 2 resume lo que el profesor hizo en su tesis. La sección 3 es la propuesta nueva, también bloque a bloque. Las secciones 4 a 7 son las escalas de tiempo, los ensayos de validación, las diferencias con su tesis y las preguntas probables con sus respuestas.

> **Actualización (18-dic, versión 3):** el control quedó ordenado en 7 subsistemas (B0 a B6), cada uno con sus bloques nativos unidos por cables reales. Además, se corrigieron 4 conexiones que PLECS rechazaba en la versión 2: el detalle está en la sección 13.0 de la guía.
>
> **Actualización (18-dic, versión 2): implementado solo con bloques nativos de PLECS** en `Simulación/Alimentador_BT4H_IC_Espina.plecs`. Se usan Gain, Sum, Product, Math, Trigonometric Function, Abs, Min/Max, Constant, Saturation, Discrete Transfer Fcn, Discrete Integrator y Discrete PID Controller. En todo el modelo no queda ningún bloque Function ni C-Script.
> - Valores finales: $S_{IC} = 6$ kVA ($\hat I_{max} \approx 38{,}6$ A, para tener margen sobre 5 kW) y ensayo de Q con $Q^* = 2000$ var desde 1,7 s.
> - Los PI (del PLL y de potencia) son el bloque «Discrete PID Controller» de la librería, configurado como PI. Los de potencia tienen saturación externa y anti-windup por *back-calculation*.
> - La convención generador se logra con un Gain = −1 en la entrada del control; el amperímetro físico no se tocó.
> - La explicación bloque a bloque del modelo construido está en `guia_estudio_alimentador_control_IC_espina.md`. Ese documento manda sobre las indicaciones de implementación que aparecen más abajo.

> **Supuesto que debes confirmar.** No estuve en la revisión. Interpreto la imagen que te marcó (el cálculo de `i_dc`, `P_dc`, `p_ac` y `q_ac` dentro del subsistema `IC`) junto con las figuras 20 y 21 de su tesis, que resuelven exactamente ese mismo problema de otra forma. Si el profesor también te pidió otra cosa (por ejemplo, un modelo conmutado en vez del promedio), está tratado en la sección 7.

---

## 0. Resumen para decirle al profesor

Hoy el IC calcula su potencia activa multiplicando $v_g\,i_{ac}$ y promediando un ciclo exacto (bloque *Periodic Average*). Calcula la reactiva retrasando la tensión un cuarto de ciclo con un buffer de $N=75$ muestras ($z^{-N}$) y promediando otro ciclo. Esas dos potencias **solo se miran en el scope: el control no las usa**. La corriente de referencia se calcula en lazo abierto, $i^* = 2P^*\sin\theta/\hat V$, a partir de la consigna.

La propuesta adopta la metodología de su tesis (sección III.2, ecuaciones 23 a 29, figuras 20, 21 y 25):

1. **Señal ortogonal con un filtro pasa-todo (APF)**, ecuación (25), en vez del retardo de $T/4$.
2. **Cálculo de $P$ y $Q$ por fase** como $p = v\,i$ y $q = v'\,i$, seguidos de un **pasa-bajos** ($\omega_c = 2\pi\cdot5$ rad/s) y un **Notch en $2\omega_e$**, ecuaciones (26) a (29), en vez del promedio de un ciclo.
3. **PLL monofásico con el mismo APF** (figura 25, ecuación 40), en vez del bloque cerrado *SOGI-PLL* de la librería.
4. **Las potencias medidas pasan a ser la realimentación del control:** un lazo externo de potencia (PI con prealimentación) fija las amplitudes de corriente activa y reactiva. El lazo interno resonante (PR) se mantiene.
5. **Una sola convención de signos** (convención generador en el IC). Así desaparecen los cuatro bloques "×(−1)" que hoy confunden la lectura.

La frase clave es esta: *"El cálculo de potencia ahora es el mismo que usted usó por fase. Su ancho de banda lo fija el pasa-bajos y no la ventana de un ciclo. La potencia medida cierra el lazo del IC, igual que en su tesis cierra el droop. Así separo las escalas de tiempo: corriente ≈ 800 Hz, PLL ≈ 20 Hz, potencia ≈ 5 Hz y lazo rápido de la tesis ≈ 0,5 Hz."*

---

## 1. El modelo actual, bloque a bloque

### 1.1 Vocabulario de PLECS que aparece en todo el modelo

| Bloque | Qué es | Qué responder si te preguntan |
|---|---|---|
| **Goto / From** (triángulos con nombre, p. ej. `icp_vg`) | Son "cables inalámbricos". Un *Goto* publica una señal con un nombre (tag) y cada *From* con el mismo tag la recibe. No hacen ningún cálculo. | "Son solo cableado. Evitan cruzar líneas en el esquema." El alcance (*scope*) del tag define dónde se ve: *Schematic* = solo en esa hoja. |
| **Signal Mux** (barra gris vertical) | Junta varias señales escalares en un vector. El orden de entrada define `u[1]`, `u[2]`, `u[3]`… | "Arma el vector de entrada de la función que sigue." |
| **Signal Demux** | Hace lo contrario: separa un vector en escalares. | "Separa las mediciones que vienen en un solo cable." |
| **Function** (caja con `u[1]*u[2]`) | Evalúa una expresión algebraica instantánea sobre el vector de entrada. No tiene memoria ni dinámica. | "Es una ecuación algebraica, se evalúa en cada paso." |
| **Saturation** (caja con la curva en "S" recortada) | Limita la señal entre un mínimo y un máximo. | "Es una protección numérica o un límite físico." |
| **Delay** ($z^{-N}$) | Entrega la entrada de hace $N$ muestras (un buffer). | "Retarda la señal $N\,T_s$ segundos." |
| **Periodic Average** (caja con escalones) | Promedia la entrada sobre una ventana de largo fijo $T$ (aquí $1/f_g = 20$ ms). | "Saca el valor medio de un ciclo; elimina el término de doble frecuencia." |
| **Discrete Transfer Fcn** | Una función de transferencia en $z$, ejecutada cada $T_s$. | "Es el controlador implementado como lo haría un DSP." |
| **Scope** | Es solo un gráfico y no afecta la simulación. | |

### 1.2 Red (fuera de los subsistemas)

| Bloque | Qué representa | Valor | Por qué está |
|---|---|---|---|
| `va`, `vb`, `vc` (*AC Voltage Source*) | La subestación MT/BT vista como fuente ideal por fase, en secuencia positiva | 220 V rms, 50 Hz, desfases 0, −120°, +120° | Impone la tensión y la frecuencia de la red. Por eso el IC sigue a la red (*grid-following*). |
| `Tierra SE` | Punto de neutro aterrizado en la S/E | | Referencia del sistema TN. |
| `R1a/L1a`, `R2a/L2a` (y b, c) | Los dos tramos del conductor de fase | Al 95 mm²: $r=0{,}320$ Ω/km, $x=0{,}0785$ Ω/km; 0,1 km + 0,1 km | Generan la caída de tensión y el desbalance a lo largo del alimentador. |
| `R1n/L1n`, `R2n/L2n` | Los dos tramos del neutro, con la misma sección | igual que las fases | Por el neutro vuelve $i_n = i_a+i_b+i_c$. Si hay desbalance, el neutro "flota" ($V_N \neq 0$). |
| `ia`, `ib`, `ic`, `in` (*Ammeter*) | Medición de corriente en la cabecera | | Alimentan los cálculos de $P_a, P_b, P_c$ e $I_n$. |
| `van`, `vbn`, `vcn`, `vn` (*Voltmeter*) | Tensión fase-neutro al final y tensión del neutro lejano | | Muestran el desbalance de tensión que el IC debe corregir. |
| `Carga a/b/c` (`R_nog_*`) | Cargas monofásicas no gestionadas | 3000 / 1500 / 800 W a tensión nominal | Crean el desbalance base del ensayo. |

Observa que la relación $R/X = 0{,}320/0{,}0785 \approx 4$ es típica de baja tensión: **la línea es principalmente resistiva**. Esto importa en la sección 6.

### 1.3 Subsistema `IC` (la planta): los bloques de la imagen

Este subsistema reemplaza el puente H real por un **modelo promedio**: no hay transistores ni PWM. El convertidor se representa con dos fuentes controladas que cumplen el balance de potencia.

**(a) `Fuente promedio v_inv`** (*Voltage Source* controlada). Impone en bornes AC la tensión que pidió el control, $v_{inv}^*$. Es el valor medio, por período de conmutación, de lo que entregaría el puente H.

**(b) `R_f`, `L_f`.** Es el filtro de salida (0,1 Ω y 4 mH) entre el puente y la fase. La ecuación que gobierna la corriente es

$$L_f\frac{di_{ac}}{dt} = v_{inv} - R_f\,i_{ac} - v_g \qquad \text{(con } i_{ac}\text{ saliendo del IC)}.$$

**(c) Primera fila de la imagen: `i_dc = v_inv i_ac / V_dc`**, con la saturación `Vdc >= Vdc_min` en la entrada de $V_{dc}$.
- **Qué hace.** Calcula la corriente que el puente debe tomar del bus DC para que la potencia que entra por DC sea igual a la que sale por AC. Si el puente no tiene pérdidas, $V_{dc}\,i_{dc} = v_{inv}\,i_{ac}$, de donde $i_{dc} = v_{inv}\,i_{ac}/V_{dc}$. Esa corriente se impone con la fuente de corriente `Fuente i_dc (balance P)`.
- **Por qué la saturación.** Si $V_{dc}$ fuera 0 (por ejemplo, al inicio), la división explotaría. El piso de 50 V es solo una protección numérica y nunca actúa en operación normal (el bus está en ≈400 V).
- **Qué implica.** Como $v_{inv}\,i_{ac}$ es un producto de dos sinusoides, $i_{dc}$ tiene una **componente a 100 Hz**. Es físicamente correcta: todo convertidor monofásico inyecta una pulsación de potencia a $2f$ en su bus DC, y el condensador `C_bus` la absorbe.
- **Respuesta corta:** *"Es el modelo promedio del puente: conserva la potencia entre DC y AC sin simular la conmutación."*

**(d) Segunda fila: `P_dc = V_dc i_dc`.** Es la potencia instantánea que sale del bus DC. Hoy no se filtra, así que en el scope trae el rizado de 100 Hz. En régimen permanente su valor medio es $P_{dc} = P_{ac} + R_f I_{rms}^2$: la diferencia son las pérdidas del filtro.

**(e) Tercera fila: `p_ac = v_g i_ac` → *Periodic Average* → `P_ac`.**
- Con $v_g = \hat V\cos\omega t$ e $i_{ac} = \hat I\cos(\omega t-\varphi)$, el producto vale
$$p(t) = \underbrace{\tfrac{\hat V\hat I}{2}\cos\varphi}_{P} + \underbrace{\tfrac{\hat V\hat I}{2}\cos(2\omega t-\varphi)}_{\text{rizado a }2\omega}.$$
- El promedio sobre exactamente un ciclo elimina el término de $2\omega$ y deja $P$.

**(f) Cuarta fila: $v_g(t-T/4)$ con $z^{-N}$ → producto → *Periodic Average* → `Q_ac`.**
- Si se retrasa la tensión un cuarto de ciclo ($N = T/(4T_s) = 75$ muestras), queda $v_g(t-T/4) = \hat V\sin\omega t$, y su producto con la corriente promedia $\tfrac{\hat V\hat I}{2}\sin\varphi = Q$.
- Es la misma idea que la $V'_f$ de la tesis del profesor. Lo que cambia es **cómo** se obtiene la señal desfasada.

**(g) `Mux_med` → salida `P_ac, Q_ac, V_dc, P_dc`.** Las cuatro magnitudes van hacia afuera **solo para mostrarlas**.

### 1.4 Subsistema `Primario IC (g-f)` (el control actual)

| Bloque | Ecuación | Qué significa |
|---|---|---|
| `Demux_m` | separa $V_{dc}, i_{dc}, v_g, i_{ac}$ | Mediciones que llegan desde la planta. |
| `SOGI-PLL` (librería, *Single-Phase PLL* tipo 2) | entrega $\theta$, $\omega$ y $\hat V$ | Estima el ángulo de la tensión de la fase. Es un bloque cerrado de la librería, por lo que es difícil explicarlo por dentro. |
| `V^ >= Vg_pk/2` | $\hat V \ge 155$ V | Evita dividir por un número pequeño mientras el PLL engancha. |
| `i_ac* = 2 P* sin(θ)/V^` | $i^* = \dfrac{2P^*}{\hat V}\sin\theta$ | Convierte la consigna de potencia en corriente, **en lazo abierto**: supone que $P = \hat V\hat I/2$ y no verifica el resultado. Fuerza $Q = 0$. |
| `e = i_ac* − i_ac` | error de corriente | |
| `PR 50 Hz (Tustin)` | $G_{PR}(s) = K_p + \dfrac{2K_r\omega_c s}{s^2+2\omega_c s+\omega_g^2}$, con $K_p = 20{,}1$ V/A, $K_r = 200$, $\omega_c = 5$ rad/s, discretizado con Tustin y *prewarping* | El controlador resonante tiene una ganancia muy alta exactamente a 50 Hz, así que sigue una referencia sinusoidal sin error. Es el equivalente de un PI, pero para señales alternas. |
| `v_inv* = v_g − v_L` | prealimentación de la tensión de red | El control solo tiene que generar la caída en el filtro. La red la aporta la prealimentación. |
| `|v_inv| <= V0` | límite de modulación | El puente H no puede entregar más que la tensión del bus. |

### 1.5 Otros subsistemas

- **`Micro-red`** (Thévenin): una fuente $V_{th} = 400$ V detrás de $R_{th} = 0{,}8$ Ω, más `C_bus` = 4,7 mF. Representa la Micro-red DC con su BESS en droop $V_{dc} = V_0 - R_d\,i_{dc}$, sin secundario. Es el acuerdo del 9-dic: validar 1 IC con un equivalente de Thévenin.
- **`Consigna P_IC 1`**: un *Clock* más una *Lookup Table 1D*, que fabrican el perfil escalonado $P_{IC}(t)$ = 0 → 1850 → −3000 → 5000 W. Es la entrada que en la tesis final entregará el **lazo rápido**.
- **`Mediciones`**: unos *C-Script* calculan $P_a, P_b, P_c$ en la cabecera y los valores rms de tensión y corriente con ventanas de un ciclo, muestreando cada $T_{s,m} = 100$ μs. Las *Function* `va/vb/vc en cabecera` reconstruyen la tensión de la S/E a partir del reloj, para no medirla.
- **Bloques "×(−1)"** (`P* = −P_IC`, `P_IC = −P_ac`, `P_DC = −P_dc`, `P_IC medida`): existen porque el control interno se escribió con la convención "P* > 0 importa" y el resto del modelo usa "P_IC > 0 entrega". **Este es un punto débil de claridad.**

### 1.6 Diagnóstico: por qué conviene cambiar

| # | Problema del diseño actual | Consecuencia |
|---|---|---|
| D1 | $P$ y $Q$ se calculan, pero **el control no los usa**. La consigna se convierte en corriente en lazo abierto. | Nada garantiza que la potencia entregada sea igual a la pedida. Los errores en la estimación de $\hat V$, la distorsión, la ganancia finita del PR o un error de parámetros quedan sin corregir. En su tesis, la potencia medida **es** la realimentación del droop (ec. 30 y 37). |
| D2 | El *Periodic Average* tiene una ventana fija de 20 ms. | Su velocidad no se puede ajustar. El profesor argumenta (p. 29) que hace falta un pasa-bajos con $\omega_c$ elegible para fijar la dinámica del lazo de potencia y **desacoplarlo** de los otros lazos. Además, en un DSP exige guardar 300 muestras por señal. |
| D3 | El retardo $z^{-N}$ ($N = 75$) para $Q$ | Es exacto solo a 50 Hz y con $T_s$ fijo. Es un buffer de memoria y no una función de transferencia que se pueda analizar en el plano $s$. El APF hace lo mismo con un solo estado y tiene ganancia unitaria a toda frecuencia. |
| D4 | El PLL es un bloque cerrado de la librería. | No puedes explicarlo por dentro. El PLL de la figura 25 de su tesis se construye con bloques simples y comparte el mismo APF. |
| D5 | Hay cuatro inversiones de signo distribuidas en el modelo. | Es difícil saber qué significa un valor positivo en cada scope. |
| D6 | No hay canal de reactiva ($Q^* = 0$ fijo). | No se puede validar $Q$ ni ensayar un apoyo de tensión por fase. |

Ojo, y conviene decirlo con honestidad: **en régimen permanente a 50 Hz los valores de $P$ y $Q$ que entrega el método actual son los mismos** que entrega el del profesor. El cambio se justifica por la dinámica ajustable (D2), por la implementabilidad (D3), por la trazabilidad (D4 y D5) y, sobre todo, porque permite cerrar el lazo de potencia (D1).

---

## 2. Lo que hace el profesor en su tesis (para citarlo con precisión)

| Tema | Dónde está | Contenido |
|---|---|---|
| Niveles de control | Fig. 13, p. 20 | Nivel cero (lazos internos de tensión y corriente), primario (droop), secundario (restaura), terciario (intercambio con la red, fuera de alcance). **Los niveles deben estar desacoplados: sus anchos de banda deben ser significativamente distintos.** |
| Lazo interno resonante | §III.1, ec. 6–15, pp. 21–26 | Control **por fase**, sin transformaciones de coordenadas. Planta LCL con *active damping* ($R_k = 2$ Ω). El resonante se diseña **en el plano Z**, ec. (12)–(13): $G_{RC}(z) = k_{RC}\dfrac{z^2-2r_{RC}\cos(\omega_e t_s)z+r_{RC}^2}{z^2-2\cos(\omega_e t_s)z+1}$, con $t_s = 140$ μs, MG > 70 dB y MF > 45°. |
| Droop | §III.2, ec. 16–22 | $P$ y $Q$ en función de $E$, $V$, $\phi$ y $Z\angle\theta$. Si la impedancia es inductiva ($\theta\approx90°$), $P$ depende del ángulo y $Q$ de la amplitud. |
| **Potencia por fase** | ec. 23–29, figs. 20–21, pp. 28–30 | $P_i = V_{fi}\,I_{1i}$, $Q_i = V'_{fi}\,I_{1i}$, con $V'$ obtenida con un **APF**, $G_{APF}(s) = -\dfrac{s-\omega_e}{s+\omega_e}$ (25). Luego un **LPF**, $G_{LPF} = \dfrac{\omega_c}{s+\omega_c}$ con $\omega_c = 2\pi\cdot5$ (26), y un **Notch** en $2\omega_e$, $G_{NOTCH} = \dfrac{1}{k_N}\dfrac{s^2+\omega_N^2}{s^2+N_1s+N_2^2}$ (27). |
| Droop por fase | ec. 30–39, figs. 22–24 | Una curva por fase: frecuencia (30), ángulo (34, aporte de su tesis) y amplitud (37). |
| PLL monofásico | fig. 25, ec. 40, pp. 34–35 | APF → $(v_\alpha, v_\beta)$ → normalización $u/|u|$ → $\xi = \hat v_\beta\cos\theta - \hat v_\alpha\sin\theta$ → PI → $\omega$ → ∫ → $\theta$. **La amplitud sale de $|u|$.** |
| Secundario | §III.3, figs. 26–30 | PI que desplaza verticalmente la curva de droop. Debe ser **al menos 10 veces más lento** que el primario (p. 39). |
| Referencias | §III.4, figs. 31–32 | $\omega$, $\theta$ y amplitud se suman y forman $V^*_{ij} = (V^*+\Delta V_D+\Delta V_S)\sin\theta_{ij}$. |
| Simulación | §IV.1, p. 41 | PLECS, con todo el control en **un único C-Script** como en el DSP. $T_s = 140$ μs, $E_{DC} = 400$ V, 85 V rms, 3 kVA, 50 Hz. |

---

## 3. Propuesta: el control nuevo del IC, bloque a bloque

### 3.1 Diagrama general (una fase, un IC)

```
                    ┌──────────── MEDICIÓN DE POTENCIA (figs. 20-21 de la tesis) ───────────┐
 v_g ──┬──────────► [×]──► LPF(ωc) ──► Notch(2ωe) ──► P_f ───┐                            │
       │             ▲                                       │                            │
       │   i_ac ─────┼───────────────────────────┐           │                            │
       │             │                           ▼           │                            │
       └─► APF ─► v_β ──────────────────────────[×]─► LPF ─► Notch ─► Q_f ──┐              │
                │                                                         │              │
                └──► PLL (fig. 25) ──► θ, ω, V̂                            │              │
                                                                          │              │
 P* (lazo rápido) ──► LPF ──►(+)─► PI_P ─(+)─► Î_d ──┐                     │              │
                     P_f ─►(−)        ▲            │                     │              │
                          2P*/V̂ ─────┘ (prealim.)  ├─► i* = Î_d cosθ + Î_q sinθ          │
 Q* (0 o droop Q-V) ─► LPF ─►(+)─► PI_Q ─(+)─► Î_q ┘          │                          │
                     Q_f ─►(−)        ▲                       ▼                          │
                          2Q*/V̂ ─────┘                (+)─► PR(z) ─(+)─► sat ─► v_inv*   │
                                                 i_ac ─►(−)        ▲                     │
                                                                 v_g (prealim.)           │
```

Esta es la estructura en cascada clásica: un **lazo externo de potencia** (lento, alrededor de 5 Hz) que fija la amplitud de la corriente, y un **lazo interno de corriente** (rápido, alrededor de 800 Hz) que la impone. La medición de potencia es exactamente la de su tesis.

### 3.2 B0. Convención de signos única (convención generador en el IC)

- $i_o > 0$ significa que la corriente **sale del IC hacia la fase**. En el modelo, el amperímetro `Am_ac` mide entrando, así que la primera operación del control es un bloque **Gain = −1** (`i_o = -i_ac`). Es la única inversión de signo y queda a la vista.
- $P = \langle v_g\,i_{ac}\rangle > 0$ significa que **el IC entrega a la fase** (exporta desde la Micro-red DC). $Q > 0$ significa que el IC **entrega** reactiva inductiva.
- $i_{dc} > 0$ significa que la corriente sale del bus DC hacia el IC. $P_{dc} > 0$ significa que la Micro-red entrega.
- La ecuación del filtro queda $L_f\,di/dt = v_{inv} - R_fi - v_g$ y el control queda $v_{inv}^* = v_g + \text{PR}(i^*-i)$.
- **Se eliminan** `P* = −P_IC`, `P_IC = −P_ac`, `P_DC = −P_dc` y `P_IC medida`. Desde la consigna hasta el scope, un número positivo significa siempre "el IC entrega".

### 3.3 B1. Señal ortogonal con un filtro pasa-todo (APF), ec. (25)

$$G_{APF}(s) = -\frac{s-\omega_e}{s+\omega_e} = \frac{\omega_e - s}{\omega_e + s}, \qquad \omega_e = 2\pi\cdot50.$$

- **Qué hace.** Su ganancia vale 1 a todas las frecuencias ($|G_{APF}(j\omega)| = 1$) y su fase es $\angle G = -2\arctan(\omega/\omega_e)$. A $\omega = \omega_e$ el desfase es exactamente **−90°**: si $v_\alpha = v_g = \hat V\cos\theta_g$, a la salida queda $v_\beta = \hat V\sin\theta_g$. Con eso tienes un par "$\alpha\beta$ ficticio" a partir de una sola fase.
- **Por qué es mejor que $z^{-N}$.** Es un sistema lineal de primer orden con un solo estado, analizable en $s$ e implementable en cualquier DSP. El retardo es un buffer de 75 muestras que depende de $T_s$.
- **Limitación (para decirla tú antes de que te la pregunten).** Fuera de 50 Hz el desfase ya no es exactamente 90°. Por ejemplo, a 50,5 Hz es −90,6°. En esta red la frecuencia la impone la S/E, así que el efecto es despreciable. Si se quiere robustez frente a la frecuencia, se puede hacer $\omega_e = \omega_{PLL}$ (un APF adaptivo).
- **En PLECS:** un bloque **Discrete Transfer Fcn** (`APF (ec. 25)`). Discretizado con Tustin y *prewarping* queda $G(z) = \dfrac{a z + 1}{z + a}$, con $a = \dfrac{\omega_e - k}{\omega_e + k}$ y $k = \dfrac{\omega_e}{\tan(\omega_eT_s/2)}$, es decir, $a \approx -0{,}9793$ para $T_s = 1/15000$.

### 3.4 B2. PLL monofásico con APF (fig. 25, ec. 40)

$$|u| = \sqrt{v_\alpha^2+v_\beta^2} = \hat V, \qquad \hat v_\alpha = \frac{v_\alpha}{|u|},\ \hat v_\beta = \frac{v_\beta}{|u|},$$
$$\xi = \hat v_\beta\cos\theta - \hat v_\alpha\sin\theta = \sin(\theta_g - \theta) \approx \theta_g-\theta,$$
$$\omega = \omega_e + K_{p,pll}\,\xi + K_{i,pll}\int\xi\,dt, \qquad \theta = \int\omega\,dt \pmod{2\pi}.$$

- **Qué hace.** $\xi$ es el producto cruz entre el vector unitario medido y el vector unitario estimado, así que mide el **error de ángulo**. El PI lo lleva a cero ajustando la frecuencia, y el integrador convierte esa frecuencia en ángulo. Al normalizar, la ganancia del lazo no depende de la amplitud de la tensión.
- **Sintonía.** Linealizado, el lazo es $\theta/\theta_g = \dfrac{K_ps+K_i}{s^2+K_ps+K_i}$. Con $\omega_n = 2\pi\cdot20$ rad/s y $\zeta = 0{,}707$ queda $K_{p,pll} = 2\zeta\omega_n \approx 178$ rad/s y $K_{i,pll} = \omega_n^2 \approx 1{,}58\cdot10^4$ rad/s². Se asienta en unos 45 ms.
- **Prealimentación $\omega_e$.** Es un agregado respecto de la figura 25: el PI solo corrige la desviación respecto de 50 Hz. Equivale a inicializar el integrador en $\omega_e$.
- **Salidas que se usan:** $\theta$ (para generar $i^*$), $\omega$ (para monitoreo) y $\hat V = |u|$ (para la prealimentación y para un eventual droop Q-V).
- **En PLECS, solo bloques nativos, y cada bloque es una operación de la figura 25:**
  - amplitud: **Math** (square) ×2 → **Sum** → **Math** (square root) → **Saturation** ($\hat V$);
  - normalización: **Product** `*/` ×2;
  - ángulo: **Trigonometric Function** (cos y sin);
  - producto cruz: **Product** ×2 → **Sum** `+-` ($\xi$);
  - PI: **Discrete PID Controller** (PI);
  - **Constant** $\omega_e$ + **Sum** → $\omega$;
  - **Discrete Integrator** (Forward Euler) → $\theta$.

### 3.5 B3. Cálculo de P y Q por fase (ec. 23–29, figs. 20–21)

$$p(t) = v_g\,i_{ac}, \qquad q(t) = v_\beta\,i_{ac},$$
$$P_f(s) = G_{NOTCH}(s)\,G_{LPF}(s)\,p(s), \qquad Q_f(s) = G_{NOTCH}(s)\,G_{LPF}(s)\,q(s),$$
$$G_{LPF}(s) = \frac{\omega_c}{s+\omega_c},\ \ \omega_c = 2\pi\cdot5 \approx 31{,}4\ \text{rad/s};\qquad G_{NOTCH}(s) = \frac{s^2+\omega_N^2}{s^2+2\zeta_N\omega_Ns+\omega_N^2},\ \ \omega_N = 2\omega_e,\ \zeta_N = 0{,}5.$$

- **Por qué dan P y Q.** El producto tiene un valor medio igual a $P$ (o a $Q$) más un rizado de amplitud $\hat V\hat I/2$ a $2\omega_e$ (sección 1.3). El LPF atenúa ese rizado en un factor $\omega_c/2\omega_e \approx 0{,}05$ (−26 dB) y el Notch elimina lo que queda, porque tiene un cero exacto en 100 Hz.
- **Signo de Q.** $\langle v_\beta\,i\rangle = \langle\hat V\sin\theta_g\cdot\hat I\cos(\theta_g-\varphi)\rangle = \tfrac{\hat V\hat I}{2}\sin\varphi$. Es positivo si la corriente atrasa a la tensión, o sea si el IC entrega reactiva inductiva. Es la definición estándar.
- **Parámetros del Notch.** Con $N_2 = \omega_N$ la ganancia DC es 1, así que $k_N = 1$. $N_1 = 2\zeta_N\omega_N$ fija el ancho de la muesca: $\zeta_N = 0{,}5$ da una muesca ancha, tolerante a pequeñas variaciones de frecuencia. A 5 Hz el Notch solo agrega −2,9° de fase, lo que es despreciable para el lazo de potencia.
- **Qué significa $\omega_c$.** Es la constante de tiempo de la medición, $\tau = 1/\omega_c \approx 32$ ms. **Es el parámetro que fija la velocidad de todo el lazo de potencia**: el argumento del profesor en la p. 29. Con el *Periodic Average* esa velocidad estaba amarrada a 20 ms y no se podía elegir.
- **Aplica también a $P_{dc}$:** conviene pasar $V_{dc}\,i_{dc}$ por el mismo LPF y Notch para comparar $P_{dc}$ con $P_f$ en el scope. La diferencia en régimen permanente debe ser $R_fI_{rms}^2$.
- **En PLECS:** **Product** (`p = v_g x i_o`, `q = v_b x i_o`) y **Discrete Transfer Fcn** para el LPF y el Notch. Sus coeficientes Tustin (`num_LPF`, `den_LPF`, `num_N`, `den_N`) se calculan en el init; el Notch usa *prewarping* para que su cero quede exactamente en 100 Hz.

### 3.6 B4. Lazo externo de potencia (PI con prealimentación)

$$\hat I_d = \underbrace{\frac{2P^*}{\hat V}}_{\text{prealimentación}} + K_{p,P}\,e_P + K_{i,P}\!\int e_P\,dt, \qquad e_P = G_{LPF}(s)P^* - P_f,$$
$$\hat I_q = \frac{2Q^*}{\hat V} + K_{p,Q}\,e_Q + K_{i,Q}\!\int e_Q\,dt, \qquad e_Q = G_{LPF}(s)Q^* - Q_f.$$

- **Qué hace.** La prealimentación es tu fórmula actual. Entrega casi toda la corriente necesaria de inmediato, a la velocidad del lazo de corriente. El PI corrige el error que quede (pérdidas, error de $\hat V$, ganancia finita del PR), así que **garantiza error permanente nulo**: $P_f \to P^*$ y $Q_f \to Q^*$.
- **Por qué filtrar la consigna con el mismo LPF.** La potencia real llega a $P^*$ en milisegundos, pero la medida $P_f$ tarda unos 32 ms en mostrarlo. Si se compara $P^*$ sin filtrar con $P_f$, el integrador acumula un error que en realidad no existe y produce sobrepaso. Filtrar la consigna hace que ambas señales "lleguen" al mismo tiempo (es un modelo de referencia).
- **Sintonía.** La planta vista por el PI es $P_f/\hat I_d \approx \dfrac{\hat V}{2}\,G_{LPF}(s)$, porque el lazo de corriente es casi instantáneo a esta escala. Si se cancela el polo del LPF con el cero del PI ($K_i/K_p = \omega_c$), el lazo cerrado queda de primer orden, con ancho de banda $\omega_P = K_p\hat V\omega_c/2$. Con $\omega_P = \omega_c$:
$$K_{p,P} = K_{p,Q} = \frac{2}{\hat V} \approx 6{,}4\cdot10^{-3}\ \text{A/W}, \qquad K_{i,P} = K_{i,Q} = K_p\,\omega_c \approx 0{,}20\ \text{A/(W·s)}.$$
- **Límite de corriente con prioridad a P.** $|\hat I_d| \le \hat I_{max} = \sqrt2\,S_{IC}/V_{rms} = \sqrt2\cdot6000/220 \approx 38{,}6$ A y $|\hat I_q| \le \sqrt{\hat I_{max}^2-\hat I_d^2}$. *Por qué P primero:* el objetivo de la tesis es repartir potencia activa por fase para equilibrar.
- **En PLECS:**
  - el PI es el **Discrete PID Controller** configurado como PI, con *Saturation = external* y *Anti-windup = Back-Calculation* ($K_{bc} = K_i/K_p$, el valor que sugiere la ayuda de PLECS);
  - la prealimentación se arma con **Gain** (×2) y **Product** (`*/` entre $\hat V$);
  - la suma se hace con **Sum**;
  - el límite de $\hat I_d$ es un **Saturation**;
  - el límite variable de $\hat I_q$ se arma con **Math**, **Constant**, **Sum**, **Abs**, **Math** (sqrt) y dos **Min/Max**;
  - el puerto **u\*** del PI recibe $\hat I - $ prealimentación, es decir, la parte del PI que de verdad se aplicó.
- **$Q^*$.** En la validación base vale $Q^* = 0$, lo que reproduce el ensayo actual. Hay una opción que conviene discutir con el profesor: un droop Q-V por fase, que es su ecuación (37) invertida para un IC que sigue a la red, $Q^* = (V_{rms} - V^*)/m_q$ con $m_q = \dfrac{V_{min}-V_{max}}{Q_{max}-Q_{min}} < 0$ (ec. 38). Con ±5 % y ±3 kvar, $m_q \approx -3{,}7\cdot10^{-3}$ V/var. Ver la sección 6 sobre por qué en BT su efecto es pequeño.

### 3.7 B5. Generación de la corriente de referencia (el análogo de las figs. 31–32)

$$i^*(t) = \hat I_d\cos\theta + \hat I_q\sin\theta.$$

- **Qué significa.** $\cos\theta$ está en fase con la tensión, así que $\hat I_d$ es la amplitud de la corriente **activa**. $\sin\theta$ atrasa 90°, así que $\hat I_q$ es la amplitud de la corriente **reactiva**. Se verifica que $\langle v\,i^*\rangle = \hat V\hat I_d/2 = P$ y $\langle v_\beta\,i^*\rangle = \hat V\hat I_q/2 = Q$.
- **Paralelo con la tesis.** Allá se arma $V^* = (\text{amplitud})\cdot\sin(\theta)$ porque los inversores **forman** la tensión. Aquí se arma la corriente, porque el IC **sigue** la tensión que impone la S/E.

### 3.8 B6. Lazo interno de corriente (se mantiene el PR)

$$v_{inv}^* = v_g + G_{PR}(z)\,(i^*-i_{ac}), \qquad |v_{inv}^*| \le V_{dc}.$$

- Se conservan $K_p = L_f\cdot2\pi\cdot800 \approx 20{,}1$ V/A, $K_r = 200$ y $\omega_c = 5$ rad/s, con Tustin y *prewarping* en 50 Hz. La ganancia en resonancia ($|G_{PR}| \approx 220$ V/A frente a $|Z_L| \approx 1{,}26$ Ω) deja un error de fase de unos 0,3°. El lazo externo de potencia termina de corregirlo.
- **Cambio pequeño:** el límite pasa a ser el $V_{dc}$ **medido** y no $V_0$, porque es el bus real el que limita lo que el puente H puede sintetizar.
- **Alternativa alineada con la tesis.** Escribir el resonante en la forma del plano Z de la ec. (12)–(13), con un polo exactamente sobre el círculo unitario en $\omega_eT_s$, y sintonizar $k_{RC}$ y $r_{RC}$ con el LGR. Es la misma familia de controlador. Proponlo como un trabajo posterior si el profesor lo pide.

### 3.9 B7. Planta (se mantiene el modelo promedio)

Se mantienen la fuente promedio, el filtro, los sensores y el balance de potencia. Las dos operaciones que antes eran Function ahora son bloques **Product**: `i_dc = v_inv x i_ac div V_dc` (`**/`) y `P_dc = V_dc x i_dc` (`**`). El cálculo de P y Q salió de la planta y pasó al control (B3).

### 3.10 Parámetros nuevos para los *Initialization commands* (lo que quedó en el modelo)

```matlab
%% ---------- 3b. CONTROL DEL IC SEGUN LA TESIS DE E. ESPINA (U. de Chile, 2017), CAP. III ----------
w_e = 2*pi*f_g;
k_apf = w_e/tan(w_e*Ts/2);  a_apf = (w_e - k_apf)/(w_e + k_apf);
num_APF = [a_apf 1];  den_APF = [1 a_apf];                      % APF, ec. (25), Tustin con prewarping
wn_pll = 2*pi*20;  zeta_pll = 0.707;
Kp_pll = 2*zeta_pll*wn_pll;  Ki_pll = wn_pll^2;                 % PI del PLL (Discrete PID Controller)
w_c = 2*pi*5;
a_lp = w_c*Ts/(2 + w_c*Ts);  b_lp = (2 - w_c*Ts)/(2 + w_c*Ts);
num_LPF = [a_lp a_lp];  den_LPF = [1 -b_lp];                    % LPF, ec. (26)
w_N = 2*w_e;  z_N = 0.5;  N1 = 2*z_N*w_N;  k_n = w_N/tan(w_N*Ts/2);
n0 = k_n^2 + w_N^2;  n1 = 2*w_N^2 - 2*k_n^2;
d0n = k_n^2 + N1*k_n + w_N^2;  d2n = k_n^2 - N1*k_n + w_N^2;
num_N = [n0 n1 n0]/d0n;  den_N = [d0n n1 d2n]/d0n;             % Notch en 100 Hz, ec. (27)
S_IC = 6000;  I_max = sqrt(2)*S_IC/Vg_rms;                      % limite de corriente [A]
Kp_P = 2/Vg_pk;  Ki_P = Kp_P*w_c;  Kbc_P = Ki_P/Kp_P;           % PI de potencia + anti-windup
t_q1 = [0 1.7 1.7001 1e6];  Q_IC1 = [0 0 2000 2000];            % consigna de Q [var]
```

---

## 4. Escalas de tiempo: el argumento de desacoplamiento

El profesor exige (p. 20 y p. 39) que los niveles estén desacoplados y que cada uno sea al menos unas 10 veces más lento que el anterior. Con la propuesta quedan así:

| Lazo | Ancho de banda / constante de tiempo | Fijado por |
|---|---|---|
| Corriente (PR) | ≈ 800 Hz | $K_p = L_f\,2\pi f_{bw}$ |
| PLL | ≈ 20 Hz ($t_s$ ≈ 45 ms) | $K_{p,pll}$, $K_{i,pll}$ |
| Medición y lazo de potencia | ≈ 5 Hz ($\tau$ ≈ 32 ms) | $\omega_c$ del LPF (ec. 26) |
| Lazo rápido de la tesis (reparto entre IC) | ≈ 0,5 Hz ($\tau$ ≈ 0,3 s según las láminas del 16-dic; **por verificar** después de bajar $K_i$) | $K_i$ del lazo rápido |

Entre el lazo de corriente y el de potencia hay un factor de unos 160, y entre el de potencia y el lazo rápido un factor de unos 10. Así se puede afirmar que **para el lazo rápido el IC es una "fuente de potencia ideal de primer orden con $\tau$ ≈ 32 ms"**. Ese es justamente el modelo que conviene usar en el capítulo 4 de la tesis.

Hay un detalle que conviene tener presente: el PLL (20 Hz) y el lazo de potencia (5 Hz) están separados solo unas 4 veces. No compiten, porque actúan sobre variables distintas (ángulo y amplitud), pero si el profesor lo objeta, se puede bajar $\omega_c$ a $2\pi\cdot2$ rad/s.

---

## 5. Ensayos de validación y qué debe verse

Se mantiene el mismo perfil de consigna, para poder comparar el modelo antiguo con el nuevo en el mismo gráfico:

| Tramo | Consigna | Qué debe verse en el IC | Qué debe verse en la red |
|---|---|---|---|
| 0 – 0,4 s | $P^* = 0$, $Q^* = 0$ | El PLL engancha en < 0,1 s; $P_f$ y $Q_f$ ≈ 0 | Desbalance base: $P_a > P_b > P_c$; $V_{an}$ < $V_{bn}$ < $V_{cn}$ |
| 0,4 s | $P^* = 1850$ W | $i_{ac}$ cambia de amplitud en ~1–2 ms; $P_f$ sube como un primer orden ($\tau$ ≈ 32 ms) **hasta exactamente 1850 W**; $Q_f$ ≈ 0 | $P_a$ ≈ promedio de las tres fases (comparar con `teo_Pa` del init) |
| 0,9 s | $P^* = -3000$ W | $P_f \to -3000$ W; $P_{dc}$ < 0 (la MR **absorbe**); $V_{dc}$ sube según el Thévenin (`teo_Vdc`) | El desbalance empeora |
| 1,4 s | $P^* = 5000$ W | $P_f \to 5000$ W; $\hat I_d$ ≈ 32 A, bajo el límite de 38,6 A | $V_{an}$ sube más que en otros tramos |
| (nuevo) 1,7 s | $Q^* = +2000$ var | $Q_f \to 2000$ var, con $\hat I_q$ ≈ 12,7 A, dentro del límite variable $\sqrt{38{,}6^2 - 32^2} \approx 21$ A | El cambio en $V_{an}$ es mínimo (ver sección 6) |

**Criterios de aceptación** (los que se le muestran al profesor): (i) error permanente $|P_f - P^*| < 1$ % y $|Q_f - Q^*|$ < 1 % de $S_n$; (ii) rizado de 100 Hz en $P_f$ y $Q_f$ < 1 % de $S_n$; (iii) $P_{dc} - P_f = R_fI_{rms}^2$ en régimen permanente; (iv) los valores de red dentro de ±2 % de `teo_*`; (v) con el modelo antiguo, $P_{ac}$ (Periodic Average) y el nuevo $P_f$ coinciden en régimen permanente y difieren solo en el transitorio. Esa coincidencia es la mejor prueba de que el nuevo cálculo está bien.

---

## 6. Diferencias con la tesis del profesor, y por qué (esto demuestra que lo entendiste)

1. **Él forma la red; el IC la sigue.** En su tesis la Micro-red es **aislada**: los inversores son fuentes de tensión (*grid-forming*) y el droop modifica $\omega$, $\theta$ y $V$. Aquí la S/E impone tensión y frecuencia, así que el droop P-ω no tiene sentido para el IC: la frecuencia no responde a la potencia del IC. Por eso **se adopta su medición de potencia, su APF y su PLL**, pero el actuador es una **corriente**, cuya consigna $P^*$ la entrega el lazo rápido.
2. **Filtro LCL frente a filtro L.** Él controla la tensión del condensador $V_f$ con un resonante y *active damping*. El IC tiene solo $L_f$ y se controla su corriente. Las variables de la ec. (23) se traducen así: $V_f \to v_g$ (bornes del IC) e $I_1 \to i_{ac}$.
3. **La línea en BT es resistiva.** Sus ecuaciones (19)–(20) suponen $\theta \approx 90°$ (línea inductiva; en su laboratorio $L_l = 5$ mH la emula). Aquí $R/X \approx 4$, de modo que $\Delta V \approx (R\,P + X\,Q)/V$: **la tensión de cada fase depende sobre todo de la potencia activa**. Con los valores del alimentador, 5 kW mueven ≈ 2,9 V y 1 kvar mueve ≈ 0,15 V. El mismo profesor lo advierte en la p. 34 ("en el caso de micro-redes con líneas resistivas desequilibradas se produce el mismo efecto, pero para la potencia activa"). **Este es un argumento a favor de la tesis:** que el lazo rápido actúe sobre $P$ por fase es lo correcto físicamente en BT.
4. **Modelo promedio frente a conmutado.** Él simuló los inversores de 4 piernas conmutados (SVM-3D) con un C-Script. Aquí se usa un modelo promedio, porque el objetivo es el reparto de potencia (escala de 0,1–1 s), no el THD. Simular 2 s con conmutación a 15 kHz es costoso. Si el profesor lo pide, el puente H conmutado con PWM unipolar se puede agregar después **sin cambiar el control**.

---

## 7. Preguntas probables del profesor y respuestas

**¿Por qué cambiaste el promedio de un ciclo por LPF y Notch?**
Porque el promedio fija la dinámica en 20 ms y no se puede ajustar. Con el LPF elijo $\omega_c$ y así separo el lazo de potencia del lazo de corriente y del lazo rápido. El Notch elimina el rizado a 100 Hz que el LPF no alcanza a eliminar. Es su figura 20.

**¿Qué hace el APF? ¿Por qué no usar el retardo de T/4?**
Tiene ganancia unitaria a todas las frecuencias y desfasa −90° a 50 Hz. Da la componente ortogonal con un solo estado, en vez de un buffer de 75 muestras, y se puede analizar en $s$. En régimen permanente da el mismo $Q$.

**¿Qué pasa si la frecuencia no es 50 Hz?**
El APF deja de desfasar exactamente 90° (−90,6° a 50,5 Hz) y aparece un pequeño rizado en $\xi$ y en $Q$. Aquí la S/E fija los 50 Hz. Si hiciera falta, se usa $\omega_e = \omega_{PLL}$.

**¿Cómo funciona el PLL?**
Normalizo $(v_\alpha, v_\beta)$. El producto cruz con $(\cos\theta, \sin\theta)$ da $\sin(\theta_g-\theta)$, que es el error de ángulo. Un PI lo anula ajustando $\omega$, y $\theta$ es la integral de $\omega$. La amplitud $\hat V$ sale de la norma. Es su figura 25 con la ecuación 40.

**¿Por qué un PI de potencia si ya tienes la fórmula $2P^*/\hat V$?**
La fórmula es la prealimentación: da la respuesta rápida. El PI garantiza error nulo frente a errores de $\hat V$, pérdidas o parámetros. Sin él, la potencia medida no se usa en el control.

**¿Cómo sintonizaste el PI de potencia?**
La planta es $(\hat V/2)\cdot\omega_c/(s+\omega_c)$. Pongo el cero del PI sobre el polo del LPF ($K_i/K_p = \omega_c$) y el lazo cerrado queda de primer orden, con $\omega_P = \omega_c$. Resulta $K_p = 2/\hat V$ y $K_i = K_p\omega_c$.

**¿Por qué el PR y no un PI para la corriente?**
Un PI tiene ganancia finita a 50 Hz y deja error de amplitud y fase en una referencia sinusoidal. El PR tiene una ganancia muy alta justo a 50 Hz. Es el mismo argumento de su §III.1 para el resonante, y además permite el control por fase sin transformaciones.

**¿Qué es el Product `i_dc = v_inv x i_ac div V_dc`?** (antes era la Function `u[1]*u[2]/u[3]`)
Es el balance de potencia del modelo promedio: $V_{dc}\,i_{dc} = v_{inv}\,i_{ac}$. Es un bloque Product con los operadores `**/`. La saturación de $V_{dc}$ solo evita dividir por cero.

**¿Por qué $P_{dc}$ tiene rizado?**
Porque en un convertidor monofásico la potencia instantánea pulsa a $2f$. Es físico, y lo absorbe $C_{bus}$.

**¿Qué significa un valor positivo en este scope?**
Siempre que el IC entrega a la fase (convención generador). En DC, que la Micro-red entrega al IC.

**¿Por qué no usas droop P-f como en mi tesis?**
Porque el IC está en una red con S/E que impone la frecuencia. El droop P-f sirve para repartir entre unidades que forman la red aislada. Aquí la potencia del IC la fija el lazo rápido y el IC actúa como una fuente de corriente controlada.

**¿Y el droop Q-V?**
Es aplicable por fase como una consigna $Q^*(V)$, ecuación (37) invertida. Pero en BT, con $R/X \approx 4$, la reactiva casi no mueve la tensión. Lo dejo como opción, a su criterio.

**¿Qué ancho de banda tiene cada lazo?**
Ver la tabla de la sección 4: corriente ≈ 800 Hz, PLL ≈ 20 Hz, potencia ≈ 5 Hz y lazo rápido ≈ 0,5 Hz.

**¿Por qué modelo promedio?**
Porque el estudio es de reparto de potencia en una escala de 0,1–1 s, no de THD. El control no cambia si se reemplaza la planta por un puente conmutado.

---

## 8. Cómo quedó implementado en PLECS

El script `validacion_IC_1F/aplicar_control_espina.pl` hace todo en una pasada, sin tocar el original:

1. Lee `Alimentador_BT4H_IC_fase_1.plecs`, fija 220 V y agrega la sección 3b del init.
2. En `IC` deja solo la planta, con dos bloques Product para el balance de potencia.
3. Reemplaza `Primario IC (g-f)` por `Control IC (Espina)`, con las zonas B0 a B6 armadas solo con bloques nativos.
4. Quita los ×(−1) de la unidad y agrega la consigna de Q.
5. En `Mediciones` cambia las Function y los C-Script por Sine Wave, Demux, Product/Math y Periodic Average.

Para estudiar el modelo, abre cada zona en el orden B0 → B6 con la guía al lado. Para cambiar algo (por ejemplo, $\omega_c$ o las ganancias), cambia la variable del init. Si es estructural, pídelo y se cambia en el script.

---

## 9. Pendientes y supuestos explícitos

- **Supuesto:** que lo que el profesor marcó fue el método de cálculo de potencia y la estructura del control del IC. Confírmalo con tu apunte de la reunión.
- Los valores $\omega_{n,pll} = 2\pi\cdot20$, $\zeta_N = 0{,}5$, $\omega_P = \omega_c$ y $S_n = 5$ kVA son propuestas de diseño, no valores de su tesis. En su tesis, solo $\omega_c = 2\pi\cdot5$ y $\omega_N = 2\omega_e$ son valores propios.
- La constante de tiempo del lazo rápido (≈ 0,3 s) está pendiente: según la nota del 16-dic, $K_i$ debe bajar a ≤ 1,5 para que sea estable, y eso alarga $\tau$. Hay que recalcular la tabla de la sección 4 cuando se fije.
- El modelo nuevo no está construido ni simulado todavía. Ninguna cifra de "lo que debe verse" es un resultado: son predicciones teóricas que la simulación debe confirmar.
