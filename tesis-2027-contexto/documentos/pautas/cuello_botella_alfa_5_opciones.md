# El cuello de botella del lazo rápido: ¿qué tiene que hacer α? Cinco formas de proceder

**Preparado:** 27-nov-2026. **Tipo:** documento de estudio (pedagógico), no es una propuesta para presentar tal cual.
**Para:** preparar la reunión del miércoles 2-dic-2026 con el profesor Espina (acuerdo 1 del 25-nov: matemática del lazo rápido, con cada variable justificada).
**Advertencia:** los números del ejemplo son **ilustrativos** (inventados para enseñar), no son mediciones ni salen de PLECS.

Documentos con los que conversa:
- `diseno_alfa_variable_lazo_rapido.md` (26-nov): la familia α_k ∝ w_k·E_k·h_k^n.
- `lazo_rapido_opciones_B_C.md` (26-nov): B y C, teoremas de realizabilidad.
- `lazo_rapido_opcion_C_paso_a_paso.md` (26-nov): la opción C elegida, desarrollada completa.

---

## 0. La idea en un párrafo

El PI de cada fase ya decide **cuánto** hay que corregir ($\Delta P_\phi$). Lo que está trabado es **quién lo entrega**: la regla α que reparte $\Delta P_\phi$ entre las Micro-redes (MR) de la fase. Antes, $\alpha_k\propto E_k$ se justificaba porque el terciario reservaba $r_k=\alpha_kR_\phi$ en su LP. **Al pasar el terciario a trabajo futuro, esa justificación se cayó**, y α quedó "colgando". Las cinco opciones de este documento son cinco respuestas distintas a la pregunta *"¿qué le exijo a α?"*. Forman una **escalera**: cada peldaño agrega una garantía y, a cambio, una cosa más que hay que justificar ante el profesor.

```
  Peldaño 5  Consenso distribuido     ── + sin nodo central            (+ grafo, η, convergencia)
  Peldaño 4  C: costo incremental     ── + preferencias y precio λ     (+ β_k)
  Peldaño 3  B: potencia firme        ── + garantía de potencia Y energía por Θ horas  (+ Θ)
  Peldaño 2  α según energía (W_k)    ── + nadie se vacía antes que la fase            (+ n, w_k)
  Peldaño 1  α fijo nominal           ── conservación y nada más                       (nada)
```

---

## 1. El cuello de botella, explicado despacio

### 1.1 Qué hace el lazo rápido (lo que ya está acordado)

En cada fase $\phi$:

```math
e_\phi=P_{h,\phi}-\tfrac13\textstyle\sum_\psi P_{h,\psi}
\quad\xrightarrow{\ \text{PI}\ }\quad
\Delta P_\phi
\quad\xrightarrow{\ \alpha\ }\quad
\Delta P_k=\alpha_k\,\Delta P_\phi,\qquad \sum_{k\in\mathcal N_\phi}\alpha_k=1
```

- La **primera flecha** (medición y PI) no está en discusión.
- La **segunda flecha** (α) es el cuello de botella.

### 1.2 Por qué se trabó

| Antes (hasta el 23-nov) | Ahora (después del 25-nov) |
|---|---|
| El terciario decidía cuánta reserva guarda cada MR: $r_k=\alpha_kR_\phi$. | El terciario es trabajo futuro: **nadie** decide eso. |
| α ∝ E_k se justificaba "porque así lo planificó el LP". | Esa frase ya no se puede decir. α tiene que justificarse **por sí misma**. |
| La pregunta era "¿qué α hace lineal el LP?" | La pregunta es "**¿qué garantiza α a la fase y a cada MR?**" |

**Analogía.** Es como un jefe de cuadrilla (el PI) que recibe la orden "hay que mover 1,5 toneladas". Antes, el gerente (terciario) le decía de antemano cuánto cargaba cada trabajador. Ahora no hay gerente: el jefe tiene que tener **su propia regla** para repartir, y tiene que poder defender por qué esa regla es buena. Una regla mala hace que el trabajador más débil se lesione (una MR que se vacía o satura su inversor) aunque la cuadrilla completa podía con la carga.

