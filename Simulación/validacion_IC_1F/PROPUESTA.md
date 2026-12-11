# Propuesta de simulación: un IC conectado fase-neutro en el alimentador BT

**Origen:** acuerdo 2 de la reunión del miércoles 9-dic-2026, confirmado por el Prof. Espina ("Todo ok", 9-dic 22:39).

> Validar la simulación del alimentador con 1 IC conectado entre fase y neutro, incorporando un control de corriente o su equivalente de Thévenin, de modo que se puedan validar las variables mostradas en el circuito equivalente de la micro-red.

**Archivo:** `Simulación/Validacion_IC_1F.plecs`, generado con `validacion_IC_1F/generar_IC_1F.pl`.
**Estado:** pasó el verificador estructural (`red_3F/verificar.pl`). **No se ha abierto en PLECS**, porque este PC no lo tiene.

---

## 1. Idea: aislar una sola fase antes de volver a las tres

El modelo `Red_3F_MR_por_fase.plecs` corre, pero mezcla muchas cosas: tres fases, el acople por el neutro, el lazo rápido, la MR completa con su secundario y el SOC. Si algo sale raro, no se sabe de dónde viene.

Por eso la propuesta es validar **un solo tramo fase-neutro**, con todo lo demás congelado. Así cada variable del circuito equivalente se puede comparar con un valor calculado a mano.

```
 S/E 230 V          alimentador (fase)                PCC
  v_s ──i_h──R_lin──L_lin──────────────────●───────────────┐
   │                                        │               │ L
   │                                      R_nog           ┌─┴──────────────┐      ┌──────────────┐
   │                                   (no gestionada)    │ IC monofásico  │ DC+  │ MR (Thévenin)│
   │                                        │             │ PLL + PR 50 Hz ├──────┤ V_th  R_th   │
   │                                        │             │ v_inv-R_f-L_f  ├──────┤ C_bus        │
  ⏚ ──i_n──R_neu──L_neu────────────────────●─────────────┤ N              │ DC−  └──────────────┘
                    alimentador (neutro)                  └────────────────┘
```

Las dos opciones que mencionó el profesor quedan **juntas** en el mismo modelo, una en cada lado del IC:

| Lado | Qué tiene el modelo | Por qué |
|---|---|---|
| **AC: control de corriente** | El IC de `MicroRed_ACDC_IC.plecs` **sin cambios**: SOGI-PLL, i_ac* = 2P* sin θ / V̂ y PR a 50 Hz con feedforward de v_PCC. La red de 50 Hz interna sale por los bornes L y N, igual que en el modelo 3F. | Es el mismo control que usará la tesis. Si aquí sigue la consigna, en el modelo 3F también. |
| **DC: equivalente de Thévenin de la MR** | V_th = V0 = 400 V detrás de R_th = Rd_b = 0,8 Ω (el droop de la BESS), más C_bus. | Con el secundario apagado, la MR vista desde el IC es eso. Así V_dc tiene un valor teórico exacto y se elimina la dinámica de FV, EV y SOC. |

**Si el profesor pensaba en un Thévenin del lado AC** (el IC como una fuente E∠δ detrás de Z_f), el mismo modelo lo valida indirectamente. En régimen permanente se debe cumplir E = V_PCC + (R_f + jωL_f)·I_IC, y v_inv se ve en el scope interno del IC. Si lo pide como bloque aparte, se agrega un selector `Modelo_IC` en el generador.

---

## 2. Variables del circuito equivalente que se validan

Signos con la **notación del 16-dic**: P_IC > 0 significa que el IC entrega a la red, y P_h > 0 que la S/E entrega. El bloque IC conserva su convención interna (P* > 0 importa), por eso en el modelo P* = −P_IC.

