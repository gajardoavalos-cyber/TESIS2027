# Guía de estudio: alimentador BT 3F-4H con un IC y control según la tesis del Prof. Espina

**Versión 3 (18 de diciembre de 2026): solo bloques nativos de PLECS, control ordenado en 7 subsistemas y cableado corregido**

**Modelo:** `Simulación/Alimentador_BT4H_IC_Espina.plecs`
**Lo genera:** `Simulación/validacion_IC_1F/aplicar_control_espina.pl`, a partir de `Alimentador_BT4H_IC_fase_1.plecs`, con la tensión fijada en 220 V. **El archivo original no se modifica.**
**Verificación previa a PLECS:** `Simulación/validacion_IC_1F/verificar_control_espina_offline.pl`
**Documento hermano:** `propuesta_control_IC_espina_18dic.md`, con la justificación y la comparación con la tesis.

> **Qué cambió respecto de la versión 1.** Todo el control, la planta y la instrumentación están armados con **bloques propios de la librería de PLECS**: Gain, Sum, Product, Math Function, Trigonometric Function, Abs, Min/Max, Constant, Saturation, Discrete Transfer Fcn, Discrete Integrator, Discrete PID Controller, Sine Wave, Periodic Average, Lookup Table, Demux y Mux. **En el modelo ya no hay ningún bloque Function (f(u)) ni C-Script.** Cada operación matemática es un bloque que se ve y se puede abrir con doble clic.

> **Estado honesto.** El `.plecs` pasa la revisión estructural: 0 errores; todos los From tienen su Goto, todas las entradas están conectadas, ninguna salida tiene dos conexiones separadas y no hay variables sin definir. Además, simulé el control fuera de PLECS reproduciendo cada bloque nativo (sección 15). La versión 2 se corrió en PLECS y falló por 4 conexiones mal escritas (sección 13.0); esta versión 3 las corrige, **pero todavía no se ha corrido en PLECS**.

---

## Parte I. Organización del modelo

### 1. El mapa en una figura

```
 S/E (va, vb, vc)          tramo 1 (0,1 km)            tramo 2 (0,1 km)            final del alimentador
  estrella a tierra ─ ia ─ R1a ─ L1a ─────(cerca)───── R2a ─ L2a ──┬── Carga a ── van ──┬── IC 1 + MR 1 (L)
                    ─ ib ─ R1b ─ L1b ──────────────── R2b ─ L2b ──┼── Carga b ── vbn ──┤
                    ─ ic ─ R1c ─ L1c ──────────────── R2c ─ L2c ──┼── Carga c ── vcn ──┤
  Tierra SE ─────── in ─ R1n ─ L1n ──────────────── R2n ─ L2n ──┴─────────────────────┴── (N)  vn → Tierra referencia

  Consigna P_IC 1 ──P*──► IC 1 + MR 1 ──med──► Mediciones / Senales scopes ──► 5 scopes
```

Hay tres capas:

- **La red** (nivel superior): la S/E, los 4 conductores en dos tramos, las cargas y los instrumentos.
- **La unidad `IC 1 + MR 1`**, que contiene a su vez `Micro-red` (Thévenin), `IC` (la planta: el puente H en modelo promedio) y `Control IC (Espina)`.
- **La instrumentación**: `Mediciones`, `Senales scopes` y cinco scopes.

### 2. Convención de signos (una sola en todo el modelo)

- **Red:** $P_\varphi > 0$ significa que la S/E entrega a la fase. $i_a, i_b, i_c$ son positivas desde la S/E hacia la carga. $i_n$ es positiva en el sentido del retorno, de modo que $i_n = i_a+i_b+i_c$.
- **IC:** $P_{IC} > 0$ y $Q_{IC} > 0$ significan que **el IC entrega** a la fase (convención generador, como en la tesis). $P_{DC} > 0$ significa que **la Micro-red entrega** al IC.
- La consigna entra sin cambio de signo ($P^* = P_{IC}$). La única inversión de signo está a la vista, en dos bloques Gain = −1 de la zona B0 del control (sección 13).

---

## Parte II. Catálogo de los bloques nativos que usa el modelo

Úsalo como diccionario: si el profesor apunta a un bloque, aquí está qué es, cómo se configura y qué responder. Para ver los parámetros de cualquier bloque, haz doble clic sobre él.

