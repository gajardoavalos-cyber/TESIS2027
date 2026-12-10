# Minuta de la reunión del miércoles 9-dic-2026, y estado al 10-dic

## 1. Correo enviado (Felipe → Prof. Espina, 9-dic 18:20)

> Estimado Profesor Enrique,
>
> Junto con saludarle, le hago envío de la presentación adjunta, así como de la síntesis de los acuerdos y notas tomadas en nuestra reunión de hoy:
>
> 1. **Índice del proyecto:** Rehacer el índice del proyecto de tesis, simplificando los capítulos y dejando un máximo de 6 a 7 capítulos, según lo revisado.
> 2. **Simulación del alimentador de cuatro hilos:** Validar la simulación del alimentador con 1 IC conectado entre fase y neutro, incorporando un control de corriente o incorporar su equivalente de Thévenin que permita validar las variables mostradas en el circuito equivalente de la micro-red.
> 3. **Control del lazo rápido:** Diseñar el esquema de bloques para el control del lazo rápido, especificando qué se mide, dónde se mide y sobre qué variables actúa.

**Respuesta de Espina (9-dic 22:39):** "Todo ok, saludos".

**Presentación adjunta:** `Presentación_Profesor_Enrique_16_de_Diciembre.pdf`, 21 láminas. La portada dice "16 de diciembre" pero se presentó el 9-dic. Responde los acuerdos del 2-dic.

## 2. Qué quedó validado y qué no

| Tema | Estado | De dónde sale |
|---|---|---|
| Los 3 acuerdos del 9-dic | **confirmados** como tareas | "Todo ok" de Espina |
| Índice de 9 capítulos (lámina 15) | **no aceptado tal cual**: se pide bajarlo a 6–7 | acuerdo 1 |
| Notación simple: 18 → 11 símbolos (P_φ, P_IC,k, P^±_IC,k, w_k, u_k, λ_φ) | se presentó; no hubo objeción en la minuta | láminas 3, 4 y 9 |
| Potencia firme = capacidad libre del IC, P^±_IC,k = S_IC,k ∓ P^0_IC,k; BESS y energía al terciario (supuesto T1) | se presentó; no hubo objeción en la minuta | láminas 6 y 16 |
| Reparto por igual costo marginal, w_k u_k = λ_φ | se presentó; no hubo objeción en la minuta | láminas 7 y 8 |
| Límites físicos del λ único (7 fenómenos) | se presentó; **la gravedad es inferida, no medida** | láminas 11 a 14 |
| Decisión 3: tensión (volt-watt en P^+_IC,k) y decisión 4: modo común (Σ ΔP_φ = 0 o libre) | **abiertas** | lámina 16 |
| Simulación con el lazo rápido (acuerdo del 25-nov) | el modelo 3F corre (27-nov); falta validarlo por partes | acuerdo 2 |

"No hubo objeción en la minuta" **no equivale a validado**. Conviene preguntarlo explícitamente el 16-dic, con la lámina 16 de decisiones.

## 3. Tareas para la reunión del miércoles 16-dic (17:00, E2Tech)

### 3.1 Simulación de 1 IC fase-neutro (acuerdo 2): prioridad
- [x] Modelo `Simulación/Validacion_IC_1F.plecs`: S/E → alimentador R-L (fase y neutro) → PCC con carga + IC. El IC es el original (PLL + PR) y la MR del lado DC es su equivalente de Thévenin. Trae los valores teóricos con fasores para comparar.
- [x] Propuesta y valores esperados: `Simulación/validacion_IC_1F/PROPUESTA.md`.
- [ ] Abrirlo en PLECS y correrlo con `largo = 0.2` y `0.5`.
- [ ] Tabla de valores simulados contra teóricos y capturas de los tres scopes.
- [ ] Una o dos láminas: el circuito equivalente, la tabla y el rizado de 100 Hz en V_dc.

### 3.2 Índice de 6–7 capítulos (acuerdo 1)
Propuesta para discutir; fusiona capítulos de la versión de 9:

1. Introducción (motivación, problema, hipótesis, objetivos, aportes, alcance)
2. Estado del arte
3. Sistema en estudio y modelo (red 3F-4H, IC monofásicos, MR DC, métricas)
4. Control jerárquico y lazo rápido (los antiguos capítulos 4 y 5)
5. Límites físicos del reparto (el antiguo 6, el aporte nuevo)
6. Validación en PLECS y discusión (los antiguos 7 y 8)
7. Conclusiones y trabajo futuro