| Variable | Qué es | Ecuación teórica (régimen permanente, fasores) |
|---|---|---|
| P_IC | potencia en bornes AC del IC | debe igualar la consigna P_IC ref |
| V_PCC | tensión fase-neutro en el PCC | V = E / (1 + Z·g), con g = 1/R_nog − P_IC/V² |
| ΔV = V_h − V_PCC | caída (o subida) en el alimentador | ΔV ≈ (R_lazo·P_h + X_lazo·Q_h)/V |
| I_h = I_n | corriente de fase y de neutro (en 1F son iguales) | \|I\| = \|g\|·V |
| P_h | potencia en cabecera | P_h = E·g·Re(V) ≈ P_nog − P_IC + pérdidas |
| P_pérd | pérdidas en fase + neutro | R_lazo·I², con R_lazo = R_lin + R_neu |
| Q_ac | reactiva del IC | ≈ 0 (Q* = 0) |
| V_dc | tensión del bus DC | V_dc = (V_th + √(V_th² − 4R_th·P_dc))/2 |
| P_dc vs P_ac | balance del IC | P_dc = P_IC + R_f·(P_IC/V)² |

La inicialización calcula estos valores en la sección 7. El punto fijo en |V| converge en pocas iteraciones. Los valores se dibujan como escalones al lado de los simulados.

---

## 3. Ensayo (`Tsim = 2 s`)

| t [s] | P_IC ref [W] | Qué se mira |
|---|---|---|
| 0 – 0,4 | 0 | el PLL engancha; solo la carga: P_h ≈ P_nog + pérdidas |
| 0,4 – 0,9 | +3000 (entrega) | el IC cubre la carga y exporta: P_h < 0, sube V_PCC |
| 0,9 – 1,4 | −3000 (toma) | el IC importa: P_h ≈ 4,5 kW, baja V_PCC, crecen las pérdidas |
| 1,4 – 2,0 | +5000 (nominal) | mayor subida de tensión y menor V_dc |

### Valores esperados

Calculados con las mismas fórmulas de la sección 7, con R_f = 0,1 Ω, P_nog = 1,5 kW y R_th = 0,8 Ω.

**`largo = 0.2` km (por defecto; R_lazo = 0,128 Ω):**

| P_IC [W] | V_PCC [V] | ΔV [V] | I_n [A] | P_h [W] | P_pérd [W] | V_dc [V] |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 229,17 | 0,83 | 6,50 | 1495 | 5,4 | 400,0 |
| +3000 | 230,83 | −0,83 | 6,45 | −1484 | 5,3 | 393,9 |
| −3000 | 227,49 | 2,51 | 19,64 | 4517 | 49,4 | 405,9 |
| +5000 | 231,92 | −1,92 | 14,98 | −3446 | 28,7 | 389,6 |

**`largo = 0.5` km (MR al final del alimentador; R_lazo = 0,32 Ω):**

| P_IC [W] | V_PCC [V] | ΔV [V] | I_n [A] | P_h [W] | P_pérd [W] | V_dc [V] |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 227,93 | 2,07 | 6,46 | 1487 | 13,4 | 400,0 |
| +3000 | 232,03 | −2,03 | 6,35 | −1461 | 12,9 | 393,9 |
| −3000 | 223,67 | 6,33 | 19,75 | 4544 | 124,9 | 405,9 |
| +5000 | 234,69 | −4,69 | 14,65 | −3370 | 68,7 | 389,6 |

Con 0,5 km se ve el fenómeno 2 de las láminas (subida de tensión local): +4,7 V con 5 kW, unas 2,5 veces más que a 0,2 km.

### Criterio de aceptación (propuesto; conviene acordarlo con el profesor)

Se evalúa en régimen permanente, 0,2 s después de cada escalón:

- P_IC dentro del **±1 %** de la consigna; Q_ac < 50 var.
- V_PCC dentro de **±0,3 V** del teórico; I_n dentro de **±2 %**.
- P_h y pérdidas dentro de **±2 %**. Las pérdidas medidas salen por balance: P_h + P_IC − V²/R_nog.
- V_dc medio dentro de **±1 V**.
- **Ojo con el rizado:** encima del valor medio habrá un rizado de 100 Hz. A 5 kW se estima en **±4 V** (12,9 A de rizado sobre R_th ∥ C_bus ≈ 0,31 Ω). Es el fenómeno 5 de las láminas, y aquí se mide por primera vez.
- Transitorio: el escalón de P_IC se asienta en menos de 2–3 ciclos (el PR tiene un ancho de banda de 800 Hz). El PLL no debe perder el enganche con la subida de tensión.

---

## 4. Cómo correrlo (en el otro PC)

1. `git pull` en `TESIS2027`.
2. Abrir `Simulación/Validacion_IC_1F.plecs` en PLECS y correr con los parámetros por defecto.
3. Abrir los tres scopes del nivel superior:
   - **Validacion (sim vs teo):** P_IC, P_h, V_PCC, ΔV, I_n (con I_h) y pérdidas. En cada eje van juntas la curva simulada y el escalón teórico.
   - **Lado DC (Thevenin MR):** V_dc simulada contra la teórica, P_dc contra P_ac, y Q_ac.
   - **Formas de onda:** v_PCC; i_ac contra i_ac*; i_h contra i_n. En 1F, i_n = −i_h por la convención de los amperímetros.
4. Cambiar `largo = 0.5` en *Simulation Parameters › Initialization* y repetir.
5. Anotar en una tabla el valor simulado de cada variable al final de cada tramo (t = 0,35 / 0,85 / 1,35 / 1,95 s) junto al teórico.

**Si PLECS reclama al abrir el archivo:**
- **No arreglar a mano el .plecs:** se corrige el generador y se vuelve a generar con `perl generar_IC_1F.pl` desde Git Bash, en esta carpeta.
- El verificador marca de nuevo el terminal 2 de los `PeriodicAverage` del IC. Es tu bloque original, que ya corría en el modelo 3F, así que debería funcionar igual.
- Los C-Script de medición usan la misma API que los del lazo rápido, que ya compilaron (`ParamRealData`, `DiscState`, `InputSignal`), más `sqrt` de `math.h`.

---

## 5. Qué falta después de esta validación

1. **Dos IC en la misma fase:** uno cerca y otro al final. Sirve para medir la subida de tensión con el mismo u_k (fenómeno 2) y la interacción entre PLL (fenómeno 7). Se arma desde este mismo generador.
2. **Volver al 3F** con un IC por fase, para medir el acople por el neutro (fenómeno 3) y el modo común de los tres PI (fenómeno 4).
3. **Cambiar el Thévenin por la MR completa** y comprobar que nada cambia mientras la BESS no sature.
4. **Acuerdo 3 del 9-dic:** el diagrama de bloques del lazo rápido (qué se mide, dónde se mide y sobre qué actúa). Esta simulación define dónde se mide: P_h en cabecera, y P_IC y V_PCC en bornes del IC.

---

## 6. Versión trifásica de 4 hilos (`Simulación/Alimentador_BT4H_IC_fase_a.plecs`)

Mismo IC y mismo Thévenin DC, pero ahora con el alimentador completo:
- S/E en estrella a tierra.
- R-L en cada fase y en el neutro (0,2 km).
- Cargas no gestionadas al final del alimentador: 3000 / 1500 / 800 W.
- El IC conectado entre la fase a y el neutro.

Se genera con `validacion_IC_1F/generar_BT4H_IC.pl`.

El cálculo fasorial de la sección 7 de Initialization resuelve el neutro lejano con Millman:

V_N = Σ Y_k E_k / (Σ Y_k + 1/Z_n), con Y_k = G_k / (1 + Z_l G_k).

El IC se suma a G_a como −P_IC/|V_an|².

**Ensayo:** 0 → 1850 W (P_a queda igual al promedio de las tres fases) → −3000 W → 5000 W.