| Bloque PLECS (librería) | Ícono | Qué calcula | Parámetros que usamos | Respuesta corta |
|---|---|---|---|---|
| **Gain** (Control / Math) | triángulo con K | $y = K\,u$ | `K` (aquí −1, 2) | "Multiplica por una constante." |
| **Sum** (Control / Math) | rectángulo con + y − | Suma y resta las entradas en orden: `+-` da $y = u_1 - u_2$ | `Inputs` = cadena de signos; `IconShape` = rectangular | "Es un sumador; los signos están dibujados en cada entrada." |
| **Product** (Control / Math) | rectángulo con × y ÷ | Multiplica o divide las entradas en orden: `**` da $u_1u_2$ y `*/` da $u_1/u_2$ | `Inputs` = cadena de operadores | "Multiplicador; con `/` divide." |
| **Math Function** (Control / Math) | caja con la función | `square`: $u^2$; `square root`: $\sqrt u$ | `Function` | "Aplica una función matemática." |
| **Trigonometric Function** (Control / Math) | caja con sin o cos | $\sin u$ o $\cos u$ ($u$ en radianes) | `Function` = sin/cos, `Unit` = rad | "Seno o coseno del ángulo del PLL." |
| **Abs** (Control / Math) | caja con abs | $\lvert u\rvert$ | — | "Valor absoluto." |
| **Min/Max** (Control / Math) | caja con min o max | El menor o el mayor de las entradas | `Operation` = min/max | "Con un min y un max armo un límite variable." |
| **Constant** (Control / Sources) | caja con el valor | Una constante | `Value` | |
| **Saturation** (Control / Discontinuous) | caja con la curva recortada | Limita entre `Lower limit` y `Upper limit` | límites | "Límite físico o protección numérica." |
| **Discrete Transfer Fcn** (Control / Discrete) | fracción en z | Filtro $Y(z)/U(z) = \text{num}(z)/\text{den}(z)$, que se ejecuta cada `Ts` | `Numerator`, `Denominator`, `Ts` | "Es la función de transferencia discreta, como en el DSP; los coeficientes salen del init." |
| **Discrete Integrator** (Control / Discrete) | caja con $T/(z-1)$ | $y[k] = y[k-1] + T\,u[k-1]$ (Euler hacia adelante) | método = Forward Euler, `Sample time` = Ts | "Integra; al ser Euler hacia adelante, no tiene paso directo y evita lazos algebraicos." |
| **Discrete PID Controller** (Control / Discrete) | caja "PID" | $u = K_pe + K_i\,\frac{T}{z-1}e$ (tipo PI), con anti-windup opcional | tipo = PI, `Kp`, `Ki`, `Sample time` = Ts, saturación interna/externa, anti-windup por **back-calculation** con `Kbc` | "Es el PI de la librería de PLECS, en forma paralela y discreta." |
| **Sine Wave** (Control / Sources) | sinusoide | $y = A\sin(\omega t + \varphi)$ | `Amplitude`, `Frequency` (rad/s), `Phase` (rad) | "Genera la tensión de la S/E para los cálculos de cabecera." |
| **Periodic Average** (Control / Filters) | caja con escalones | Promedio de la entrada sobre una ventana fija $T$ | `Averaging period` = 1/f_g | "Valor medio de un ciclo; aquí es un instrumento, no está en el control." |
| **Lookup Table 1D** + **Clock** | | $y = f(t)$ a partir de una tabla | `x` = tiempos, `f(x)` = valores | "Perfil de consigna en el tiempo." |
| **Signal Mux / Demux** | barra gris | Junta o separa señales en un vector | `Width` | "Solo cableado." |
| **Goto / From** | triángulos con nombre | Cables "inalámbricos" por etiqueta | `Tag`, `Scope` = Schematic | "Solo cableado; evita cruzar líneas." |
| **Scope** | pantalla | Gráficos | número de ejes | "No afecta la simulación." |

**Configuración del Discrete PID Controller en este modelo** (doble clic en cada uno para comprobarlo):

| Parámetro del diálogo | `PI del PLL` | `PI de potencia P` y `PI de potencia Q` |
|---|---|---|
| Controller type | PI | PI |
| Parameter source | internal | internal |
| Proportional gain Kp | `Kp_pll` ≈ 178 | `Kp_P` ≈ 6,4·10⁻³ A/W |
| Integral gain Ki | `Ki_pll` ≈ 15 791 | `Ki_P` ≈ 0,20 A/(W·s) |
| Saturation | internal (límites ±inf, es decir, sin límite) | **external**: el límite lo pone el bloque que viene después, y el PI recibe la salida ya saturada por su puerto **u\*** |
| Anti-windup method | none | **Back-Calculation**, con `Kbc_P` = Ki/Kp = ω_c (el valor que sugiere la ayuda de PLECS para un PI) |
| Integration method | Forward Euler | Forward Euler |
| Sample time | `Ts` | `Ts` |

---

## Parte III. Los parámetros (Initialization commands)

Están en *Simulation → Simulation Parameters → Initialization*.

