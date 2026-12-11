# El margen de potencia de la fase, $R^{\varepsilon}_\phi$: de dónde sale y cómo se calcula

Documento de estudio para la reunión del 23-nov-2026. Explica **una sola variable**: el margen de potencia de la fase. Se recorre el camino completo, desde la medición en la cabecera hasta el número que entra al LP y al PI, y se hace un ejemplo con números en cada paso.

**Advertencia.** Los datos numéricos son **ilustrativos** (inventados para enseñar), no son mediciones.

Documentos relacionados:
- `documento_formulacion_terciario_lazo_rapido.md` §7: la versión formal.
- `explicacion_pedagogica_margen_error.md`: la visión general.

---

## 0. La respuesta corta (para tenerla en la cabeza)

```math
\boxed{R^{\varepsilon\uparrow}_\phi = q_{1-\varepsilon}(\xi_\phi) + m}
\qquad
\boxed{R^{\varepsilon\downarrow}_\phi = -\,q_{\varepsilon}(\xi_\phi) + m}
```

En palabras: **"cuánto se equivoca el pronóstico del desbalance de la fase en el 99 % de los casos, más lo que el promedio de 15 min no alcanza a ver"**.

Para llegar a ese número hacen falta seis pasos, cada uno con su fuente de datos:

```
 Medición en cabecera P_h,φ  ─┐
 Potencia informada por IC S_φ ─┴─► (1) Desbalance real D_φ
                                          │
 Historia de D_φ ─────────────────► (2) Pronóstico D̂_φ
                                          │
                                    (3) Error ξ_φ = D_φ − D̂_φ   (uno por tramo de 15 min)
                                          │
                                    (4) Se agrupan los errores por hora del día
                                          │
 Riesgo aceptado ε (lo eliges tú) ─► (5) Cuantil q₁₋ε  → cubre la sorpresa de 15 min
                                          │
 Datos a 1 min ───────────────────► (6) m             → cubre lo que el promedio no ve
                                          │
                                    R_φ = q + m   ──► se reparte r_k = α_k·R_φ
                                                  ──► banda del PI: b_φ ± R_φ
```

**Todo esto se calcula fuera del LP**, antes de resolverlo. Para el LP, $R_\phi$ es un **dato**, y por eso el problema sigue siendo lineal.

---

## 1. Qué representa $R_\phi$ físicamente

Antes de calcularlo, conviene saber qué es.

El lazo rápido de la fase φ pide a sus IC una corrección $\Delta P_\phi$ (en kW). El terciario ya sabe que una parte de esa corrección es **previsible**: $b_\phi$, por ejemplo los 1,5 kW de la tarde. Esa parte la planifica como energía (ŷ_k).

Lo que **no** sabe es cuánto se desviará la realidad de lo previsto. $R_\phi$ es **cuántos kW extra deben estar listos los IC de la fase, por sobre lo previsto, para responder a esa sorpresa**.

```
ΔP_φ  ∈  [ b_φ − R↓_φ ,  b_φ + R↑_φ ]
          └── lo previsto ──┘ └── holgura para la sorpresa
```

- Si $R_\phi$ es **muy chico**, el PI se satura con cualquier sorpresa y el desbalance pasa a la red.
- Si es **muy grande**, se inmoviliza potencia (y SoC) de las baterías que casi nunca se usa, y el terciario compra más caro.

La pregunta de diseño es **"¿cuán grande?"**, y la respuesta sale de los datos.

---

## 2. Paso 1: medir el desbalance real $D_\phi$ (sin medir a los clientes)

**Problema.** Los clientes monofásicos sin gestión no tienen medición en tiempo real. ¿Cómo se sabe cuánto desbalance producen?

**Solución.** Se usan dos cosas que sí se conocen:
- $P_{h,\phi}$: potencia de la fase φ medida **en la cabecera**. Convención: positiva si el alimentador importa desde la S/E.
- $S_\phi=\sum_{k\in\mathcal N_\phi}P_{\mathrm{IC},k}$: lo que inyectan los IC de la fase, que cada IC **informa**. Convención: positiva si va del lado DC al lado AC.

La cabecera ve la demanda de los clientes **menos** lo que inyectan los IC:

```math
P_{h,\phi}=L_\phi-S_\phi \quad\Longrightarrow\quad L_\phi=P_{h,\phi}+S_\phi
```