**Valores esperados (`largo = 0.2`):**

| P_IC [W] | P_a | P_b | P_c [W] | V_an | V_bn | V_cn [V] | I_a | I_n [A] | V_n [V] | V_dc [V] |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 2982 | 1499 | 800 | 228,62 | 229,82 | 230,09 | 12,97 | 8,37 | 0,55 | 400,0 |
| 1850 | 1142 | 1496 | 800 | 229,64 | 229,46 | 229,94 | 4,97 | 2,62 | 0,17 | 396,3 |
| −3000 | 6001 | 1503 | 801 | 226,94 | 230,42 | 230,34 | 26,09 | 21,21 | 1,40 | 405,9 |
| 5000 | −1953 | 1492 | 799 | 231,36 | 228,85 | 229,70 | 8,49 | 13,70 | 0,90 | 389,6 |

**Qué muestra:**
- **Neutro:** el IC de una sola fase cambia I_n de 8,4 a 2,6 A cuando iguala P_a con el promedio. I_n no llega a cero, porque P_b ≠ P_c.
- **Acople por el neutro (fenómeno 3):** V_bn y V_cn cambian aunque el IC está en la fase a, porque cambia V_n.
- **MR al final del alimentador (`largo = 0.5`):** con −3000 W, V_n sube a 3,5 V y V_an baja a 222,4 V.

---

## 7. Máscaras de los subsistemas (actualizado 11-dic)

Cada subsistema del nivel superior tiene una máscara con un icono dibujado en Lua. Los nombres de los Port/Input/Output internos están **ocultos** (Show off). Si se dejan visibles, PLECS los escribe encima del icono: así aparecían "DCDC+", "LL", "NN" y los textos girados del control. En su lugar, el icono trae rótulos cortos (+, -, L, N, P*, v*, med).

- **Para ocultar a mano el rótulo de un puerto:** doble clic en el subsistema, seleccionar el Port/Input/Output y desmarcar *Format → Show name* (o Ctrl+Shift+N, según la versión).
- **Para editar un icono:** clic derecho en el subsistema → *Subsystem → Edit mask…* → pestaña *Icon* (lenguaje Lua).

`Consigna P_IC` es un subsistema nuevo. Representa lo que en la tesis entregan los niveles superiores (terciario + lazo rápido); aquí contiene el perfil fijo del ensayo y P* = -P_IC.

### IC
```lua
Icon:line({-45, 45, 45, -45, -45}, {-45, -45, 45, 45, -45})
Icon:line({-45, 45}, {45, -45})
Icon:line({-36, -12}, {-31, -31})
Icon:line({-36, -12}, {-24, -24})
Icon:line({8.0, 11.5, 15.0, 18.5, 22.0, 25.5, 29.0, 32.5, 36.0}, {30.0, 25.1, 23.0, 25.1, 30.0, 34.9, 37.0, 34.9, 30.0})
Icon:text(-88, 0, '+')
Icon:text(-88, 40, '-')
Icon:text(88, -40, 'L')
Icon:text(88, -10, 'N')
Icon:text(72, 20, 'P_IC')
Icon:text(-60, -58, 'v*')
Icon:text(0, -58, 'med')
```

### Primario IC (g-f)
```lua
Icon:text(0, -38, 'Nivel primario')
Icon:line({-65, -15, -15, -65, -65}, {-15, -15, 15, 15, -15})
Icon:text(-40, 0, 'PLL')
Icon:line({-15, 15}, {0, 0})
Icon:line({8, 15, 8}, {-5, 0, 5})
Icon:line({15, 65, 65, 15, 15}, {-15, -15, 15, 15, -15})
Icon:text(40, 0, 'PR')
Icon:text(-15, -54, 'P*')
Icon:text(-45, 54, 'v*')
Icon:text(15, 54, 'med')
```