Anexos: KKT y cálculo de λ_φ; pérdidas, tensión y neutro; parámetros del modelo.

### 3.3 Esquema de bloques del lazo rápido (acuerdo 3)
- [ ] Un diagrama que diga, para cada bloque:
  - **qué se mide:** P_φ, con v_h·i_h en cabecera, y P^0_IC,k, S_IC,k informados por cada IC;
  - **dónde se mide:** cabecera de la S/E y bornes AC de cada IC;
  - **sobre qué actúa:** P^ref_IC,k = P^0_IC,k + ΔP_IC,k en el primario del IC (grid-following, Q = 0).
- [ ] Indicar los tiempos de muestreo: el lazo a ~1 s (Ts_lr), el PR del IC a 15 kHz y la medición a un ciclo de 50 Hz.
- [ ] Basarse en la lámina 5 (niveles) y en `Red_3F_MR_por_fase.plecs › Lazo rapido`.

## 4. Archivos de esta semana

| Archivo | Qué es |
|---|---|
| `Simulación/Validacion_IC_1F.plecs` | modelo 1F, generado (no editar a mano el dibujo) |
| `Simulación/validacion_IC_1F/generar_IC_1F.pl` | generador (Perl, usa `red_3F/plecs_io.pm`) |
| `Simulación/validacion_IC_1F/PROPUESTA.md` | propuesta, ecuaciones, ensayo y valores esperados |
| `Presentación_Profesor_Enrique_16_de_Diciembre.pdf` | láminas presentadas el 9-dic; solo en la carpeta local, no en el repo |

## 5. Registro de la simulación (10-dic)

### Modelo vigente
`Simulación/Alimentador_BT4H_IC_fase_a.plecs`. Contiene:
- S/E en estrella a tierra.
- R-L por fase y en el neutro (0,2 km).
- Cargas no gestionadas de 3000 / 1500 / 800 W.
- El IC entre la fase a y el neutro, con PLL + PR.
- La Micro-red como equivalente de Thévenin del lado DC.

Se genera con `Simulación/validacion_IC_1F/generar_BT4H_IC.pl`. Los valores esperados están en `PROPUESTA.md`, secciones 6 y 7.

### Historial
| Commit | Qué pasó |
|---|---|
| `b33770e` | Primera versión del modelo de 4 hilos. |
| `f4720df` | Corrige el error al iniciar: *"Initialization commands … cannot be evaluated: Complex numbers are not supported"*. |

**Causa del error:** el cálculo fasorial de Initialization usaba `sqrt(-1)`, `exp` y `conj`, y PLECS no acepta números complejos en Initialization.

**Corrección:** se reescribió con partes real e imaginaria por separado. Las fórmulas siguen siendo las de Millman:
- V_N = Σ Y_k E_k / (Σ Y_k + 1/Z_n), con Y_k = G_k / (1 + Z_l G_k);
- I_k = Y_k (E_k − V_N);
- V_kn = E_k − V_N − Z_l I_k.

Con P_IC = 0 / 1850 / −3000 / 5000 W, las nuevas fórmulas dan los mismos valores que la versión con complejos: I_n = 8,37 / 2,62 / 21,21 / 13,70 A.

En la misma versión cambió el dibujo:
- se quitaron los recuadros de color, que tapaban las conexiones;
- la Micro-red (V_th, R_th, C_bus) quedó encapsulada en el subsistema "Micro-red a1";
- hay máscaras con icono en Lua:
  - **IC:** símbolo del inversor, cuadro con diagonal, "=" y "~";
  - **Micro-red:** batería detrás de R_th y condensador del bus;
  - **control del IC:** texto "PLL + PR 50 Hz".

### Pendiente de comprobar en PLECS
- [ ] Que Initialization corra sin errores.
- [ ] Que los iconos de las máscaras se vean. Si no, el código Lua para pegarlo a mano está en `PROPUESTA.md` §7: clic derecho → *Subsystem → Edit mask… → Icon*.
- [ ] Que los scopes "Simulado vs calculado" coincidan con la tabla de `PROPUESTA.md` §6.
- [ ] Repetir con `largo = 0.5`.

**Regla de trabajo:** si PLECS da un error, no se corrige el `.plecs` a mano. Se corrige el generador, se vuelve a generar el archivo y se sube.