| Sección | Variables | Significado |
|---|---|---|
| 1. Muestreo y bus DC | `Ts = 1/15000`, `Ts_m`, `V0 = 400`, `C_bus = 4.7e-3` | Período del control (15 kHz, como un DSP), muestreo de instrumentos, bus DC. |
| 2. Micro-red | `R_th = 0,8 Ω` | La BESS en droop: el bus cae 10 V a 5 kW. Vista desde el IC, es un Thévenin de 400 V detrás de 0,8 Ω. |
| 3. IC | `Vg_rms = 220`, `Vg_pk = 311`, `L_f = 4 mH`, `R_f = 0,1 Ω`, `Vdc_min = 50` | Red y filtro del IC. |
| | `Kp_pr ≈ 20,1`, `Kr_pr = 200`, `wc_pr = 5`, `num_PR`/`den_PR` | Controlador resonante de corriente (Tustin con *prewarping* en 50 Hz). |
| **3b. Control según Espina** | `num_APF`, `den_APF` | APF, ec. (25). |
| | `Kp_pll`, `Ki_pll` | PI del PLL (≈ 20 Hz, ζ = 0,707). |
| | `w_c = 2π·5`, `num_LPF`/`den_LPF` | Pasa-bajos, ec. (26) (τ = 32 ms). |
| | `w_N = 2·w_e`, `num_N`/`den_N` | Notch en 100 Hz, ec. (27). |
| | `S_IC = 6000`, `I_max ≈ 38,6 A` | Capacidad del IC y límite de corriente. |
| | `Kp_P = 2/Vg_pk`, `Ki_P = Kp_P·w_c`, `Kbc_P = Ki_P/Kp_P` | PI de potencia y su anti-windup. |
| | `t_q1`, `Q_IC1` | Consigna de Q: 0 y luego +2000 var desde 1,7 s. |
| 4. Alimentador | `r_km = 0,320`, `x_km = 0,0785` Ω/km; `largo_1 = largo_2 = 0,1 km` | Al 95 mm²: cada tramo tiene 0,032 Ω y 25 μH. El neutro tiene la misma sección. |
| 5. Cargas | 3000 / 1500 / 800 W → 16,1 / 32,3 / 60,5 Ω | El desbalance base. |
| 6. Ensayo | `Tsim = 2`, `P_IC1 = 0 → 1850 → −3000 → 5000 W` en 0,4, 0,9 y 1,4 s | La consigna del IC 1. |
| 7. Cálculo fasorial | `teo_*` | Valores teóricos de régimen permanente (sección 7). |

---

## Parte IV. El alimentador de 3 fases y 4 hilos, bloque a bloque

### 3. Subestación

| Bloque | Tipo | Qué hace |
|---|---|---|
| `va`, `vb`, `vc` | AC Voltage Source | Fuentes ideales $V_{pk}\sin(\omega t+\phi)$, de 311 V y desfasadas 0, −120° y +120°. **Imponen tensión y frecuencia: la red es "fuerte" y el IC la sigue.** |
| `Tierra SE` | Ground | El neutro de la estrella está aterrizado en la S/E (sistema TN). |

### 4. Cabecera

| Bloque | Qué mide |
|---|---|
| `ia`, `ib`, `ic` (Ammeter, terminal 1 hacia la S/E) | Corriente de cada fase saliendo de la S/E. |
| `in` (Ammeter, orientado al revés) | Corriente de retorno por el neutro: $i_n = i_a+i_b+i_c$. Vale 0 solo si la carga está equilibrada. |

Aquí se mide el desbalance que el lazo rápido de la tesis quiere corregir ($P_a$, $P_b$, $P_c$).

### 5. Los dos tramos

`R1x/L1x` (S/E → "cerca") y `R2x/L2x` ("cerca" → final), para cada fase y para el neutro; cada tramo tiene 0,032 Ω y 25 μH. Hay dos ideas clave:

- **El neutro tiene impedancia**, así que en el final del alimentador "flota": $V_N \ne 0$ cuando hay desbalance.
- **R/X ≈ 4, es decir, la línea es resistiva.** La tensión depende sobre todo de P: $\Delta V \approx (RP + XQ)/V$. Este es el argumento físico para que el lazo rápido actúe sobre P por fase.

### 6. Final del alimentador

| Bloque | Qué es |
|---|---|
| `Carga a/b/c` (Resistor) | Cargas fase-neutro de 3000, 1500 y 800 W. Son resistivas: su potencia cambia con $V^2$. |
| `van`, `vbn`, `vcn` (Voltmeter) | Tensión fase-neutro en el final: lo que ve el cliente. |
| `vn` + `Tierra referencia` | Tensión del neutro flotante respecto de tierra. Por la tierra de referencia no circula corriente. |
| `IC 1 + MR 1` | La unidad, conectada **fase-neutro** (L a la fase a, N al neutro), como se acordó el 9-dic. |
| `Consigna P_IC 1` (Clock + Lookup Table 1D) | El perfil $P^*(t)$. En la tesis lo entregará el lazo rápido. |

### 7. El cálculo teórico (sección 7 del init) y los valores esperados

1. Cada fase es una rama: $E_k$ → $Z_l$ → carga $G_k$ → neutro $N$ → $Z_n$ → tierra de la S/E.
2. El IC (fp = 1) entra como una conductancia negativa: $G_a = 1/R_a - P_{IC}/|V_{an}|^2$.
3. La admitancia de cada rama es $Y_k = G_k/(1+Z_lG_k)$.
4. El **teorema de Millman** da el neutro flotante: $V_N = \dfrac{\sum Y_kE_k}{\sum Y_k + 1/Z_n}$. Con ramas iguales, $\sum Y_kE_k = 0$; **el desbalance es lo que hace $V_N \ne 0$.**
5. Con eso se calculan $I_k = Y_k(E_k - V_N)$, $V_{kn} = E_k - V_N - Z_lI_k$ y $P_k = \mathrm{Re}(E_kI_k^*)$.
6. Se itera 50 veces, porque $G_a$ depende de $|V_{an}|$.
7. Como PLECS no acepta complejos en el init, se separan las partes real e imaginaria.
8. Por último, $V_{dc}$ resulta de $V_{dc} = V_{th} - R_{th}P_{dc}/V_{dc}$.

