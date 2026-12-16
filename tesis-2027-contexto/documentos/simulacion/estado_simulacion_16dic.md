# Estado de la simulación al 16-dic-2026

## 1. Modelos en `Simulación/`

| Modelo | Qué es | Estado |
|---|---|---|
| `MicroRed_DC_Validacion.plecs` | MR DC (FV, BESS, EV, carga) con primario droop y secundario | Validado por Espina (16-nov) |
| `MicroRed_ACDC_IC.plecs` | MR + IC monofásico (modelo promedio, SOGI-PLL, PR 50 Hz) | Plantilla del IC |
| `Red_3F_MR_por_fase.plecs`, `Red_3F_2MR_por_fase.plecs` | Red 3F-4H con 1 y 2 MR por fase y lazo rápido (opción C) | Corre (27-nov). Tiene diferencias con el diagrama de bloques acordado (ver §3) |
| `Validacion_IC_1F.plecs` | 1 IC fase-neutro, MR como Thévenin DC | Generado el 10-dic. Sin correr |
| **`Alimentador_BT4H_IC_fase_a.plecs`** | **Alimentador BT de 4 hilos con unidades "IC k + MR k"** (acuerdo 2 del 9-dic) | **Modelo de trabajo actual** |

## 2. Alimentador de 4 hilos (modelo de trabajo)

- **Red:** conductores a, b, c, n, con dos tramos (`largo_1`, `largo_2`) y un punto "cerca". Cargas sin gestión: Carga a/b/c = 3000/1500/800 W, entre el final de cada fase y el neutro.
- **Unidad copiable "IC k + MR k":** IC (PLL + PR) + control + MR como Thévenin DC + scope propio. Sus tags internos tienen alcance *Schematic* (2), así que se puede copiar y pegar.
- **Unidades conectadas:**
  - IC 1 + MR 1 en la fase a. Consigna P_IC1: 0 → 1850 W (0,4 s) → −3000 W (0,9 s) → 5000 W (1,4 s).
  - IC 2 + MR 2 en la fase b, punto "cerca". Consigna P_IC2: 0 → +1 kW (0,9 s) → −1 kW (1,4 s).
- **Ranuras de scope "IC 2" a "IC 7":** cada una muestra P_ref, P_ac y V_dc. Las ranuras 3 a 7 tienen Constant 0 como relleno.
- **Valores teóricos:** se calculan en la inicialización por fasores (Millman), con partes real e imaginaria separadas, porque PLECS no acepta números complejos.

### Cómo agregar el IC k (k = 3…7)
1. Copiar "IC 2 + MR 2" y pegarlo en la fase y el punto deseados.
2. En su consigna, cambiar `P_IC2` por `P_ICk`, y definir el perfil `P_ICk` en la inicialización.
3. Borrar las dos Constant de relleno de la ranura k y conectar la salida `med` de la unidad al Goto `ICk_med` y la consigna al Goto `Prefk`. No copiar los Goto.

### Errores corregidos (15-dic)
| Error en PLECS | Causa | Corrección |
|---|---|---|
| "Goto blocks have the same tag 'icp_idc' … scope 'Global'" (22 errores) al copiar la unidad | En PLECS 5, Visibility 1 = Global, no local | Alcance 2 (Schematic). `corregir_scope.pl` parchó 116 bloques |
| P_a = −P_IC | La copia borró las cargas sin gestión | `ordenar_unidades_IC.pl` restituye Carga a/b/c |
| "valid index 1..1" en u[3] | From global sin Goto pareado, y ranuras vacías | Todos los From/Goto de ranura con alcance 3, y relleno con Constant |

Verificado en el archivo (16-dic): cada From tiene su Goto con el mismo tag y alcance. **Falta correrlo en PLECS** después de la corrección v3 de las ranuras.

### Estado del modelo con varios IC (16-dic, 14:41)
Felipe agregó dos unidades más, y el archivo quedó con 4. Hay tres detalles por corregir:
- las unidades 3 y 4 se llaman "IC 2 + MR 3" e "IC 2 + MR 4" (deberían ser "IC 3 + MR 3" e "IC 4 + MR 4");
- las dos usan la consigna `P_IC3`, así que el perfil `P_IC4` (−2000 W, fase c) no se aplica;
- `P_IC5` a `P_IC7` quedaron comentadas en la inicialización.