### 1.3 Por qué importa resolverlo antes del 2-dic

El acuerdo 1 pide "cada variable justificada para el problema". α es **la** variable del lazo rápido que no tiene justificación propia. Mientras no la tenga, cualquier fórmula (B, C o la que sea) se puede cuestionar con "¿y por qué esa?".

---

## 2. La vara para medir: qué se le puede exigir a α

Antes de elegir fórmula conviene escribir el **contrato**: la lista de cosas que α podría garantizar. Cada opción cumple un subconjunto distinto. Esta lista es, en sí misma, la mejor respuesta a "¿qué debe proveer α?".

| # | Requisito | En palabras | En símbolos |
|---|---|---|---|
| R1 | **Conservación** | El PI no se entera del reparto: lo que pide la fase es lo que se entrega. | $\sum_k\Delta P_k=\Delta P_\phi$ |
| R2 | **Potencia factible** | Ninguna MR recibe más de lo que su IC y su secundario pueden dar. | $\lvert\Delta P_k\rvert\le\Pi_k$ |
| R3 | **Energía factible** | Ninguna MR se vacía (o llena) antes que la fase en su conjunto. | $\lvert\Delta P_k\rvert\,\Theta\le W_k$ |
| R4 | **Continuidad** | Las referencias de los IC no saltan. | α continua en el estado |
| R5 | **Información local** | Solo usa la envolvente que informa cada IC (correo 10-nov). | entradas: $\Pi_k$, $W_k$ (y opcionales) |
| R6 | **Resumen hacia arriba** | La fase entrega un número útil para un terciario futuro. | p. ej. $F_\phi(\Theta)$, $\lambda_\phi$ |

Variables (las mismas de los documentos del 26-nov):
- $\Pi_k$ [kW]: holgura de **potencia** de la MR $k$ (lo que le queda al IC y a la MR por sobre su punto de operación).
- $W_k$ [kWh]: holgura de **energía** utilizable (energía sobre el piso de SoC, en la dirección pedida).
- $\Theta$ [h]: duración durante la cual se quiere poder sostener la corrección.

> **Idea clave para estudiar:** "qué debe proveer α" = **R1–R6**. Las fórmulas vienen después. Si llevas al profesor primero el contrato y después la fórmula, la fórmula queda justificada por el contrato y no al revés.

---

## 3. Ejemplo que se usa en las cinco opciones

Fase $a$ con tres MR. Escenario del 23-nov: escalón de desbalance que exige $\Delta P_a=1{,}5$ kW durante 4 h, así que $\Theta=4$ h.

| MR | $\Pi_k$ [kW] | $W_k$ [kWh] | $W_k/\Theta$ [kW] | Lectura |
|---|---|---|---|---|
| MR1 | 3,0 | 10 | 2,5 | Grande en todo |
| MR2 | 3,0 | 2 | 0,5 | Inversor grande, **batería chica** |
| MR3 | 0,5 | 8 | 2,0 | Batería grande, **inversor chico** |
| Total | 6,5 | 20 | | |

El ejemplo está armado para que cada opción "pise" una trampa distinta: MR2 se vacía si se la trata por su inversor y MR3 se satura si se la trata por su batería.

---

## 4. Opción 1: α fijo por capacidad nominal (el piso mínimo)

### 4.1 La idea

α no depende del estado: se fija una vez según el tamaño nominal de cada IC.

```math
\alpha_k=\frac{\Pi^{\mathrm{nom}}_k}{\sum_j\Pi^{\mathrm{nom}}_j}
```

Es lo que hace el control *droop* clásico cuando reparte en proporción a la potencia nominal, y es como se usan los factores de participación fijos en el AGC de los sistemas grandes.

### 4.2 En el ejemplo

$\alpha=(3;\ 3;\ 0{,}5)/6{,}5=(0{,}46;\ 0{,}46;\ 0{,}08)$, así que $\Delta P=(0{,}69;\ 0{,}69;\ 0{,}12)$ kW.