$L_\phi$ es la demanda **no gestionada** de la fase. El desbalance es cuánto se aleja esa demanda del promedio de las tres fases:

```math
\bar L=\tfrac13(L_a+L_b+L_c),\qquad D_\phi=L_\phi-\bar L
```

**Ejemplo** (promedio de 15 min, tramo 19:00–19:15, un día cualquiera):

| Fase | $P_{h,\phi}$ medido [kW] | $S_\phi$ informado [kW] | $L_\phi=P_h+S$ [kW] | $D_\phi=L_\phi-\bar L$ [kW] |
|---|---|---|---|---|
| a | 5,8 | 1,2 | 7,0 | **+1,9** |
| b | 4,1 | 0,3 | 4,4 | −0,7 |
| c | 3,9 | 0,0 | 3,9 | −1,2 |
| | | | $\bar L=15{,}3/3=5{,}1$ | suma = 0 ✓ |

**Comprobación que siempre se cumple:** $\sum_\phi D_\phi=0$. Si una fase está sobre el promedio, otra está bajo. Por eso basta con modelar dos fases.

> **Cómo explicarlo.** "No necesito medir a los clientes. La cabecera me da $P_h$ y los IC me informan lo que inyectan. La suma de las dos cosas es la demanda no gestionada, y su diferencia con el promedio de las tres fases es el desbalance."

---

## 3. Paso 2: el pronóstico $\hat D_\phi$

El terciario planifica hacia adelante, así que necesita **adivinar** $D_\phi$. El profesor pidió un pronóstico simple. El estándar de comparación en alimentadores BT es el **naive estacional**: "a esta hora, el desbalance será el promedio de lo que fue a esta misma hora en los últimos $n$ días".

```math
\hat D_\phi(t)=\frac1n\sum_{d=1}^{n}D_\phi(t-96\,d)
```

El 96 sale de los tramos de 15 min que tiene un día: retroceder 96 tramos es "el mismo tramo, el día anterior".

**Ejemplo.** $D_a$ en el tramo de las 19:00 durante los últimos 5 días hábiles: 1,4 · 1,7 · 1,3 · 1,6 · 1,5 kW.

```math
\hat D_a(19{:}00)=\frac{1{,}4+1{,}7+1{,}3+1{,}6+1{,}5}{5}=1{,}5\ \text{kW}
```

**Ventaja que conviene saber.** El naive estacional usa solo días anteriores, así que **se equivoca igual** pronosticando el próximo tramo o el de dentro de 8 horas. Por eso $\sigma_\phi$ no depende de la anticipación. Si después se agrega una corrección con la última medición, el error del tramo siguiente baja, pero el de los tramos lejanos no. Entonces habría que calcular $\sigma$ según la anticipación.

---

## 4. Paso 3: el error $\xi_\phi$, uno por tramo

```math
\xi_\phi(t)=D_\phi(t)-\hat D_\phi(t)
```

En el ejemplo del Paso 1: $\xi_a(19{:}00)=1{,}9-1{,}5=+0{,}4$ kW. La fase a quedó **0,4 kW más cargada** de lo previsto, y esos 0,4 kW los tiene que poner el lazo rápido sin que el terciario los haya planificado.

Si se repite esto **todos los días** de la historia, para cada tramo, se obtiene una colección de errores. **Esa colección es la materia prima del margen.**

---

## 5. Paso 4: agrupar por hora del día

**Por qué agrupar.** El pronóstico no se equivoca igual a las 4 de la mañana (todo el mundo duerme y el error es casi cero) que a las 19 h (gente llegando, cocinando, duchándose). Un solo $\sigma$ para todo el día sería demasiado grande en la madrugada y demasiado chico en la tarde.

Por eso se calcula un margen **por hora del día** $h$: $R_\phi(h)$. El terciario usa, para cada tramo del horizonte, el margen de la hora que corresponde.

**Ejemplo.** Errores $\xi_a$ del tramo de las 19:00, en 20 días hábiles [kW]:

```
 0,4  −0,3   0,1   0,6  −0,5   0,2  −0,1   0,9  −0,4   0,0
 0,3  −0,2   1,3  −0,6   0,1  −0,3   0,5  −0,4   0,2  −0,2
```

**Media (¿el pronóstico está sesgado?).**