| Tramo | $P_{IC}$ | $P_a$ | $P_b$ | $P_c$ | $V_{an}$ | $V_{bn}$ | $V_{cn}$ | $I_n$ | $V_N$ | $V_{dc}$ |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 – 0,4 s | 0 W | 2980 W | 1499 W | 800 W | 218,6 V | 219,8 V | 220,1 V | 8,74 A | 0,58 V | 400,0 V |
| 0,4 – 0,9 s | +1850 W | 1142 W | 1496 W | 800 W | 219,6 V | 219,4 V | 219,9 V | **2,73 A** | 0,18 V | 396,3 V |
| 0,9 – 1,4 s | −3000 W | 6001 W | 1503 W | 801 W | 216,8 V | 220,4 V | 220,4 V | 22,2 A | 1,46 V | 405,9 V |
| 1,4 – 1,7 s | +5000 W | −1949 W | 1492 W | 799 W | 221,4 V | 218,8 V | 219,7 V | 14,3 A | 0,94 V | 389,6 V |

**Cómo leer la tabla:**

- Con 1850 W, $P_a$ ≈ el promedio de las tres fases (1146 W) y **$I_n$ cae de 8,7 A a 2,7 A**: es el efecto de equilibrio que persigue la tesis.
- Con −3000 W, el desbalance empeora.
- Con +5000 W, la fase a devuelve potencia a la S/E y $V_{an}$ sube.
- $V_{dc}$ baja cuando el IC exporta.
- Desde 1,7 s hay Q y la tabla ya no aplica: el cálculo teórico no incluye reactiva.

### 8. Subsistema `Mediciones` (ahora solo con bloques nativos)

| Bloques | Qué hacen |
|---|---|
| `Reloj` → `G_t` | Publica el tiempo $t$, que usan las tablas teóricas. |
| `va/vb/vc en cabecera` (**Sine Wave**) | $V_{pk}\sin(\omega_gt + \phi)$: reproducen la tensión ideal de la S/E. La fase se escribe `mod(phi, 2*pi)` porque el bloque espera un valor en [0, 2π). |
| `Pa: v x i` (**Product**) → `prom. 1 ciclo Pa` (**Periodic Average**, 20 ms) → `G_Pa` (y lo mismo para b y c) | **Potencia activa de cabecera por fase** = valor medio de $v\cdot i$ en un ciclo. |
| `Van^2` (**Math**: square) → `prom. 1 ciclo Van` → `raiz Van` (**Math**: sqrt) (y lo mismo para Vbn, Vcn, Ia, Ib, Ic, In, Vn) | **Valor rms** = $\sqrt{\langle x^2\rangle}$: es la definición, bloque a bloque. |
| `F_IC1_med` → `Demux IC 1` → `G_Pic`, `G_Qac1`, `G_Vdc1`, `G_PDC1` | Separa el vector del IC: [P_IC, Q_IC, V_dc, P_DC]. |
| `Pa calculada`, ..., `Vdc calculada` (Lookup Table 1D sobre t) | Los valores teóricos de la sección 7, como escalones en el tiempo. |

Una aclaración que conviene tener lista: el **promedio de un ciclo está bien aquí porque es un instrumento**. Lo que el profesor objetó fue usarlo **dentro del control**, y ahí ya no está.

### 9. `Senales scopes` y los cinco scopes

`Senales scopes` solo junta las etiquetas en vectores con Mux. Los scopes son:

| Scope | Qué mirar |
|---|---|
| `Cabecera` | $P_a$, $P_b$ y $P_c$, y $P^*$ frente a $P_{IC}$. |
| `Tensiones al final` | $V_{an}$, $V_{bn}$, $V_{cn}$ y $V_N$ (simulado y teórico). |
| `Corrientes` | $I_a$, $I_b$, $I_c$ e $I_n$. |
| `Simulado vs calculado` | **La validación**: $P_a$, $V_{an}$, $V_{bn}$, $I_n$ y $V_{dc}$ deben coincidir con la tabla. |
| `IC 1 (fase a)` | $v_{an}$; $P^*$, $P_{IC}$ y $P_{DC}$; $V_{dc}$; $Q_{IC}$. |

---

## Parte V. La unidad `IC 1 + MR 1`, bloque a bloque

### 10. Nivel de la unidad

| Bloque | Qué hace |
|---|---|
| `P_IC*` (entrada 1) | Lleva la consigna **directo** al terminal P* del control. |
| `Reloj Q` + `Perfil Q_IC(t)` | La consigna de reactiva (0 y luego 2000 var desde 1,7 s), que va al terminal Q* del control. |
| `Micro-red`, `IC`, `Control IC (Espina)` | Secciones 11, 12 y 13. |
| `G_ic_med` / `F_u_med` → `med` | Sale el vector [P_IC, Q_IC, V_dc, P_DC] **sin inversiones de signo**. |
| `F_u_dm` → `Demux_u` | Separa `med` para el scope. |
| `Scope IC + MR` | Tres ejes: P (consigna y medida), Q (consigna y medida) y V_dc. |
| **Eliminados** | Los cuatro bloques ×(−1) del diseño anterior y todas las Function. |

### 11. `Micro-red` (sin cambios)

`Fuente Vth` = 400 V, `Rth` = 0,8 Ω y `C_bus` = 4,7 mF: es la BESS en droop sin secundario, $V_{dc} = V_0 - R_di_{dc}$. **La Micro-red se entera del cambio del IC a través de su $V_{dc}$, sin comunicación.** `C_bus` absorbe el rizado de 100 Hz del IC monofásico.