- MR2 tiene 2 kWh y entrega 0,69 kW: **se vacía a las 2,9 h**, antes de las 4 h.
- Desde ese momento, MR2 satura en cero, la suma entregada ya no es $\Delta P_\phi$ (**se rompe R1**) y el integrador del PI empieza a acumular (*windup*). Hace falta el anti-windup que ya está en el documento del 23-nov.
- La fase tenía energía de sobra (20 kWh contra 6 kWh pedidos): **falló el reparto, no la fase**.

### 4.3 Balance

| A favor | En contra |
|---|---|
| Cero parámetros que justificar. | No cumple R2 ni R3: la MR más débil cae primero. |
| Dinámica del PI trivialmente desacoplada (mientras nadie sature). | No entrega un resumen útil hacia arriba (solo $\sum\Pi$). |
| Se implementa en PLECS en minutos. | Aporte de tesis casi nulo. |

### 4.4 Para qué sirve, aunque no se elija

**Como caso base de comparación en la simulación.** Muestra en PLECS el problema que motiva todo lo demás: "con α fijo, la MR2 se vacía a las 2,9 h; con la regla propuesta, no".

---

## 5. Opción 2: α según la energía disponible (familia $w_k E_k h_k^n$)

### 5.1 La idea

α se actualiza con el estado de cada MR. Con la notación del 26-nov, $h_k$ es la holgura normalizada en la banda de SoC, así que $E_kh_k=W_k$:

```math
\alpha_k=\frac{w_k\,E_k\,h_k^{\,n}}{\sum_jw_j\,E_j\,h_j^{\,n}}
```

| $n$ | Qué hace | Qué garantiza |
|---|---|---|
| 0 | α ∝ capacidad $E_k$ (la propuesta original) | nada sobre el SoC actual |
| 1 | α ∝ $W_k$: todas llegan a su límite **al mismo tiempo** | R3: la fase se comporta como **una sola batería equivalente** en energía |
| > 1 | la que tiene más holgura aporta más que proporcionalmente | además **equilibra el SoC** entre MR |

**Por qué $n=1$ iguala los tiempos.** Si $\Delta P_k=\dfrac{W_k}{\sum W}\Delta P_\phi$, el tiempo que demora la MR $k$ en agotar su holgura es $\dfrac{W_k}{\Delta P_k}=\dfrac{\sum W}{\Delta P_\phi}$, que es **el mismo número para todas**. Nadie se agota antes que la fase.

Es la misma idea de los *droop* con SoC de la literatura de baterías distribuidas, donde la pendiente depende del SoC para que las baterías se equilibren.

### 5.2 En el ejemplo ($n=1$, $w_k=1$)

$\alpha=(10;\ 2;\ 8)/20=(0{,}5;\ 0{,}1;\ 0{,}4)$, así que $\Delta P=(0{,}75;\ 0{,}15;\ 0{,}60)$ kW.

- En energía todo bien: las tres durarían $20/1{,}5=13{,}3$ h.
- Pero **MR3 recibe 0,60 kW y su inversor da 0,5 kW**: **se rompe R2**. La batería grande con inversor chico queda sobre-exigida.

### 5.3 Balance

| A favor | En contra |
|---|---|
| Cumple R3 de forma elegante ($n=1$). | No mira la potencia: rompe R2 cuando batería e inversor están desproporcionados. |
| Con $n>1$ agrega equilibrio de SoC, que es un objetivo conocido y defendible. | $n$ y $w_k$ son parámetros de diseño sin origen físico: hay que defenderlos. |
| Literatura abundante para citar. | Es un resultado bastante conocido: aporte de tesis bajo. |

### 5.4 Qué le falta

Una sola cosa: **mirar también la potencia**. Eso es exactamente el peldaño siguiente.

---

## 6. Opción 3: B, potencia firme (la fase como batería equivalente)

### 6.1 La idea

Cada MR informa **una sola cifra**: cuánta potencia puede sostener durante $\Theta$ horas sin romper ni su inversor ni su batería. Esa cifra es el **cuello de botella propio** de cada MR:

```math
F_k=\min\!\Big(\Pi_k,\ \frac{W_k}{\Theta}\Big),\qquad F_\phi=\sum_kF_k,\qquad \alpha_k=\frac{F_k}{F_\phi}
```

### 6.2 La garantía (una línea de demostración)

Si la fase pide $\lvert\Delta P_\phi\rvert\le F_\phi$, entonces

```math
\lvert\Delta P_k\rvert=\frac{F_k}{F_\phi}\lvert\Delta P_\phi\rvert\ \le\ F_k\ \le\ \min\!\Big(\Pi_k,\frac{W_k}{\Theta}\Big)
```

y eso es **R2 y R3 al mismo tiempo**. Es el teorema de realizabilidad de los documentos del 26-nov: lo que la fase promete, las MR lo pueden cumplir.

**Lectura física:** la fase completa se comporta como **una batería equivalente** de potencia $F_\phi$ que dura $\Theta$ horas. Todas las MR usan la **misma fracción** $u=\Delta P_\phi/F_\phi$ de lo que pueden dar.

### 6.3 En el ejemplo

$F=(\min(3;\,2{,}5);\ \min(3;\,0{,}5);\ \min(0{,}5;\,2))=(2{,}5;\ 0{,}5;\ 0{,}5)$ kW y $F_a=3{,}5$ kW.

$\alpha=(0{,}71;\ 0{,}14;\ 0{,}14)$, así que $\Delta P=(1{,}07;\ 0{,}21;\ 0{,}21)$ kW. Utilización común: $u=1{,}5/3{,}5=0{,}43$.

| MR | $\Delta P_k$ | ¿Cabe en $\Pi_k$? | Duración $W_k/\Delta P_k$ |
|---|---|---|---|
| MR1 | 1,07 | sí (≤ 3,0) | 9,3 h ≥ 4 h |
| MR2 | 0,21 | sí (≤ 3,0) | 9,3 h ≥ 4 h |
| MR3 | 0,21 | sí (≤ 0,5) | 37 h ≥ 4 h |

Las dos trampas del ejemplo quedan esquivadas.

### 6.4 Balance

| A favor | En contra |
|---|---|
| Cumple R1–R5 y entrega $F_\phi(\Theta)$ hacia arriba (R6). | $\Theta$ es un parámetro de diseño (aunque tiene sentido físico: "cuántas horas quiero aguantar"). |
| Una sola variable nueva y con unidades: $F_k$ [kW]. | $F_k$ cambia a medida que se gasta $W_k$, así que α cambia lento: hay que fijar cada cuánto se recalcula ($T_\alpha$). |
| Demostración corta y clara. | No permite expresar preferencias (p. ej. "no me toquen el EV"). |

---

## 7. Opción 4: C, reparto por costo incremental (la opción que elegiste)

### 7.1 La idea

En vez de imponer α, se **plantea un problema** y α sale de su solución. Cada MR "cobra" por aportar; el cobro sube si le queda poca potencia firme o si aportar le molesta ($\beta_k$):

```math
\min_{\Delta P_k}\ \sum_k\tfrac12\,\frac{1+\beta_k}{F_k}\,\Delta P_k^2
\quad\text{s.a.}\quad
\sum_k\Delta P_k=\Delta P_\phi,\qquad \lvert\Delta P_k\rvert\le F_k
```

Solución (KKT, *water-filling*):

```math
\Delta P_k=\mathrm{sat}_{[-F_k,\,F_k]}\!\Big(\lambda_\phi\,\frac{F_k}{1+\beta_k}\Big),
\qquad \lambda_\phi\ \text{tal que}\ \sum_k\Delta P_k=\Delta P_\phi
```

**Contiene a B:** con todos los $\beta_k=0$ y sin cotas activas, $\Delta P_k=(F_k/F_\phi)\,\Delta P_\phi$ y $\lambda_\phi=u_\phi$. Es decir, B es C sin preferencias.

**Analogía.** Es el despacho económico de los generadores de un sistema, pero en miniatura y en el instante: todos los que aportan quedan al **mismo costo marginal** $\lambda_\phi$, salvo los que tocan su límite.