```math
\mu=\frac{\sum\xi}{N}=\frac{1{,}6}{20}=0{,}08\ \text{kW}
```

**Desviación estándar (¿cuánto se equivoca típicamente?).**

```math
\sigma=\sqrt{\frac{\sum(\xi-\mu)^2}{N-1}}=\sqrt{\frac{4{,}532}{19}}=\sqrt{0{,}2385}=0{,}49\ \text{kW}
```

Para calcular la suma a mano conviene usar $\sum(\xi-\mu)^2=\sum\xi^2-N\mu^2=4{,}66-20\cdot0{,}08^2=4{,}532$.

**¿Hay que corregir el sesgo?** Para saberlo se compara $\mu$ con su propia incertidumbre, $\sigma/\sqrt N=0{,}49/4{,}47=0{,}11$ kW. Como $0{,}08<0{,}11$, **el sesgo no es significativo** y se deja el pronóstico como está.

Si $\mu$ fuera claramente distinto de cero (por ejemplo 0,4 kW todos los días), **se corrige el pronóstico** sumándole $\mu$. **No se agranda el margen:** un error sistemático es previsible, y lo previsible va a ŷ_k (energía), no a la reserva.

**Ojo con la cantidad de datos.** En la práctica no se usan solo los 20 errores de un tramo, sino los **4 tramos de la hora** durante muchos días (60 días × 4 = 240 errores). Así se tienen datos suficientes para el Paso 5.

---

## 6. Paso 5: el corazón, el cuantil $q_{1-\varepsilon}$

### 6.1 La pregunta que se hace

"¿Qué tamaño debe tener el margen para que la sorpresa **quepa** en él casi siempre?"

"Casi siempre" se precisa con un número, **ε = riesgo aceptado**, que es la fracción de tramos en que se acepta que el margen no alcance. Escrito formalmente:

```math
\Pr\big[\,\xi_\phi\le R^{\uparrow}_\phi-m\,\big]\ \ge\ 1-\varepsilon
```

Esto es una **restricción probabilística**. El LP no puede manejar probabilidades, pero esta en particular se convierte en un número fijo: **el cuantil**.

### 6.2 Qué es un cuantil, sin fórmulas

**El cuantil $q_{1-\varepsilon}$** es el valor del error que **solo se supera una fracción ε de las veces**.

Para encontrarlo, se ordenan los errores de menor a mayor:

```
posición:  1     2     3     4     5     6     7     8     9    10
error:   −0,6  −0,5  −0,4  −0,4  −0,3  −0,3  −0,2  −0,2  −0,1   0,0

posición: 11    12    13    14    15    16    17    18    19    20
error:    0,1   0,1   0,2   0,2   0,3   0,4   0,5   0,6   0,9   1,3
```

Con ε = 5 % y N = 20, el 5 % de 20 es **1 dato**. Se busca el valor que deja **un solo dato por encima**: es la posición 19.

```math
q_{0{,}95}=0{,}9\ \text{kW}\qquad(\text{solo }1{,}3\text{ lo supera})
```

**Hacia abajo** se hace lo mismo desde el otro extremo. Se deja un solo dato por debajo, así que es la posición 2:

```math
q_{0{,}05}=-0{,}5\ \text{kW}
```

**Resultado: el margen no es simétrico.** Hacia arriba hacen falta 0,9 kW y hacia abajo 0,5 kW. Tiene sentido físico: los picos de carga (ducha, hervidor, horno) son más grandes que las caídas. Por eso se calculan $R^\uparrow$ y $R^\downarrow$ **por separado**.

### 6.3 La versión gaussiana y de dónde sale $z\sigma$

Si se supone que el error tiene forma de campana (gaussiana), el cuantil no hace falta buscarlo en los datos: se calcula con $\mu$ y $\sigma$.

```math
q_{1-\varepsilon}=\mu+z\,\sigma,\qquad z=\Phi^{-1}(1-\varepsilon)
```

$z$ dice **"cuántas desviaciones estándar hay que alejarse de la media para dejar afuera una fracción ε"**. Se lee en la tabla de la normal:

| ε (riesgo) | 1 − ε (cobertura) | z |
|---|---|---|
| 10 % | 90 % | 1,282 |
| 5 % | 95 % | 1,645 |
| 1 % | 99 % | 2,326 |
| 0,1 % | 99,9 % | 3,090 |

