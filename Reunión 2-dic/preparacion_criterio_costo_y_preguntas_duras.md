# Cómo explicar el criterio de la función de costo del reparto, y preguntas duras

**Para:** reunión con el profesor Espina, 2-dic-2026.
**Objetivo:** que puedas explicar, sin leer, de dónde sale cada pieza del costo y responder si te lo cuestionan.

---

## 1. La idea en un minuto (para decirla en voz alta)

> "El PI de fase decide **cuánto** corrige la fase. Falta decidir **quién** lo entrega entre las Micro-redes de esa fase. Hay infinitos repartos que suman lo pedido y respetan los límites, así que necesito un criterio para elegir uno. No elegí un costo y miré qué pasaba. Primero fijé qué quiero que pase: **que ninguna Micro-red llegue a su límite antes que las demás**. De ese requisito se deduce que el costo tiene que ser cuadrático con curvatura $1/F_k$. El resultado es la misma regla de los factores de participación del despacho económico clásico, aplicada a la potencia firme de cada Micro-red."

Si solo puedes decir una cosa, di esta: **el costo no se supone, se deduce del requisito de utilización igual.**

---

## 2. Las variables, una por una

| Símbolo | Qué es, en palabras | Unidad | De dónde sale | Por qué hace falta |
|---|---|---|---|---|
| $\Delta P_\phi$ | lo que la fase entera tiene que corregir | kW | salida del PI de fase | es el total a repartir |
| $\Delta P_k$ | lo que aporta la Micro-red $k$ (positivo = inyecta, descarga) | kW | **incógnita** del reparto | es lo que se envía al IC $k$ |
| $\Pi_k$ | cuánto más puede dar el IC sobre su plan | kW | envolvente de la MR | límite del convertidor |
| $W_k$ | energía sobre el piso de SoC | kWh | envolvente de la MR | límite de la batería |
| $\Theta$ | cuánto rato se quiere poder sostener la corrección | h | diseño (4 h) | convierte energía en potencia |
| $F_k=\min(\Pi_k,W_k/\Theta)$ | **potencia firme**: la potencia constante que la MR puede sostener durante $\Theta$ | kW | calculada | una sola cota para inversor y batería |
| $u_k=\Delta P_k/F_k$ | **utilización**: qué fracción de su potencia firme está usando | adim. | calculada | mide qué tan cerca está de su límite |
| $\beta_k\ge0$ | recargo: cuánto "prefiere no aportar" la MR | adim. | lo declara la MR; base 0 | preferencias que la física no ve (EV de un cliente) |
| $c_k=(1+\beta_k)/F_k$ | curvatura del costo de la MR $k$ | 1/kW | **deducida** (sección 3) | define el reparto |
| $J=\sum_k\tfrac12c_k\Delta P_k^2$ | costo total del reparto | kW | criterio | ordena los repartos posibles |
| $\lambda_\phi$ | costo marginal de la fase: cuánto sube $J$ si el PI pide 1 kW más | adim. | multiplicador de la igualdad | precio común; resumen hacia arriba |

**Tipos:** $\Theta$ y $\beta_k$ son las únicas variables de diseño. Las demás se miden, las informa la MR o salen de un cálculo.

---

## 3. El criterio, paso a paso

### Paso 1. Separar lo que es requisito de lo que es elección

El problema tiene tres piezas, y solo una es una elección:

$$
\min_{\Delta P_k}\ \underbrace{\sum_k\tfrac12c_k\Delta P_k^2}_{\text{elección}}\quad\text{s.a.}\quad\underbrace{\sum_k\Delta P_k=\Delta P_\phi}_{\text{requisito R1}},\qquad\underbrace{-F^{\downarrow}_k\le\Delta P_k\le F^{\uparrow}_k}_{\text{requisitos R2, R3}}
$$

Las restricciones ya garantizan lo físico: que se entregue lo pedido, que ningún IC se pase y que ninguna batería se agote en $\Theta$. El costo solo elige **cuál** de los repartos válidos se prefiere. Por eso, aunque alguien discuta el costo, las garantías de seguridad no dependen de él.

> Frase para la reunión: *"Las garantías vienen de las restricciones; el costo solo elige entre repartos que ya son seguros."*

### Paso 2. ¿Por qué un costo cuadrático?

**Costo lineal** ($\sum c_k\Delta P_k$): el óptimo está siempre en un vértice. Se usa la Micro-red más barata hasta saturarla, luego la siguiente (orden de mérito). Hay dos problemas:
- el reparto salta cuando $\Delta P_\phi$ cruza un umbral, y las referencias a los IC serían discontinuas;
- si dos costos empatan, la solución no es única.

**Costo cuadrático:** es estrictamente convexo, así que la solución es **única**, y además es **continua y no decreciente** en $\Delta P_\phi$. Si el PI pide un poco más, nadie entrega menos y ninguna referencia salta (R4).