### Consigna P_IC
```lua
Icon:line({-40, -40, 40}, {-20, 18, 18})
Icon:line({-40, -20, -20, 0, 0, 20, 20, 38}, {8, 8, -6, -6, 14, 14, -16, -16})
Icon:text(32, 6, 'P*')
```

### Micro-red a1
```lua
Icon:line({-42, -18}, {-4, -4})
Icon:line({-36, -24}, {4, 4})
Icon:line({-30, -30, -12}, {-4, -20, -20})
Icon:line({-12, -9, -3, 3, 9, 15, 18}, {-20, -26, -14, -26, -14, -26, -20})
Icon:line({18, 60}, {-20, -20})
Icon:line({-30, -30, 60}, {4, 20, 20})
Icon:line({40, 40}, {-20, -4})
Icon:line({32, 48}, {-4, -4})
Icon:line({32, 48}, {4, 4})
Icon:line({40, 40}, {4, 20})
Icon:text(-30, 32, 'V_th')
Icon:text(3, -6, 'R_th')
```

### Mediciones
```lua
Icon:text(0, 0, 'RMS y P (1 ciclo)')
```

### Senales scopes
```lua
Icon:text(0, 0, 'tags -> scopes')
```


---

## 8. Esquema ordenado como la red de la reunión del 9-dic (actualizado 11-dic)

**Disposición.** Sigue la lámina «Qué ocurre en la red cuando todas comparten λ_a»:
- S/E a la izquierda.
- Conductores a, b, c y n en horizontal.
- Medición en cabecera (i_a, i_b, i_c, i_n).
- **Tramo 1** (`largo_1`), luego el punto **cerca**, luego el **Tramo 2** (`largo_2`).
- Al final, la unidad **IC 1 + MR 1** conectada desde arriba y las cargas no gestionadas en escalera.

**Sentido de los elementos.** Es el mismo que se usa en los modelos dibujados a mano:

| Elemento | Orientación | Qué significa |
|---|---|---|
| R y L de cada tramo, amperímetros de fase | `Direction left` | terminal 1 hacia la S/E; corriente positiva de la S/E hacia la carga |
| Amperímetro del neutro | hacia la S/E | mide el retorno: i_n = i_a + i_b + i_c |
| Fuentes de la S/E, fuente V_th, C_bus | `down` + `Flipped` | «+» arriba |
| Voltímetros | — | «+» en la fase, «−» en el neutro |
| Cargas | — | terminal 1 en la fase |

**Unidad copiable «IC 1 + MR 1».** Contiene el IC, el control (nivel primario), la Micro-red (Thévenin), P* = −P_IC y un scope propio.
- **Bornes:**
  - `P_IC*`, arriba: consigna, con P_IC > 0 = entrega.
  - `L` y `N`, abajo.
  - `med`, a la derecha: [P_IC, Q_ac, V_dc, P_DC].
- **Etiquetas internas:** todas locales (Visibility 1), así que al copiar la unidad no se repiten etiquetas globales.
- **Cambio en el IC:** solo se le agregó la salida 8, con [P_ac, Q_ac, V_dc, P_dc] tomadas de sus propias etiquetas.

**Para agregar un segundo IC:**
1. Seleccionar «IC 1 + MR 1» y «Consigna P_IC 1». Copiar y pegar.
2. Conectar `L` al conductor de la fase deseada y `N` al neutro, en el punto cerca o al final.
3. En la consigna copiada (doble clic en *Perfil P_IC(t)*), cambiar `P_IC1` por `P_IC2`. P_IC2 está definido en Initialization, por defecto en cero.
4. La salida `med` de la copia puede quedar sin conectar, o llevarse a un Goto con otra etiqueta global (por ejemplo `IC2_med`).

**Ojo:** el cálculo fasorial de Initialization vale solo para el caso base, con el IC 1 solo, al final. Con copias conectadas, las curvas «calculada» dejan de aplicar.