Esa es la fórmula $z\sigma_\phi+m$ de las láminas del 16-nov. **No es otra idea: es el cuantil cuando se supone forma gaussiana.**

**Comparación con los datos del ejemplo (ε = 5 %):**

| | Hacia arriba | Hacia abajo |
|---|---|---|
| Empírico | 0,9 | 0,5 |
| Gaussiano | $0{,}08+1{,}645\cdot0{,}49=0{,}88$ | $\lvert0{,}08-1{,}645\cdot0{,}49\rvert=0{,}72$ |

Hacia arriba coinciden. **Hacia abajo, la gaussiana guarda de más** (0,72 en vez de 0,5), porque supone una simetría que los datos no tienen. Esa es la razón para proponer el cuantil empírico.

### 6.4 Por qué 99 % (ε = 1 %) y qué implica

**Precedente.** El reglamento europeo de operación (SOGL, Reg. UE 2017/1485, art. 157) dimensiona la reserva de restauración de frecuencia (FRR) para cubrir los desbalances históricos **el 99 % del tiempo**, por separado hacia arriba y hacia abajo. Es la misma operación de este paso, a escala de un sistema completo.

> Verificar la redacción exacta del artículo antes de citarlo en un documento formal.

**Qué significa en la práctica:**
- ε se aplica por tramo y un día tiene 96 tramos, así que el margen se supera en **≈ 1 tramo al día**.
- Cuando se supera, el PI se satura en el borde de la banda y el exceso de desbalance pasa a la red sin corregir durante ese tramo.
- **No es una falla:** no se toca batería no apartada y no se pone en riesgo nada. Solo se pierde calidad de balance un rato.
- Por eso un 99 % es razonable. **ε se elige según lo grave que es no cumplir**, y aquí no es grave.

**Cuidado con los datos.** Para el 99 % empírico, el 1 % de N tiene que ser al menos unos pocos datos. Con N = 20 es imposible, porque el 1 % de 20 es 0,2 datos. Con N = 240 (60 días × 4 tramos) quedan 2 o 3 datos por encima, lo que es justo pero frágil. Hay tres salidas razonables:
1. usar más historia;
2. agrupar horas vecinas con comportamiento parecido;
3. usar la gaussiana y verificarla contra el empírico (o al revés).

**En el ejemplo (99 %, gaussiano, porque 20 datos no alcanzan):**

```math
q_{0{,}99}=0{,}08+2{,}326\cdot0{,}49=0{,}08+1{,}14=1{,}22\ \text{kW}
\qquad
q_{0{,}01}=0{,}08-1{,}14=-1{,}06\ \text{kW}
```

---

## 7. Paso 6: el término $m$ (lo que el promedio de 15 min no ve)

**El problema.** Todo lo anterior se calculó con **promedios de 15 min**. El lazo rápido, en cambio, actúa **cada segundo** y tiene que seguir las variaciones **dentro** del tramo.

**Ejemplo.** Desbalance de la fase a minuto a minuto en el tramo de las 19:00, cuyo promedio es 1,9 kW:

```
min:   1    2    3    4    5    6    7    8    9   10   11   12   13   14   15
D_a:  2,0  1,8  2,1  1,9  1,7  1,9  2,0  1,8  1,9  2,1  1,8  1,9  2,0  1,8  1,8
dev: +0,1 −0,1 +0,2  0,0 −0,2  0,0 +0,1 −0,1  0,0 +0,2 −0,1  0,0 +0,1 −0,1 −0,1
```

El promedio dice 1,9, pero en el minuto 3 el PI tiene que dar **0,2 kW más**. Esa desviación no aparece en $\xi$, porque $\xi$ es de promedios.

**Cómo se calcula $m$.** Se toman todos los tramos de la historia, se calcula la desviación $|D^{1\,\text{min}}_\phi-\bar D^{15\,\text{min}}_\phi|$ en cada minuto y se toma su cuantil al mismo nivel (99 %):

```math
m_\phi=q_{1-\varepsilon}\Big(\big|D^{1\,\mathrm{min}}_\phi-\bar D^{15\,\mathrm{min}}_\phi\big|\Big)
```

A eso se le suma una holgura pequeña por el error de medida y el error de seguimiento del PI. En el ejemplo se supone $m=0{,}2$ kW.