### 12. `IC` (la planta)

| Bloque | Tipo | Ecuación / función |
|---|---|---|
| `Fuente promedio v_inv` | Voltage Source controlada | Impone $v_{inv} = v_{inv}^*$: el valor medio del puente H en un período de conmutación. |
| `R_f`, `L_f` | Resistor, Inductor | $L_f\,di_o/dt = v_{inv} - R_fi_o - v_g$ |
| `Am_ac` | Ammeter | $i_{ac}$, que **entra** al IC (por eso el control usa $i_o = -i_{ac}$). |
| `Vm_g` | Voltmeter | $v_g = v_{an}$ en bornes del IC. |
| `Vdc >= Vdc_min` | **Saturation** | Piso de 50 V, solo para no dividir por cero. No actúa en operación normal. |
| `i_dc = v_inv x i_ac div V_dc` | **Product** (`**/`) | **Balance de potencia del puente sin pérdidas:** $V_{dc}i_{dc} = v_{inv}i_{ac}$, despejado como $i_{dc} = v_{inv}\cdot i_{ac}/V_{dc}$. Las entradas son, en orden, $v_{inv}$, $i_{ac}$ y $V_{dc}$. |
| `Fuente i_dc (balance P)` | Current Source controlada | Impone esa corriente en el lado DC. |
| `Am_dc`, `Vm_dc` | Ammeter, Voltmeter | Sensores DC: $i_{dc}$ entra al bus. |
| `P_dc = V_dc x i_dc` | **Product** (`**`) | Potencia instantánea del bus (con rizado de 100 Hz), que sale por "P_dc instantanea". |
| `Mux_o` → "V_dc, i_dc, v_g, i_ac (al control)" | Mux | Las cuatro mediciones que van al control. |
| **Eliminados** | | Los promedios de un ciclo, el retardo $z^{-N}$ y la salida 8. **El cálculo de P y Q está ahora en el control (zona B3), como en el DSP de la tesis.** |

### 13. `Control IC (Espina)`, bloque a bloque

#### 13.0 Cómo está ordenado (versión 3)

Al hacer doble clic en `Control IC (Espina)` aparece un **diagrama de bloques con 7 subsistemas**, que se lee de izquierda a derecha:

```
 mediciones ─► Demux ─► [B0 Signos] ─► [B3 Potencias P y Q] ─► [B4 Lazo de potencia] ─► [B5 Referencia i*] ─► med
                        [B1 APF]   ─► [B2 PLL]             ──────────────────────────► [B6 Lazo de corriente] ─► v_inv*
 P*, Q* ───────────────────────────────────────────────────►(B4)
```

- **Cada subsistema muestra el nombre de sus puertos** en el ícono (no tienen máscara), así que se ve qué entra y qué sale.
- **Entre subsistemas, las señales viajan con nombre:** un Goto pegado a cada salida y un From pegado a cada entrada. Por ejemplo, la salida `th` de B2 llega a la entrada `th` de B5. Los nombres son `v_g`, `v_beta`, `i_o`, `p_dc`, `th`, `w`, `Vpk` (= V^), `xi`, `P`, `Q`, `P_dc`, `Id`, `Iq`, `iref` (= i\*) y `vinv` (= v_inv\*).
- **Dentro de cada subsistema, los bloques nativos van unidos con cables reales.** Solo B4 usa algunas etiquetas internas, para la realimentación del anti-windup (`u_P`, `u_Q`) y para el límite L.
- Abajo están los tres scopes: `Scope potencia`, `Scope PLL` y `Scope corriente`.

**El error que salió en PLECS («Cannot create connection to terminal 1 of xi (ec. 40)...»)** era un error de mi script, no del diseño. Cuando una salida iba a dos destinos, el script escribía dos conexiones separadas, y PLECS solo acepta **una conexión con derivaciones**. Las cuatro conexiones rechazadas fueron el error ξ y la frecuencia ω del PLL, más las dos prealimentaciones. Sin ellas, el PLL no giraba (θ quedaba fijo), Id se iba a su límite de ±38 A y P y Q oscilaban, que es lo que muestra tu captura. Ahora el script junta automáticamente esas conexiones en ramas, y el verificador revisa esta regla. Con el modelo anterior, el verificador nuevo encuentra exactamente esos 4 errores.

#### 13.1 Entradas del control

| Bloque | Qué es |
|---|---|
| `P* (consigna)` → `G_P_ref` | Potencia activa pedida (en la tesis, la entrega el lazo rápido). Etiqueta `P_ref`. |
| `Q* (consigna)` → `G_Q_ref` | Potencia reactiva pedida. Etiqueta `Q_ref`. |
| `V_dc, i_dc, v_g, i_ac (del IC)` → **Demux** `Demux_med` | Separa las mediciones en las etiquetas `V_dc`, `i_dc`, `v_g` e `i_ac`. |

#### 13.2 `B0 Convencion generador` (entradas i_ac, V_dc, i_dc → salidas i_o, p_dc)