**¿Por qué cuadrático y no otra función convexa?** Porque es la más simple que da esas propiedades. Además tiene solución cerrada y coincide con el despacho económico clásico. Una función convexa general también serviría, pero sin solución cerrada y sin beneficio para la tesis.

### Paso 3. Fijar el requisito: utilización igual

Se quiere que **ninguna Micro-red se acerque a su límite antes que las demás**. En símbolos:

$$
u_1=u_2=\dots=u_N\quad\Longleftrightarrow\quad\frac{\Delta P_k}{F_k}\ \text{igual para todas}\quad\Longleftrightarrow\quad\Delta P_k\propto F_k .
$$

**¿Por qué este requisito tiene sentido físico?**
- **La fase se comporta como una sola batería equivalente.** Todas llegan a su potencia firme al mismo tiempo, justo cuando la fase llega a $F_\phi$. No hay una Micro-red que se agote mientras las otras siguen con holgura.
- **Cuando manda la energía** ($F_k=W_k/\Theta$), repartir en proporción a $F_k$ es repartir en proporción a $W_k$. Así todas gastan la misma fracción de su energía disponible: es un equilibrio de energía relativa, sin necesidad de un lazo de SoC aparte.
- **Cuando manda el inversor** ($F_k=\Pi_k$), nadie supera su convertidor antes que el resto.

### Paso 4. Deducir el costo a partir del requisito

Sin cotas activas, la condición de óptimo (KKT, estacionariedad) dice que todas las Micro-redes quedan al mismo costo marginal:

$$
c_k\,\Delta P_k=\lambda_\phi\quad\Longrightarrow\quad\Delta P_k=\frac{\lambda_\phi}{c_k}.
$$

Para que el resultado cumpla $\Delta P_k\propto F_k$, hace falta $1/c_k\propto F_k$, es decir:

$$
\boxed{\,c_kF_k=\kappa\ \ \text{(igual para todas)}\quad\Longleftrightarrow\quad c_k=\frac{\kappa}{F_k}\,}
$$

**Proposición.** Entre los costos cuadráticos separables $\sum\tfrac12c_k\Delta P_k^2$, los únicos que dan utilización igual para cualquier $\Delta P_\phi$ son los de la forma $c_k=\kappa/F_k$.

*Demostración.* $\Delta P_k/\Delta P_j=c_j/c_k$. Pedir que esto sea $F_k/F_j$ para todo par equivale a $c_kF_k=c_jF_j$. ∎

**¿Por qué $\kappa=1$?** $\kappa$ no cambia el reparto, solo escala $\lambda$. Con $\kappa=1$, el precio $\lambda_\phi$ vale exactamente 1 cuando las Micro-redes saturan, y $\lambda_\phi=u_\phi$, el indicador de uso del margen que ya se presentó el 23-nov.

**Lectura equivalente.** Reemplazando $\Delta P_k=F_ku_k$:

$$
J=\sum_k\tfrac12\,F_k\,u_k^2 .
$$

Es la suma de las utilizaciones al cuadrado, ponderadas por el tamaño de cada Micro-red. Su mínimo, con la suma fija, está en $u_k$ igual para todas.

### Paso 5. Conexión con la teoría clásica: factores de participación

En el despacho económico, los factores de participación del AGC que mantienen el óptimo ante un cambio de demanda son

$$
\alpha_i=\frac{1/C_i''}{\sum_j1/C_j''}
$$

(Wood y Wollenberg, cap. 3). En nuestro costo, $C_k''=c_k$, así que

$$
\alpha_k=\frac{F_k/(1+\beta_k)}{\sum_jF_j/(1+\beta_j)},\qquad\text{y con }\beta=0:\ \alpha_k=\frac{F_k}{F_\phi}.
$$

> Frase para la reunión: *"Es la regla clásica de factores de participación; lo propio es elegir la curvatura como el inverso de la potencia firme, que es lo que conecta el reparto con los límites físicos de cada Micro-red."*

### Paso 6. El recargo $\beta_k$

$c_k=(1+\beta_k)/F_k$ multiplica la curvatura por $1+\beta_k$. La Micro-red queda con utilización $u_k=\lambda_\phi/(1+\beta_k)$:
- $\beta_k=1$: aporta a la mitad del ritmo relativo de las demás;
- $\beta_k=3$: a un cuarto.

Satura recién cuando $\lambda_\phi=1+\beta_k$, es decir, después de las demás. Es la "reserva cara".

**Regla de diseño:** $\beta_k=0$ salvo que haya un motivo declarado, por ejemplo que la energía sea del EV de un cliente. Lo declara la propia Micro-red junto con su envolvente.

### Paso 7. Qué significa el precio $\lambda_\phi$