**Nota (mejora respecto del documento del 19-nov).** El documento principal escribe $m$ con $P_{h,\phi}$ en vez de $D_\phi$. Es más correcto usar $D_\phi$:
- el lazo corrige $e_\phi$, que depende del **desbalance**;
- una variación que sube las tres fases a la vez se cancela en $e_\phi$ y el PI no tiene que seguirla.

Usar $P_{h,\phi}$ es más conservador (da un $m$ más grande). Conviene unificarlo.

**Por qué $m$ se suma aparte y no se mete en $\sigma$:**
- miden cosas distintas en escalas de tiempo distintas: el error del pronóstico entre tramos y la oscilación dentro del tramo;
- en energía, $m$ **no se acumula** (oscila alrededor del promedio), mientras que $\xi$ sí. Tenerlos separados permite tratarlos distinto en la restricción (c).

**Verdad cruda.** Sumar dos cuantiles al 99 % es conservador: es poco probable que el peor error del pronóstico y la peor oscilación ocurran juntos. Es una simplificación a favor de la seguridad, y se puede afinar después.

---

## 8. Juntar todo: el número final

```math
R^{\uparrow}_a=q_{0{,}99}+m=1{,}22+0{,}20=\mathbf{1{,}42\ kW}
\qquad
R^{\downarrow}_a=-q_{0{,}01}+m=1{,}06+0{,}20=\mathbf{1{,}26\ kW}
```

(Con el empírico al 95 % habría sido 1,1 kW hacia arriba y 0,7 kW hacia abajo.)

---

## 9. Dónde se usa $R_\phi$ una vez calculado

### 9.1 Se reparte entre las Micro-redes de la fase

Con los factores de participación $\alpha_k$ (MR1: 0,4; MR2: 0,4; MR3: 0,2):

```math
r^{\uparrow}_k=\alpha_k\,R^{\uparrow}_\phi:\qquad 0{,}57\ /\ 0{,}57\ /\ 0{,}28\ \text{kW}\quad(\text{suman }1{,}42)
```

Cada MR guarda la parte que el lazo le **va a pedir**, en la misma proporción en que se la va a pedir. Así se cumple la restricción (d), $\sum_k r_k\ge R_\phi$, **por construcción**.

### 9.2 Restricción (b): cada IC debe tener potencia libre

```math
P^{\min}_k+r^{\downarrow}_k\ \le\ \tilde P_k\ \le\ P^{\max}_k-r^{\uparrow}_k
```

Si el IC de la MR1 tiene $P^{\max}=3$ kW, su plan (plan + previsto) no puede pasar de $3-0{,}57=2{,}43$ kW. Los 0,57 kW quedan libres para la sorpresa.

### 9.3 Banda del PI del lazo rápido

```math
\Delta P_a\in[\,b_a-R^{\downarrow}_a,\ b_a+R^{\uparrow}_a\,]=[\,1{,}5-1{,}26,\ 1{,}5+1{,}42\,]=[\,0{,}24,\ 2{,}92\,]\ \text{kW}
```

El PI se mueve libremente alrededor de lo previsto, y solo se satura si la sorpresa supera lo que el terciario guardó.

### 9.4 Margen de energía (restricción (c))

En el primer tramo, el margen de energía es $R_\phi\cdot\Delta t$. Después crece con el error acumulado. Ese es otro tema, ver `estudio_margen_error_terciario_lazo_rapido.md` §6.

---

## 10. Cada cuánto se recalcula

| Qué | Cada cuánto | Por qué |
|---|---|---|
| $\mu_\phi(h)$, $\sigma_\phi(h)$, cuantiles, $m_\phi$ | Una vez al día (de noche), con una ventana móvil de historia (p. ej. los últimos 60 días) | Para que se adapte a cambios de estación o a clientes nuevos |
| $R_\phi(h)$ | Junto con lo anterior: 24 valores por fase, uno por hora | Es un dato de entrada |
| LP del terciario | Cada 15 min | Usa los $R_\phi(h)$ del día, ya calculados |

---

## 11. Supuestos (verdad cruda)