| Bloque | Tipo | Ecuación |
|---|---|---|
| `i_o = -i_ac` | **Gain** K = −1 | $i_o = -i_{ac}$: la corriente es positiva **saliendo** del IC. El amperímetro del IC la mide entrando. |
| `V_dc x i_dc` | **Product** `**` | $V_{dc}\,i_{dc}$ |
| `p_dc = -V_dc i_dc` | **Gain** K = −1 | Potencia que la Micro-red entrega al IC. |

#### 13.3 `B1 APF` (v_g → v_beta), tesis ec. (25)

| Bloque | Tipo | Ecuación |
|---|---|---|
| `APF (ec. 25)` | **Discrete Transfer Fcn** | $G(s) = -\dfrac{s-\omega_e}{s+\omega_e}$ → $G(z) = \dfrac{az+1}{z+a}$, con $a = -0{,}979$. La salida $v_\beta$ es $v_g$ atrasada 90° a 50 Hz, con la misma amplitud. Reemplaza al retardo $z^{-N}$. |

#### 13.4 `B2 PLL monofasico (APF)` (v_alfa, v_beta → th, w, V^, xi), tesis fig. 25 y ec. (40)

Se lee en tres partes, de izquierda a derecha:

**(a) Amplitud.**

| Bloque | Tipo | Función |
|---|---|---|
| `v_a^2`, `v_b^2` | **Math** (square) | $v_\alpha^2$, $v_\beta^2$ |
| `v_a^2 + v_b^2` | **Sum** `++` | |
| `raiz` | **Math** (square root) | $\hat V = \sqrt{v_\alpha^2+v_\beta^2}$ (≈ 311 V) |
| `V^ >= Vg_pk div 2` | **Saturation** | Evita dividir por casi cero en el arranque. Sale por el puerto `V^`. |

**(b) Error de ángulo.**

| Bloque | Tipo | Función |
|---|---|---|
| `v^a = v_a div V^` (`*/`), `v^b = v_b div V^` (`/*`) | **Product** | **Normalización**: el vector $(\hat v_\alpha, \hat v_\beta)$ tiene módulo 1. Es el bloque $u/\lvert u\rvert$ de la fig. 25. En el segundo, el orden de los operadores es `/*` solo para que los cables no se crucen: calcula lo mismo, $v_\beta/\hat V$. |
| `cos(th)`, `sin(th)` | **Trigonometric Function** | Seno y coseno del ángulo estimado, que llega realimentado desde la derecha por el cable inferior. |
| `v^b cos(th)`, `v^a sin(th)` | **Product** `**` | Los dos términos del producto cruz. |
| `xi (ec. 40)` | **Sum** `+-` | $\xi = \hat v_\beta\cos\theta - \hat v_\alpha\sin\theta = \sin(\theta_g-\theta)$. Sale también por el puerto `xi` para el scope. |

**(c) Lazo del PLL.**

| Bloque | Tipo | Función |
|---|---|---|
| `PI del PLL` | **Discrete PID Controller** (PI) | $\Delta\omega = K_p\xi + K_i\sum T_s\xi$, con $K_p$ ≈ 178 y $K_i$ ≈ 15 791 (≈ 20 Hz, ζ = 0,707). |
| `w_e` | **Constant** | $\omega_e = 2\pi\cdot50$: la prealimentación de la frecuencia nominal. |
| `w = w_e + dw` | **Sum** `++` | $\omega$, que sale por el puerto `w`. |
| `th = integral de w` | **Discrete Integrator** (Forward Euler) | $\theta[k] = \theta[k-1] + T_s\omega[k-1]$, que sale por el puerto `th` **y vuelve** a `cos(th)` y `sin(th)`. Al no tener paso directo, el lazo se puede cerrar sin un lazo algebraico. |

Con esto, $v_g = \hat V\cos\theta$. Engancha en unos 50 ms.

#### 13.5 `B3 Potencias P y Q` (v_g, v_beta, i_o, p_dc → P, Q, P_dc), tesis ec. (23) a (29)

| Bloque | Tipo | Ecuación |
|---|---|---|
| `p = v_g i_o (ec. 23)` | **Product** `**` | $p = v_g\,i_o$: valor medio P más un rizado a 100 Hz. |
| `q = v_beta i_o (ec. 24)` | **Product** `**` | $q = v_\beta\,i_o$: valor medio Q (> 0 si el IC entrega reactiva inductiva). |
| `LPF P (ec. 26)`, `LPF Q (ec. 26)`, `LPF P_dc (ec. 26)` | **Discrete Transfer Fcn** | $\omega_c/(s+\omega_c)$, con $\omega_c = 2\pi\cdot5$: τ = 32 ms. **Fija la velocidad de la medición.** |
| `Notch P (ec. 27)`, `Notch Q (ec. 27)`, `Notch P_dc (ec. 27)` | **Discrete Transfer Fcn** | Cero exacto en 100 Hz y ganancia DC 1: elimina el rizado que el LPF deja pasar. |

Hay tres filas iguales: P arriba, Q al medio y P_dc abajo.

#### 13.6 `B4 Lazo de potencia` (P\*, Q\*, P, Q, V^ → Id, Iq)

**Canal P (arriba).** El canal Q (al medio) es idéntico, con Q en vez de P.