## 2bis. Alimentador con 1 IC (`Alimentador_BT4H_IC_fase_1.plecs`), corrido el 16-dic

Es el mismo alimentador con una sola unidad, "IC 1 + MR 1", en la fase a, y los scopes Cabecera, Tensiones al final, Corrientes, Simulado vs calculado e IC 1 (fase a).

**Resultado:** la simulación coincide con el cálculo fasorial (Millman + Thévenin).

| P_IC [W] | P_a [W] | I_a [A] | I_n [A] | V_n [V] | V_dc medio [V] | Rizado de V_dc (100 Hz) |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 2982 | 13,0 | 8,4 | 0,55 | 400,0 | — |
| 1850 | 1142 | 5,0 | 2,6 | 0,17 | 396,3 | ±1,5 V |
| −3000 | 6001 | 26,1 | 21,2 | 1,40 | 405,9 | ±2,3 V |
| 5000 | −1953 | 8,5 | 13,7 | 0,90 | 389,6 | ±3,9 V |

**Cómo leer los scopes:**
- **P_IC medida va 20 ms detrás de la consigna.** Es la medición, un promedio de 1 ciclo que se actualiza una vez por ciclo; el IC no es lento. Las rampas de 20 ms en los valores RMS y en las potencias son la ventana de 1 ciclo que se va llenando.
- **Con 1850 W, P_a queda en 1142 W**, igual al promedio de las tres fases. I_n no llega a cero porque P_b ≠ P_c.
- **P_DC oscila entre 0 y 2P** porque es la potencia instantánea monofásica, p(t) = P(1 − cos 2ωt).
- **El rizado de V_dc es físico:** la corriente de 100 Hz, de amplitud P/V_dc, pasa por R_th ∥ C_bus, que vale 0,31 Ω a 100 Hz. A 5 kW eso da ±3,9 V.
- **Q_ac ≈ 0 en régimen** (< 25 var). Los picos aparecen solo en los escalones: el PLL se reacomoda, y la medición por retardo T/4 no es válida durante ese ciclo.

**Qué falta en este modelo, comparado con las láminas:**
- el lazo rápido (aquí la consigna es un perfil fijo);
- el secundario de la MR;
- los DER por separado (la MR es su Thévenin).

El primario del IC sí coincide bloque a bloque con la lámina 11. El P_DC del scope es instantáneo; conviene agregar su promedio de 1 ciclo.

## 3. Pendientes

1. **Correr el alimentador en PLECS.** Revisar que P_ac siga a P_ref en ambas unidades, y que V_dc e I_n coincidan con los valores teóricos.
2. **Llevar las correcciones al generador.** Hoy `ordenar_unidades_IC.pl` solo parcha el archivo; `generar_BT4H_IC.pl` aún no crea la segunda unidad ni las ranuras.
3. **Escalar a N_φ IC por fase** (tentativo: N_a = 4, N_b = 6, N_c = 8) y agregar el lazo rápido sobre el alimentador.
4. **Alinear `Red_3F` con el diagrama de bloques acordado** (lámina 17 del 16-dic):
   - la "Envolvente F_k" calcula min(Π, W/Θ); debe ser P± = S ∓ P0;
   - la consigna del IC incluye P_resp (respaldo por SoC);
   - usa 1+β_k en lugar de w_k;
   - el signo del bloque IC es +importa;
   - con Ts_lr = 1 ms y Ki = 5 el lazo es inestable a ~1 s; usar Ki ≤ 1,5.

## 4. Scripts (`Simulación/validacion_IC_1F/`)

| Script | Uso |
|---|---|
| `generar_IC_1F.pl` | Genera `Validacion_IC_1F.plecs` |
| `generar_BT4H_IC.pl` | Genera el alimentador de 4 hilos (con 1 unidad) |
| `corregir_scope.pl` | Cambia el alcance de Goto/From de 1 a 2 en un .plecs existente |
| `ordenar_unidades_IC.pl` | Restituye las cargas, renombra la copia como "IC 2 + MR 2" y agrega las ranuras de scope. Siempre parte del respaldo `_respaldo/..._antes_cargas_20261215_1519.plecs` |

Se ejecutan con `perl` desde Git Bash.