- **Matemáticamente:** $\lambda_\phi=dJ^\star/d\Delta P_\phi$, lo que sube el costo óptimo si el PI pide un kW más.
- **Físicamente, con $\beta=0$:** $\lambda_\phi=\Delta P_\phi/F_\phi=u_\phi$, la fracción del margen de la fase que se está usando.
- **Con $\beta>0$:**
  - si $\lambda_\phi<1$, hay margen "barato";
  - si $\lambda_\phi>1$, se está usando la reserva que las Micro-redes prefieren no dar.

---

## 4. Lo que NO debes decir (y qué decir en su lugar)

| No digas | Di |
|---|---|
| "El costo representa las pérdidas" | "Es un criterio de reparto; las pérdidas darían $c_k\propto R_k$, que no es lo que busco" |
| "Es óptimo" (a secas) | "Es óptimo en el instante, para el criterio de utilización igual" |
| "Garantiza que nunca se vacía" | "Garantiza que no se vacía bajo el supuesto S1; si $W_k$ incluye pronóstico, uso $\Theta=t_{\mathrm{fin}}-t$" |
| "La optimización calcula el reparto" (con $\beta=0$) | "Con $\beta=0$ la solución es proporcional; la optimización la justifica y permite extenderla" |
| "$\beta_k$ sale de la física" | "$\beta_k$ es la única preferencia de diseño, y vale 0 en el caso base" |

---

## 5. Preguntas duras y respuestas

### Sobre si tiene sentido

**P1. "Con $\beta=0$ esto es un reparto proporcional. ¿Para qué toda la optimización?"**
Es correcto, y lo digo yo primero: con $\beta=0$ la solución es $\alpha_k=F_k/F_\phi$. La optimización aporta tres cosas que la regla sola no da:
1. la **justificación**: es el óptimo de un criterio declarado, no una regla elegida a dedo;
2. el **precio $\lambda_\phi$**, que resume la fase hacia arriba y es la variable natural para un consenso entre IC;
3. la **extensión a preferencias** ($\beta_k$) sin cambiar la estructura.

Si usted prefiere presentar en la tesis solo el caso proporcional, con la optimización como interpretación, me parece razonable.

**P2. "Ese 'costo' no tiene unidades económicas. ¿Por qué lo llama costo?"**
Porque cumple el papel de un costo en la formulación: ordena los repartos posibles. No pretende ser plata ni pérdidas. Es un criterio normativo, igual que los pesos de un LQR. Lo que sí tiene sentido físico es su consecuencia: la utilización igual. El nombre "costo incremental" viene de la analogía con el despacho económico.

**P3. "¿Por qué no minimizar pérdidas, que sí es físico?"**
Por tres razones:
- **datos:** necesitaría la resistencia equivalente de cada IC y de cada batería, que hoy no tengo;
- **magnitud:** no las he cuantificado, así que no afirmo que sean despreciables; se pueden medir en PLECS;
- **objetivo:** el lazo existe para sostener la corrección sin agotar a nadie, no para ser eficiente.

Si se quisiera incluirlas, entran como un término adicional, o dentro de $\beta_k$, sin cambiar la estructura.

**P4. "¿Por qué igualar la utilización y no equilibrar el SoC, como hacen Lu et al. con droop adaptativo?"**
El equilibrio de SoC ignora el límite de potencia del convertidor: una Micro-red con mucha energía y un IC chico quedaría sobreexigida. La utilización de la potencia firme considera las dos cosas. Además, cuando manda la energía, igualar la utilización **ya es** repartir en proporción a la energía disponible: todas gastan la misma fracción. Es decir, contiene un equilibrio de energía relativa.

**P5. "¿Por qué cuadrático y no, por ejemplo, $\sum F_k\,f(u_k)$ con otra $f$ convexa?"**
Cualquier $f$ estrictamente convexa y par daría el mismo óptimo de utilización igual, porque la estacionariedad da $F_kf'(u_k)=\lambda F_k$, o sea $f'(u_k)=\lambda$ para todas. La cuadrática es la elección más simple, con solución cerrada y equivalente a los factores de participación. No pierdo nada eligiéndola.

### Sobre de dónde sale

**P6. "¿No es circular? Usted elige el costo para que dé lo que quiere."**
Sí, y es intencional: es diseño inverso. Se fija el comportamiento deseado (utilización igual) y se demuestra que es el único costo cuadrático que lo produce. Lo que se discute entonces es el requisito, no el costo, y el requisito tiene un sentido físico claro: que la fase se comporte como una batería equivalente. Es la misma lógica de elegir los pesos de un LQR por el comportamiento que se busca.

**P7. "¿Por qué $\kappa=1$?"**
$\kappa$ no cambia el reparto, solo la escala de $\lambda$. Con $\kappa=1$, $\lambda=1$ marca exactamente la saturación y coincide con el indicador $u_\phi$ del 23-nov.