### 7.2 En el ejemplo (MR3 con mucha energía de un EV, $\beta_3=1$)

Pesos $F_k/(1+\beta_k)=(2{,}5;\ 0{,}5;\ 0{,}25)$, suma 3,25. Entonces $\lambda_a=1{,}5/3{,}25=0{,}46$ y $\Delta P=(1{,}15;\ 0{,}23;\ 0{,}12)$ kW. Ninguna cota activa.

MR3 aporta la mitad que con B (0,12 en vez de 0,21) y las otras dos compensan. **R1–R3 se siguen cumpliendo** porque las cotas $\lvert\Delta P_k\rvert\le F_k$ son las de B.

### 7.3 Balance

| A favor | En contra |
|---|---|
| Todo lo de B, más preferencias ($\beta_k$) y un **precio** $\lambda_\phi$ hacia arriba (R6 más rico). | $\beta_k$ no tiene origen físico: es la variable más difícil de justificar ante el profesor. |
| Se conecta directo con la línea de Espina (costo incremental, consenso). | Riesgo de que parezca "un terciario disfrazado": hay que repetir que optimiza **solo en el instante**, sin horizonte. |
| La matemática (KKT) es estándar y demostrable. | Un poco más de implementación (bisección para $\lambda_\phi$). |

**Defensa honesta de $\beta_k$:** proponer $\beta_k=0$ como caso base (entonces es B, sin variables arbitrarias) y $\beta_k>0$ solo cuando la MR lo declara con un motivo físico (energía mayoritariamente de un EV).

---

## 8. Opción 5: consenso distribuido entre los IC (la línea de Espina)

### 8.1 La idea

La misma solución de C, pero **sin que nadie la calcule de forma central**. Cada IC conversa solo con sus vecinos y todos convergen al mismo precio $\lambda_\phi$:

```math
\begin{aligned}
\lambda_k[m+1]&=\textstyle\sum_jd_{kj}\,\lambda_j[m]+\eta\,y_k[m] &&\text{(promedio con vecinos + corrección)}\\
\Delta P_k[m+1]&=\mathrm{sat}_{[-F_k,F_k]}\big(\lambda_k[m+1]\,F_k/(1+\beta_k)\big) &&\text{(cada IC decide lo suyo)}\\
y_k[m+1]&=\textstyle\sum_jd_{kj}\,y_j[m]-\big(\Delta P_k[m+1]-\Delta P_k[m]\big) &&\text{(estimación local del déficit)}
\end{aligned}
```

**Analogía.** En vez de que el jefe de cuadrilla reparta la carga, los trabajadores se miran entre ellos y se van ajustando ("tú tienes menos que yo, te paso un poco") hasta que todos quedan igual de exigidos.

### 8.2 Balance

| A favor | En contra |
|---|---|
| Es donde Espina más aporta (consenso con IC como agentes, su tesis doctoral). | Agrega comunicación entre IC: es una decisión de arquitectura nueva. |
| Privacidad (la cabecera no conoce $\beta_k$) y tolerancia a la falla de un nodo. | Hay que probar que el error transitorio del consenso no desestabiliza el PI. |
| Aporte de tesis claro y publicable. | Escalas de tiempo: el consenso debe converger mucho más rápido que el PI (~1 s), o rediseñarse en dos escalas. |

### 8.3 Cuándo tiene sentido

Solo **después** de tener C validada de forma centralizada. El consenso no cambia **qué** se reparte (eso lo fija C), cambia **cómo** se calcula. Por eso es una segunda etapa natural.

---

## 9. Las cinco opciones lado a lado

### 9.1 Contra el contrato R1–R6