| Bloque | Tipo | Función |
|---|---|---|
| `LPF P*` | **Discrete Transfer Fcn** | La consigna pasa por el mismo pasa-bajos que la medición, para que el error no acumule un valor ficticio durante el transitorio. |
| `e_P` | **Sum** `+-` | $e_P = P^*_f - P$ |
| `PI de potencia P` | **Discrete PID Controller** (PI, saturación externa, anti-windup por *back-calculation*) | Entrada **e** a la izquierda, al centro. Entrada **u\*** a la izquierda, arriba, desde el From `u_P`. Salida u. |
| `2 x P*` | **Gain** K = 2 | $2P^*$ |
| `prealim. 2P* div V^` | **Product** `*/` | $2P^*/\hat V$: la prealimentación. El V^ llega por la etiqueta interna `V4`. |
| `Id_u = prealim. + PI` | **Sum** `++` | $\hat I_{d,u}$ |
| `\|Id\| <= I_max` | **Saturation** [−I_max, I_max] | El límite de corriente (38,6 A). La salida es `Id`. |
| `u*_P = Id - prealim.` | **Sum** `-+` | La parte del PI que de verdad se aplicó después del límite. Se publica como `u_P` y vuelve a la entrada u\* del PI: es el **anti-windup**. |

**Límite variable de Iq (abajo).** Le da prioridad a la potencia activa.

| Bloque | Tipo | Función |
|---|---|---|
| `Id^2` | **Math** (square) | $\hat I_d^2$ (Id llega por la etiqueta interna `Id4`). |
| `I_max^2` | **Constant** | |
| `I_max^2 - Id^2` | **Sum** `-+` | |
| `\|.\|` | **Abs** | Protege la raíz de un valor levemente negativo por redondeo. |
| `L = raiz` | **Math** (square root) | $L = \sqrt{I_{max}^2 - \hat I_d^2}$ → etiqueta `L` |
| `-L` | **Gain** −1 | → etiqueta `mL` |
| `min(Iq_u, L)`, `max(., -L)` | **Min/Max** | Saturación con límites variables $[-L, L]$. La salida es `Iq`. |

#### 13.7 `B5 Referencia de corriente` (Id, Iq, th → i\*)

| Bloque | Tipo | Función |
|---|---|---|
| `cos(th)`, `sin(th)` | **Trigonometric Function** | |
| `Id cos(th)`, `Iq sin(th)` | **Product** `**` | Corriente activa (en fase con $v_g$) y reactiva (atrasada 90°). |
| `i* = Id cos + Iq sin` | **Sum** `++` | $i^* = \hat I_d\cos\theta + \hat I_q\sin\theta$ |

Es el análogo de las figs. 31 y 32 de la tesis. Allá se arma una **tensión**, porque los inversores forman la red. Aquí se arma una **corriente**, porque el IC sigue a la S/E.

#### 13.8 `B6 Lazo de corriente (PR)` (i\*, i_o, v_g, V_dc → v_inv\*)

| Bloque | Tipo | Función |
|---|---|---|
| `e_i = i* - i_o` | **Sum** `+-` | Error de corriente. |
| `PR 50 Hz (Tustin)` | **Discrete Transfer Fcn** | Resonante: ganancia muy alta a 50 Hz, así que sigue la sinusoide sin error (el argumento del §III.1 de la tesis). |
| `v_inv* = v_g + v_L` | **Sum** `++` | Prealimentación de la tensión de red. |
| `-V_dc` | **Gain** −1 | |
| `min(v, V_dc)`, `max(v, -V_dc)` | **Min/Max** | $\lvert v_{inv}^*\rvert \le V_{dc}$: el puente H no entrega más que la tensión real del bus. |

#### 13.9 Scopes internos

| Scope | Qué debe verse |
|---|---|
| `Scope potencia` | P sigue a P* (primer orden con τ ≈ 32 ms, sin error final). Q ≈ 0 y luego 2000 var desde 1,7 s. Id ≈ 12 / −19 / 32 A según el tramo; Iq ≈ 0 y luego ≈ 12,7 A. **Si P y Q oscilan, o Id se pega en ±38 A, el PLL no está funcionando.** |
| `Scope PLL` | ω ≈ 314,16 rad/s, V^ ≈ 311 V y ξ → 0 en menos de 0,1 s. |
| `Scope corriente` | i_o encima de i\*; v_beta atrasada 90° respecto de v_g y con la misma amplitud. |

### 14. Escalas de tiempo

| Lazo | Velocidad | Separación |
|---|---|---|
| Corriente (PR) | ≈ 800 Hz | — |
| PLL | ≈ 20 Hz | |
| Medición y lazo de potencia | ≈ 5 Hz (τ = 32 ms) | ~160 veces más lento que el de corriente |
| Lazo rápido de la tesis | ≈ 0,5 Hz (τ ≈ 0,3 s; **por verificar** al bajar $K_i$) | ~10 veces más lento que el de potencia (el criterio de la p. 39 de la tesis) |

---

## Parte VI. Resultados esperados y cómo correrlo

### 15. Verificación fuera de PLECS (ya hecha)

`verificar_control_espina_offline.pl` reproduce exactamente las ecuaciones de los bloques nativos: el PI de PLECS con Euler hacia adelante, el anti-windup por recálculo con u\*, el integrador de θ y el APF, el LPF y el Notch con los mismos coeficientes. Corre contra una red ideal de 220 V, con la planta L-R integrada a $T_s/20$:

| t [s] | P* [W] | P medida [W] | P real (1 ciclo) [W] | Q* [var] | Q medida [var] | Id [A] | Iq [A] |
|---|---|---|---|---|---|---|---|
| 0,39 | 0 | 0,0 | 0,0 | 0 | 0,0 | 0,00 | 0,00 |
| 0,42 | 1850 | 845 (subiendo) | 1928 | 0 | −0,7 | 12,23 | 0,14 |
| 0,89 | 1850 | **1850,0** | 1850,0 | 0 | 0,0 | 11,90 | −0,08 |
| 1,39 | −3000 | **−3000,0** | −3000,0 | 0 | 0,0 | −19,29 | 0,10 |
| 1,69 | 5000 | **4999,4** | 5000,0 | 0 | 0,0 | 32,15 | −0,20 |
| 1,99 | 5000 | 5000,2 | 5000,0 | 2000 | **1999,9** | 32,23 | 12,66 |

Lo que muestra: la potencia **real** llega a la consigna en ~1 ciclo, gracias a la prealimentación (sobrepaso de ~4 %). La **medida** la sigue con τ ≈ 32 ms. El error permanente es **cero**. El PLL engancha antes de 0,1 s y el error de corriente es de 0,07 A rms.

### 16. Cómo correrlo en PLECS

1. Abre `Alimentador_BT4H_IC_Espina.plecs` y presiona *Start* (son 2 s simulados).
2. Mira `Simulado vs calculado`: hasta 1,7 s las curvas deben coincidir con la tabla de la sección 7.
3. Mira `Scope IC + MR`, dentro de la unidad, y después `Scope PLL` y `Scope potencia`, dentro del control.
4. Toma capturas para la reunión.

### 17. Si PLECS reclama algo

| Síntoma | Qué revisar |
|---|---|
| «Cannot create connection to terminal ...» | Una salida con dos conexiones separadas. Ya está corregido y el verificador lo revisa (sección 13.0). Si vuelve a aparecer, mándame la captura. |
| Un bloque Sum, Product o Min/Max aparece girado | La orientación se dejó como la trae la librería. Gíralo con Ctrl+R sin cambiar sus conexiones. |
| Error en `PI del PLL` o `PI de potencia` | Abre el bloque (doble clic) y compara con la tabla de la Parte II. Es el bloque de librería «Discrete PID Controller»: deben verse las entradas e y u\* (solo en los de potencia). |
| *Algebraic loop* | No debería ocurrir: el integrador de θ y los PI usan Euler hacia adelante. Si aparece, anota la ruta que indica PLECS. |
| P o Q oscilan | Revisa primero `Scope corriente`: i_o tiene que estar encima de i*. Si están en contrafase, revisa la zona B0. |
| El PLL no engancha | En `Scope corriente`, v_β tiene que ir **atrasada** respecto de v_g. |
| Advertencia por la fase del Sine Wave | Se escribió `mod(phi, 2*pi)` justamente para que la fase quede en [0, 2π). |

Las correcciones se hacen **en el script** y se vuelve a generar el modelo. No se editan a mano en el `.plecs`.

---

## Parte VII. Preguntas rápidas del profesor

- **¿Qué es este bloque?** Di su tipo, su ecuación y su función (catálogo de la Parte II y tablas de la sección 13).
- **¿Dónde está mi tesis aquí?** En el APF (ec. 25), en el cálculo de P y Q (ec. 23–29, figs. 20–21), en el PLL (fig. 25, ec. 40), en el resonante (§III.1) y en la separación de escalas (p. 20 y p. 39).
- **¿Por qué no droop P-f?** Porque la S/E impone la frecuencia. El IC sigue la red y su P la decide el lazo rápido.
- **¿Por qué un PID de la librería y no uno armado a mano?** Porque es el bloque estándar de PLECS, con su anti-windup probado. Se configura como PI.
- **En su tesis usted programó el control en un C-Script (p. 41). ¿Por qué aquí son bloques?** Las ecuaciones son las mismas, pero con bloques nativos cada operación se ve y se puede abrir. En esta etapa de validación, prefiero que el modelo se pueda revisar bloque a bloque. Pasarlo a un C-Script para generar código es un paso posterior.
- **¿Qué es el puerto u\* del PI?** La salida después del límite, sin la prealimentación. Así el integrador sabe que el límite está actuando y no se "infla" (anti-windup por recálculo).
- **¿Por qué la saturación de Iq está hecha con min y max?** Porque su límite $\sqrt{I_{max}^2 - I_d^2}$ cambia en el tiempo, y el bloque Saturation solo admite límites fijos.
- **¿Por qué sigue el promedio de un ciclo en `Mediciones`?** Porque ahí es un instrumento para mostrar la red. En el control se usa el LPF más el Notch.
- **¿Por qué baja I_n con 1850 W?** Porque la fase a queda con una carga neta parecida a las demás, y la suma fasorial de las corrientes se acerca a cero.
- **¿Por qué sube V_an con 5 kW?** Porque la línea es resistiva ($R/X ≈ 4$), así que $\Delta V \approx RP/V$ cambia de signo cuando el IC inyecta.
- **¿Qué falta?** Correrlo en PLECS, comparar con la tabla teórica, decidir con usted si se agrega un droop Q-V por fase y escalar a N IC por fase.