**P8. "$\beta_k$ es arbitrario."**
Es el único parámetro de preferencia, y por eso vale 0 en el caso base. Si se usa, tiene un significado cuantitativo (utilización $1+\beta_k$ veces menor) y lo declara la Micro-red con un motivo. Todas las garantías de energía valen para cualquier $\beta_k$, porque dependen solo de las cotas.

**P9. "$F_k$ cambia en el tiempo. ¿No invalida eso la optimización?"**
No. El problema se resuelve en cada instante con los $F_k$ vigentes. Es un mapa estático, sin dinámica propia. $F_k$ cambia lento (se actualiza cada 30 a 60 s) y el reparto es continuo en $F_k$ mientras $F_k>0$, así que no hay saltos.

### Sobre si funciona

**P10. "Si el reparto es no lineal por las saturaciones, ¿no cambia la dinámica del PI?"**
No. La restricción de igualdad hace que la suma de los aportes sea siempre exactamente $\Delta P_\phi$. El PI ve la misma planta de ganancia uno que con α fijo. Lo que falta validar en PLECS es que los IC tengan dinámicas parecidas; si no, el efecto es de segundo orden, porque $T_{\mathrm{IC}}\ll1/K_i$.

**P11. "¿Y si el PI pide más de lo que la fase puede dar?"**
El PI está saturado en $[-F^{\downarrow}_\phi,F^{\uparrow}_\phi]$, así que el problema siempre es factible. El desbalance que exceda $F_\phi$ no se corrige, y eso es un límite físico, no del método. Lo que sí está abierto es la coordinación entre fases cuando una satura: lo vi en la simulación del 27-nov y lo trato aparte.

**P12. "¿Qué pasa si una Micro-red tiene $F_k=0$?"**
Su cota es cero y no participa. En la implementación se usa $F_k\leftarrow\max(F_k,\varepsilon)$ para no dividir por cero.

**P13. "¿Es óptimo en el tiempo? ¿No convendría guardar energía para más tarde?"**
No es óptimo en el tiempo, y no pretende serlo. Optimiza en el instante; la energía entra solo como cota a través de $F_k$ y $\Theta$. Decidir cuánta energía guardar para más tarde es tarea del terciario, que quedó como trabajo futuro. $\Theta$ es la forma de dar al lazo una noción mínima de duración sin convertirlo en un terciario.

**P14. "¿Puede calcularse en menos de 1 s?"**
Sí, con holgura. Es una ecuación escalar en $\lambda$ que se resuelve exacta en a lo más $N$ pasos, o por bisección con error conocido de antemano. Son microsegundos. Lo que limita el período es la medición y la comunicación, no el cálculo.

**P15. "¿Demuestra que nadie se vacía?"**
Sí, con un supuesto declarado. Si $W_k$ es solo energía de batería y el balance propio de la Micro-red no la descarga (S1), entonces $\dot W_k\ge-F_k\ge-W_k/\Theta$ y $W_k(t)\ge W_k(t_0)e^{-(t-t_0)/\Theta}>0$. Si $W_k$ incluye el pronóstico, la ventana móvil agrega un término y uso $\Theta=t_{\mathrm{fin}}-t$, con el que $W_k$ llega a cero recién en $t_{\mathrm{fin}}$. Está en el anexo B.

### La peor de todas

**P16. "Entonces, ¿por qué no ponemos $\alpha_k=F_k/F_\phi$ y listo?"**
Esa es exactamente mi propuesta de caso base, y es lo que voy a validar primero en PLECS. La formulación como optimización es la razón de por qué esa regla y no otra, y deja abiertas dos extensiones sin rehacer nada: las preferencias con $\beta_k$ y el consenso entre IC, donde la variable que se acuerda es justamente $\lambda_\phi$. Si usted considera que basta con la regla, con la optimización como justificación, la tesis queda igual de sólida y más simple.

> **Actitud:** si te empuja a simplificar, no lo vivas como un rechazo. Que la regla simple sea el caso particular de algo bien fundamentado es una fortaleza. Aceptar la simplificación con argumentos muestra que entiendes el problema mejor que defenderlo todo.

---

## 6. Orden sugerido para exponerlo (3 a 4 minutos)

1. "Hay infinitos repartos válidos; las restricciones aseguran lo físico; el costo solo elige" (paso 1).
2. "Cuadrático porque es único, continuo y monótono; el lineal salta" (paso 2).
3. "Requisito: nadie llega a su límite antes; la fase actúa como una batería equivalente" (paso 3).
4. "De ese requisito sale $c_k=1/F_k$: es el único que lo cumple" (paso 4).
5. "Es la regla de factores de participación del despacho clásico" (paso 5).
6. "$\beta_k$ agrega preferencias, en 0 por defecto; $\lambda$ es el precio de la fase" (pasos 6 y 7).