| | 1. α fijo | 2. α ∝ W_k | 3. B | 4. C | 5. Consenso |
|---|---|---|---|---|---|
| R1 Conservación | ✓ hasta que alguien satura | ✓ hasta que alguien satura | ✓ si $\lvert\Delta P_\phi\rvert\le F_\phi$ | ✓ si $\lvert\Delta P_\phi\rvert\le F_\phi$ | ✓ al converger |
| R2 Potencia | ✗ | ✗ | ✓ | ✓ | ✓ |
| R3 Energía | ✗ | ✓ | ✓ (por Θ) | ✓ (por Θ) | ✓ (por Θ) |
| R4 Continuidad | ✓ | ✓ | ✓ | ✓ | ✓ (con transitorio) |
| R5 Información local | ✓ | ✓ | ✓ | ✓ (+ $\beta_k$) | ✓✓ (ni siquiera central) |
| R6 Resumen hacia arriba | $\sum\Pi$ | $\sum W$ | $F_\phi(\Theta)$ | $F_\phi(\Theta)$, $\lambda_\phi$ | $F_\phi(\Theta)$, $\lambda_\phi$ |

### 9.2 Contra lo que importa para la tesis

| | 1. α fijo | 2. α ∝ W_k | 3. B | 4. C | 5. Consenso |
|---|---|---|---|---|---|
| Variables por justificar | ninguna | $n$, $w_k$ | $\Theta$ | $\Theta$, $\beta_k$ | $\Theta$, $\beta_k$, $\eta$, grafo |
| Esfuerzo en PLECS | muy bajo | bajo | bajo | medio | alto |
| Aporte propio | nulo | bajo | medio | medio-alto | alto |
| Conexión con Espina | baja | baja | media | alta | muy alta |
| Riesgo para el 2-dic | "¿y si una MR se vacía?" | "¿y la potencia?" | "¿por qué Θ = 4 h?" | "¿de dónde sale β?" | "¿converge a tiempo?" |

### 9.3 El hallazgo pedagógico más importante

**Las opciones 3, 4 y 5 no compiten: están anidadas.** C con $\beta=0$ es B, y el consenso converge a C. Elegir C (lo que decidiste el 26-nov) **no te obliga a defender β desde el día uno**: puedes presentar B como caso base demostrado, C como generalización y el consenso como siguiente etapa. Las opciones 1 y 2 sirven como contraejemplos que **motivan** el diseño.

---

## 10. Cómo decidir: cuatro preguntas

1. **¿Es aceptable que una MR se vacíe mientras la fase todavía tiene energía?**
   Si sí, basta la opción 1. Si no (lo esperable), hay que subir al menos a la 2.
2. **¿Puede haber MR con batería e inversor desproporcionados?**
   Si sí (lo realista: un cliente con batería grande e inversor de 0,5 kW), la opción 2 no basta: hay que subir a la 3.
3. **¿Las MR necesitan decir "prefiero no aportar"?**
   Si sí (el caso del EV), hay que subir a la 4. Si no, la 3 alcanza y C queda como extensión.
4. **¿El profesor quiere que la tesis tenga una parte distribuida?**
   Si sí, la 5 es la segunda etapa. Esta pregunta **solo la puede responder él**: conviene hacérsela explícitamente el 2-dic.

---

## 11. Recomendación (verdad cruda)

Proceder en escalera, no elegir una sola opción:

1. **Llevar el contrato R1–R6 como respuesta a "qué debe proveer α"**. Es lo que faltaba y es lo que pide el acuerdo 1.
2. **Presentar B como el resultado base**: una variable nueva ($F_k$), un parámetro con sentido físico ($\Theta$) y una demostración de una línea.
3. **Presentar C como la ley que adoptas**, aclarando que con $\beta=0$ es exactamente B. Así se mantiene tu decisión del 26-nov sin cargar con β como variable arbitraria.
4. **En PLECS, simular la opción 1 como base de comparación** para mostrar con números el problema que resuelve C (MR2 vaciándose a las ~2,9 h).
5. **Preguntarle al profesor por la opción 5** como segunda etapa, en vez de proponerla como hecho.

Lo que **no** recomiendo: quedarse en la opción 2. Se ve atractiva (equilibrio de SoC, literatura abundante), pero no mira la potencia y su aporte es bajo.

---

## 12. Lecturas sugeridas, por opción

✔ = verificada en sesiones anteriores (26-nov). ⚠ = no verificada en esta sesión; confirmar antes de citar.