1. **El pasado representa el futuro.** Si cambia el patrón (verano/invierno, un cliente nuevo con auto eléctrico), la ventana móvil tarda en enterarse. Un día excepcional puede caer fuera del margen.
2. **Pocos datos para el 99 %.** Con historia corta, el cuantil empírico queda definido por 2 o 3 errores. Ver §6.4.
3. **El 99 % es por tramo, no por día.** Hay que esperar ~1 tramo diario en que el PI se sature.
4. **$q+m$ es conservador** (§7).
5. **Los datos de este documento son inventados.** El valor real de $R_\phi$ solo se sabrá con perfiles de demanda reales o sintéticos del alimentador.

---

## 12. Cómo explicárselo al profesor

**Versión de 30 segundos:**

> "El margen de potencia de cada fase sale del historial del error del pronóstico. El desbalance lo obtengo sin medir a los clientes: es la potencia de cabecera más lo que informan los IC, menos el promedio de las tres fases. Lo pronostico con el naive estacional y calculo el error en cada tramo. Agrupo esos errores por hora del día y tomo el cuantil al 99 %, hacia arriba y hacia abajo por separado, que es como Europa dimensiona su reserva FRR. Le sumo $m$, que cubre la variación dentro de los 15 minutos que el promedio no ve. Con suposición gaussiana, eso es $z\sigma+m$. El resultado se reparte entre las Micro-redes con los mismos factores de participación del lazo y define la banda del PI."

**Preguntas probables y respuesta corta:**

| Pregunta | Respuesta |
|---|---|
| ¿Por qué no el peor caso? | Un solo día raro fijaría el margen para siempre e inmovilizaría batería. Superar el margen solo deja desbalance sin corregir un tramo; no es una falla. |
| ¿Por qué 99 % y no 95 %? | Precedente de la SOGL (art. 157). Igual es un parámetro: lo comparo en simulación. |
| ¿Por qué no gaussiano directamente? | El error en BT es asimétrico (picos de carga). El empírico guarda lo justo en cada dirección. La gaussiana queda como alternativa cuando hay pocos datos. |
| ¿Qué pasa si el pronóstico está sesgado? | El sesgo es previsible: se corrige el pronóstico y va a ŷ_k como energía, no al margen. |
| ¿Por qué $m$ aparte? | Escala de tiempo distinta: dentro del tramo, y no se acumula en energía. |
| ¿Cómo sabes $D_\phi$ sin medidores? | $L_\phi=P_{h,\phi}+S_\phi$: cabecera más lo informado por los IC. |
| ¿El LP deja de ser lineal? | No. $R_\phi$ se calcula antes, fuera del LP; para el LP es un número. |
| ¿Es lo mismo que en Europa? | En el criterio de dimensionamiento de la potencia, sí. En la energía no: Europa dimensiona MW con generadores; aquí son baterías, y por eso agrego el margen de energía $Z(t)$. |

---

## 13. Ejercicios (con solución)

1. **Desbalance.** Con $P_h=(6{,}0;\ 4{,}5;\ 4{,}5)$ kW y $S=(1{,}5;\ 0;\ 0)$ kW, calcula $D_a$.
   *Solución:* $L=(7{,}5;\ 4{,}5;\ 4{,}5)$, $\bar L=5{,}5$, $D_a=+2{,}0$ kW.
2. **Cuantil.** Con 100 errores ordenados y ε = 2 %, ¿qué posición es $q_{0{,}98}$?
   *Solución:* se dejan 2 datos por encima, así que es la posición 98.
3. **Gaussiano.** Con $\mu=0$, $\sigma=0{,}6$ kW, ε = 1 % y $m=0{,}15$ kW, calcula $R^\uparrow$.
   *Solución:* $2{,}326\cdot0{,}6+0{,}15=1{,}55$ kW.
4. **Sesgo.** Con 50 errores, $\mu=0{,}3$ kW y $\sigma=0{,}5$ kW, ¿hay sesgo significativo? ¿Qué haces?
   *Solución:* $\sigma/\sqrt{50}=0{,}07$ y $0{,}3\gg0{,}07$, así que sí. Se corrige el pronóstico sumándole 0,3 kW y se recalculan los errores.
5. **Reparto.** Con $R^\uparrow=1{,}42$ kW y $\alpha=(0{,}5;\ 0{,}3;\ 0{,}2)$, ¿cuánto guarda cada MR?
   *Solución:* 0,71 / 0,43 / 0,28 kW.