| Opción | Lectura | Qué buscar |
|---|---|---|
| 1 | ⚠ A. J. Wood, B. F. Wollenberg, G. B. Sheblé, *Power Generation, Operation and Control*, Wiley, 3.ª ed., 2014, capítulos de despacho económico y AGC. | Factores de participación fijos y por qué funcionan cuando los generadores no tienen límite de energía. |
| 2 | ⚠ X. Lu, K. Sun, J. M. Guerrero, J. C. Vásquez, L. Huang, "State-of-charge balance using adaptive droop control for distributed energy storage systems in DC microgrid applications," *IEEE Trans. Ind. Electron.*, vol. 61, no. 6, 2014. | Cómo un exponente sobre el SoC produce equilibrio (equivalente a $n>1$). |
| 2 | ✔ [C3] K. Lu, S. Dong, Y. Song, "A distributed economic power dispatch strategy considering state of charge for microgrids," *IEEE Access*, 2025. | SoC dentro de un despacho distribuido. |
| 3 | ✔ [B1] H. Hao et al., "Aggregate flexibility of thermostatically controlled loads," *IEEE Trans. Power Syst.*, vol. 30, no. 1, 2015. | La idea de "batería equivalente" de una flota. |
| 3 | ⚠ [B3] M. Elsaadany, M. R. Almassalkhi, "Making aggregations reliable…," arXiv:2606.01562, 2026. | Realizabilidad con límites heterogéneos de potencia y energía (justo el $\min$ de $F_k$). |
| 4 | [O1] S. Boyd, L. Vandenberghe, *Convex Optimization*, 2004, §5.5 y ejemplo 5.2. | KKT y *water-filling*, de donde sale $\lambda_\phi$. |
| 4 | ✔ [1] J. Warrington et al., "Policy-based reserves for power systems," *IEEE Trans. Power Syst.*, vol. 28, no. 4, 2013. | Política afín de reserva: el α como política. |
| 5 | ✔ [C1] Z. Zhang, M.-Y. Chow, "Convergence analysis of the incremental cost consensus algorithm…," *IEEE Trans. Power Syst.*, vol. 27, no. 4, 2012. | Consenso de costo incremental y su convergencia. |
| 5 | ✔ [E1] E. Espina et al., "A consensus-based secondary control strategy for hybrid AC/DC microgrids…," *IEEE Trans. Power Electron.*, vol. 36, no. 5, 2021. | Cómo trata Espina a los IC como agentes de consenso. |

**Orden de lectura sugerido** si hay poco tiempo: Boyd §5.5 (una tarde, para dominar KKT), luego Hao 2015 (la idea de batería equivalente), luego Espina 2021 (para hablar su idioma el 2-dic).

---

## 13. Autoevaluación (con solución)

1. **¿Por qué α ∝ E_k dejó de estar justificada?**
   *Solución:* porque su justificación era el LP terciario, que reservaba $r_k=\alpha_kR_\phi$; sin terciario, esa razón desaparece.
2. **Con $W=(4;\ 4;\ 2)$ kWh y $\Delta P_\phi=1$ kW, usando α ∝ W, ¿cuánto dura cada MR?**
   *Solución:* $\alpha=(0{,}4;\ 0{,}4;\ 0{,}2)$, $\Delta P=(0{,}4;\ 0{,}4;\ 0{,}2)$ kW, y todas duran 10 h.
3. **Con $\Pi=(1;\ 2)$ kW, $W=(8;\ 2)$ kWh y $\Theta=4$ h, calcula $F_k$, $F_\phi$ y α de B.**
   *Solución:* $F=(\min(1;2);\ \min(2;0{,}5))=(1;\ 0{,}5)$, $F_\phi=1{,}5$ kW, $\alpha=(0{,}67;\ 0{,}33)$.
4. **¿Qué opción es C cuando todos los $\beta_k=0$?**
   *Solución:* es B, y $\lambda_\phi=u_\phi=\Delta P_\phi/F_\phi$.
5. **¿Por qué el consenso no cambia el reparto final respecto de C?**
   *Solución:* porque converge a la misma solución KKT; cambia cómo se calcula (sin nodo central), no qué se calcula.
