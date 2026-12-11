# Reparto del lazo rápido (opción C): desarrollo a mano del problema, del lagrangiano y de las condiciones KKT

**Preparado:** 1-dic-2026, para la reunión del 2-dic con el profesor Espina.
**Base:** `lazo_rapido_opcion_C_paso_a_paso.md` (26-nov) y láminas del 2-dic. Se mantiene su notación.
**Estado:** la matemática del reparto (secciones 1 a 6) es estándar y está verificada contra la literatura. La sección 7 corrige la demostración del Teorema 2 de la pauta del 26-nov, que no es válida tal como está escrita. La sección 9 separa lo comprobado de lo que falta probar.

---

## 0. Qué problema se resuelve y qué no

El lazo rápido de cada fase tiene dos tareas. El PI de fase decide **cuánto** corrige la fase, $\Delta P_\phi$. El reparto decide **quién** lo entrega, $\Delta P_k$ para cada Micro-red $k\in\mathcal N_\phi$. Este documento trata solo la segunda tarea. El reparto es un mapa estático: en cada instante recibe un número ($\Delta P_\phi$) y devuelve un vector ($\Delta P_k$). No tiene estados internos ni dinámica propia. Esto es lo que lo hace compatible con un período de 1 s, como se ve en la sección 8.

Convención de signo (23-nov): $\Delta P_k>0$ significa que el IC $k$ inyecta más hacia la red AC, es decir, que su Micro-red descarga.

---

## 1. Planteamiento del problema de optimización

### 1.1 Datos que entran

Para cada Micro-red $k$ de la fase $\phi$, en la dirección pedida (subida si $\Delta P_\phi\ge0$, bajada si $\Delta P_\phi<0$):

$$
F_k=\min\!\Big(\Pi_k,\ \frac{W_k}{\Theta}\Big)\ [\mathrm{kW}],\qquad \beta_k\ge0\ [\text{adim.}],\qquad c_k=\frac{1+\beta_k}{F_k}\ [1/\mathrm{kW}].
$$

$F_k$ es la potencia firme: la potencia constante que la Micro-red puede sostener durante $\Theta$ sin superar la holgura de su IC ($\Pi_k$) ni agotar la energía disponible ($W_k$). $\beta_k$ es un recargo declarado por la propia Micro-red. $c_k$ se justifica en la sección 2.

### 1.2 El problema

$$
\boxed{\ (\mathrm P_\phi):\quad \min_{\Delta P_1,\dots,\Delta P_N}\ J(\Delta P)=\sum_{k=1}^{N}\tfrac12\,c_k\,\Delta P_k^{2}\quad \text{s.a.}\quad \sum_{k=1}^{N}\Delta P_k=\Delta P_\phi,\qquad -F^{\downarrow}_k\le\Delta P_k\le F^{\uparrow}_k\ }
$$

Cada pieza responde una pregunta distinta, y conviene explicarlas por separado.

La **restricción de igualdad** dice que entre todas las Micro-redes deben entregar exactamente lo que pidió el PI. Garantiza que el PI ve una planta de ganancia uno: $e_\phi=d_\phi-\sum_k\Delta P_k=d_\phi-\Delta P_\phi$. Sin ella, el reparto alteraría la dinámica del lazo.

Las **cotas** dicen que ninguna Micro-red entrega más que su potencia firme. Son las que dan las garantías físicas (potencia del IC y energía de la batería). No vienen del costo: son requisitos.

El **objetivo** solo elige, entre los infinitos repartos que cumplen la igualdad y las cotas, cuál se prefiere. Es la única pieza que es una decisión de diseño, y por eso es la que hay que justificar (sección 2).

### 1.3 Clasificación del problema

$(\mathrm P_\phi)$ es un programa cuadrático (QP) con:
- objetivo separable y estrictamente convexo, porque su hessiano es $\nabla^2J=\mathrm{diag}(c_1,\dots,c_N)$ con todos los $c_k>0$;
- una restricción de igualdad afín;
- $2N$ restricciones de desigualdad afines (cotas de caja).

Esta clasificación es la que permite usar KKT como condición necesaria **y** suficiente (sección 3.1), y es la misma estructura del despacho económico clásico con límites de generación (Wood y Wollenberg, cap. 3) y del problema de *water-filling* de Boyd y Vandenberghe (ejemplo 5.2).

---

## 2. El criterio de la función de costo: de dónde sale cada expresión

### 2.1 Por qué cuadrática y no lineal

Con un costo lineal, $J=\sum_kc_k\Delta P_k$, el óptimo de un problema con cotas de caja está en un vértice: se usa la Micro-red más barata hasta saturarla, luego la siguiente (orden de mérito). La solución salta de vértice en vértice cuando $\Delta P_\phi$ cruza un umbral, y deja de ser única cuando dos costos empatan. Para un lazo de control eso significa referencias discontinuas a los IC.

Con un costo cuadrático estrictamente convexo, el minimizador es único y, como se demuestra en la sección 5, es una función continua y no decreciente de $\Delta P_\phi$. Esa es la razón de fondo. Las lecturas físicas (pérdidas $I^2R$, desgaste según la tasa de carga) son motivaciones cualitativas, no derivaciones: si el costo fuera de pérdidas, el coeficiente sería del orden de $R_k/V_k^2$, no $1/F_k$. **No conviene presentar $c_k$ como un costo de pérdidas.** Hay que presentarlo como lo que es: un criterio normativo de reparto.

### 2.2 Cómo se obtiene $c_k=1/F_k$: se deduce del requisito, no se supone

El razonamiento correcto va al revés de como suele presentarse. Primero se fija el **requisito** y después se busca el costo que lo produce.

**Requisito (utilización igual).** Ninguna Micro-red debe acercarse a su límite antes que las demás. Con la utilización $u_k=\Delta P_k/F_k$, esto es $u_1=u_2=\dots=u_N$, es decir, $\Delta P_k\propto F_k$.

**Proposición A.** Entre los costos cuadráticos separables sin término lineal, $J=\sum_k\tfrac12c_k\Delta P_k^2$, los únicos cuyo óptimo (sin cotas activas) cumple $\Delta P_k\propto F_k$ para todo $\Delta P_\phi$ son los de la forma $c_k=\kappa/F_k$, con $\kappa>0$ una constante común.

*Demostración.* Sin cotas activas, la condición de estacionariedad (sección 3.3) da $c_k\Delta P_k=\lambda$, o sea $\Delta P_k=\lambda/c_k$. Entonces $\Delta P_k/\Delta P_j=c_j/c_k$. Pedir $\Delta P_k/\Delta P_j=F_k/F_j$ para todo par equivale a $c_kF_k=c_jF_j=\kappa$ para todo $k,j$. ∎

La constante $\kappa$ no cambia el reparto; solo escala $\lambda$. Se elige $\kappa=1$ para que $\lambda$ quede adimensional y valga 1 justo cuando las Micro-redes saturan (sección 4.3).

**Lectura equivalente.** Sustituyendo $\Delta P_k=F_ku_k$:

$$
J=\sum_k\tfrac12\,\frac{1}{F_k}\,(F_ku_k)^2=\sum_k\tfrac12\,F_k\,u_k^2 .
$$

El objetivo es la suma de las utilizaciones al cuadrado, ponderadas por el tamaño de cada Micro-red. Minimizarlo con $\sum_kF_ku_k=\Delta P_\phi$ da utilización uniforme (es una media ponderada: el mínimo de $\sum w_ku_k^2$ con $\sum w_ku_k$ fijo está en $u_k$ constante).

### 2.3 Conexión con los factores de participación clásicos

En el despacho económico con costos $C_i(P_i)$, los factores de participación del AGC que mantienen el óptimo económico ante un cambio de demanda son

$$
\alpha_i=\frac{1/C_i''}{\sum_j1/C_j''},
$$

es decir, inversamente proporcionales a la segunda derivada del costo (Wood y Wollenberg, sección "Base point and participation factors"; Wollenberg, *Electric Power Engineering Handbook*, cap. de AGC). Para nuestro costo, $C_k''=c_k$, y por lo tanto

$$
\alpha_k=\frac{1/c_k}{\sum_j1/c_j}=\frac{F_k/(1+\beta_k)}{\sum_jF_j/(1+\beta_j)} .
$$

Con $\beta=0$ queda $\alpha_k=F_k/F_\phi$. **Este es el argumento más sólido ante el profesor:** la regla de la opción C es exactamente la regla clásica de factores de participación, aplicada a un costo cuya curvatura se eligió inversa a la potencia firme.

### 2.4 El recargo $\beta_k$

$c_k=(1+\beta_k)/F_k$ multiplica la curvatura por $1+\beta_k$. Sin cotas activas, la Micro-red $k$ queda con utilización $u_k=\lambda/(1+\beta_k)$, es decir, $1+\beta_k$ veces menor que las que no tienen recargo. $\beta_k$ es el único parámetro sin origen físico directo; por eso la regla de diseño es $\beta_k=0$ salvo un motivo declarado (por ejemplo, energía que pertenece al EV de un cliente).

### 2.5 Unidades

$[c_k]=1/\mathrm{kW}$, $[J]=\mathrm{kW}^2/\mathrm{kW}=\mathrm{kW}$, $[\lambda]=[c_k\Delta P_k]=$ adimensional. $J$ no tiene sentido económico ni energético por sí mismo; solo importa dónde está su mínimo.

---

## 3. El lagrangiano y las condiciones KKT, paso a paso

### 3.1 Por qué KKT es la herramienta correcta aquí

Para un problema convexo, las condiciones KKT son suficientes. Son además necesarias si se cumple alguna condición de calificación de restricciones. Cuando todas las restricciones son afines, como aquí, la calificación se cumple siempre (no hace falta ni siquiera la condición de Slater; Boyd y Vandenberghe, §5.2.3 y §5.5.3). Por lo tanto, en $(\mathrm P_\phi)$:

$$
\Delta P^\star\ \text{es óptimo}\iff \text{existen }\lambda,\ \mu^{+}_k\ge0,\ \mu^{-}_k\ge0\ \text{que cumplen KKT junto con }\Delta P^\star.
$$

Esta equivalencia es la que permite **resolver** el problema a mano a partir de las condiciones, y no solo verificar una solución.

### 3.2 Escritura del lagrangiano

Se reescriben las cotas en la forma estándar $h(x)\le0$:

$$
\Delta P_k-F^{\uparrow}_k\le0\quad(\text{multiplicador }\mu^{+}_k\ge0),\qquad -F^{\downarrow}_k-\Delta P_k\le0\quad(\text{multiplicador }\mu^{-}_k\ge0).
$$

La igualdad se escribe $\sum_k\Delta P_k-\Delta P_\phi=0$, con multiplicador $\lambda\in\mathbb R$ (sin signo, porque es igualdad). El lagrangiano es

$$
\mathcal L(\Delta P,\lambda,\mu^{+},\mu^{-})=\sum_k\tfrac12c_k\Delta P_k^2\;-\;\lambda\Big(\sum_k\Delta P_k-\Delta P_\phi\Big)\;+\;\sum_k\mu^{+}_k\big(\Delta P_k-F^{\uparrow}_k\big)\;+\;\sum_k\mu^{-}_k\big(-F^{\downarrow}_k-\Delta P_k\big).
$$

El signo menos delante de $\lambda$ es una elección de convención. Se elige así para que $\lambda$ resulte positivo cuando $\Delta P_\phi>0$ y se lea como el precio de un kW adicional (sección 3.5). Con signo más, todo es igual pero $\lambda$ cambia de signo.

### 3.3 Las cuatro condiciones KKT y qué significa cada una

**(K1) Estacionariedad.** Derivar $\mathcal L$ respecto de cada $\Delta P_k$ e igualar a cero:

$$
\frac{\partial\mathcal L}{\partial\Delta P_k}=c_k\Delta P_k-\lambda+\mu^{+}_k-\mu^{-}_k=0\qquad k=1,\dots,N.
$$

Lectura: el costo marginal de la Micro-red $k$, $c_k\Delta P_k$, es igual al precio común $\lambda$, corregido por el "empujón" de la cota que esté activa.

**(K2) Factibilidad primal.** $\sum_k\Delta P_k=\Delta P_\phi$ y $-F^{\downarrow}_k\le\Delta P_k\le F^{\uparrow}_k$. Es pedir que la solución cumpla las restricciones.

**(K3) Factibilidad dual.** $\mu^{+}_k\ge0$, $\mu^{-}_k\ge0$. Una cota solo puede "empujar hacia adentro", nunca "tirar hacia afuera".

**(K4) Holgura complementaria.**

$$
\mu^{+}_k\big(\Delta P_k-F^{\uparrow}_k\big)=0,\qquad \mu^{-}_k\big(-F^{\downarrow}_k-\Delta P_k\big)=0 .
$$

Lectura: si una cota no está activa (hay holgura), su multiplicador es cero; si el multiplicador es positivo, la cota está activa. Las dos cosas no pueden ser estrictas a la vez.

### 3.4 Resolución por casos (lo que se hace a mano)

Se fija $\lambda$ y se analiza cada Micro-red por separado. Como $F^{\downarrow}_k,F^{\uparrow}_k>0$, a lo más una de las dos cotas puede estar activa, y hay tres casos.

**Caso 1: ninguna cota activa**, $-F^{\downarrow}_k<\Delta P_k<F^{\uparrow}_k$. Por (K4), $\mu^{+}_k=\mu^{-}_k=0$. Por (K1):

$$
\Delta P_k=\frac{\lambda}{c_k}=\lambda\,\frac{F_k}{1+\beta_k}.
$$

Este caso es consistente solo si $-F^{\downarrow}_k<\lambda/c_k<F^{\uparrow}_k$.

**Caso 2: cota superior activa**, $\Delta P_k=F^{\uparrow}_k$. Por (K4), $\mu^{-}_k=0$. Por (K1), $\mu^{+}_k=\lambda-c_kF^{\uparrow}_k$, y por (K3) debe ser $\ge0$. Este caso es consistente solo si $\lambda/c_k\ge F^{\uparrow}_k$.

**Caso 3: cota inferior activa**, $\Delta P_k=-F^{\downarrow}_k$. Por (K4), $\mu^{+}_k=0$. Por (K1), $\mu^{-}_k=-c_kF^{\downarrow}_k-\lambda$, que debe ser $\ge0$. Consistente solo si $\lambda/c_k\le-F^{\downarrow}_k$.

Los tres casos cubren la recta de $\lambda/c_k$ sin solaparse, así que se resumen en una sola expresión:

$$
\boxed{\ \Delta P_k(\lambda)=\mathrm{sat}_{[-F^{\downarrow}_k,\ F^{\uparrow}_k]}\!\Big(\frac{\lambda}{c_k}\Big)=\min\!\Big(F^{\uparrow}_k,\ \max\!\big(-F^{\downarrow}_k,\ \lambda/c_k\big)\Big)\ }
$$

Falta determinar $\lambda$. Se usa la única condición que acopla a las Micro-redes, la igualdad de (K2):

$$
g(\lambda):=\sum_k\Delta P_k(\lambda)=\Delta P_\phi .
$$

Esta es una ecuación escalar en una incógnita. Todo el problema de $N$ variables se redujo a encontrar un número.

### 3.5 Qué significa cada multiplicador (interpretación de sensibilidad)

Sea $J^\star(\Delta P_\phi)$ el costo óptimo. El teorema de sensibilidad (Boyd y Vandenberghe, §5.6) da

$$
\frac{dJ^\star}{d\Delta P_\phi}=\lambda .
$$

$\lambda$ es lo que aumenta el costo óptimo si el PI pide un kW más: el **costo marginal de la fase** o precio sombra del balance. En el óptimo, toda Micro-red no saturada tiene costo marginal $c_k\Delta P_k=\lambda$. Es el principio de **igual costo incremental** del despacho económico: si una Micro-red tuviera un costo marginal menor que otra, convendría pedirle un poco más a la primera y un poco menos a la segunda, y el costo bajaría.

$\mu^{+}_k$ es lo que bajaría el costo óptimo si se relajara en un kW la cota superior de la Micro-red $k$. En el caso 2, $\mu^{+}_k=\lambda-c_kF^{\uparrow}_k$: la diferencia entre el precio que la fase está pagando y el costo marginal al que la Micro-red $k$ quedó detenida. Si $\mu^{+}_k>0$, la fase "querría" más de esa Micro-red pero su potencia firme no lo permite.

### 3.6 Un detalle que suele preguntarse: las magnitudes ↑ y ↓

En rigor, el costo con recargos distintos por dirección es $\tfrac12c^{\uparrow}_k\Delta P_k^2$ si $\Delta P_k\ge0$ y $\tfrac12c^{\downarrow}_k\Delta P_k^2$ si $\Delta P_k<0$. Esta función es convexa y derivable en cero (ambas ramas tienen derivada nula ahí), así que todo lo anterior sigue valiendo. Además, como $\Delta P_k(\lambda)$ tiene el signo de $\lambda$ para toda $k$, **todas las Micro-redes se mueven en la misma dirección que $\Delta P_\phi$**. Por eso es correcto usar solo las magnitudes ↑ cuando $\Delta P_\phi\ge0$ y solo las ↓ cuando $\Delta P_\phi<0$. El reparto nunca pone a una Micro-red a cargar mientras otra descarga para la misma fase.

---

## 4. La función $g(\lambda)$ y el cálculo de $\lambda$

### 4.1 Propiedades de $g$

Cada $\Delta P_k(\lambda)$ es continua, no decreciente y lineal por tramos, con pendiente $1/c_k$ entre los quiebres y pendiente cero fuera de ellos. Su suma $g(\lambda)$ hereda las tres propiedades. Además $g(0)=0$, y $g$ va de $-F^{\downarrow}_\phi$ a $F^{\uparrow}_\phi$. Por el teorema del valor intermedio, $g(\lambda)=\Delta P_\phi$ tiene solución **si y solo si** $-F^{\downarrow}_\phi\le\Delta P_\phi\le F^{\uparrow}_\phi$. Esa condición la garantiza la saturación del PI de fase: por eso la banda del PI es $[-F^{\downarrow}_\phi,F^{\uparrow}_\phi]$.

### 4.2 Unicidad

El vector $\Delta P^\star$ es único porque $J$ es estrictamente convexo. El multiplicador $\lambda$ es único mientras al menos una Micro-red esté sin saturar (en ese tramo $g$ es estrictamente creciente). En el caso extremo $\Delta P_\phi=F^{\uparrow}_\phi$, con todas saturadas, cualquier $\lambda\ge\max_k(1+\beta_k)$ satisface KKT; el reparto sigue siendo único, pero el precio no. En la implementación basta con reportar $\lambda=\max_k(1+\beta_k)$ en ese caso.

### 4.3 Precio de saturación

La Micro-red $k$ satura cuando $\lambda/c_k=F_k$, es decir, en

$$
\bar\lambda_k=c_kF_k=1+\beta_k .
$$

El precio de saturación no depende de $F_k$. Con $\beta=0$, **todas** las Micro-redes saturan a la vez, en $\lambda=1$, y eso ocurre exactamente cuando $\Delta P_\phi=F_\phi$.

### 4.4 Consecuencia honesta: con $\beta=0$ no hay *water-filling*

Si todas las Micro-redes tienen $\beta_k=0$, ninguna cota se activa antes de que se activen todas. En todo el rango factible vale el caso 1, y el problema tiene la solución cerrada

$$
\lambda=\frac{\Delta P_\phi}{F_\phi},\qquad \Delta P_k=\frac{F_k}{F_\phi}\,\Delta P_\phi ,
$$

que es la opción B. La maquinaria de KKT con cotas, la bisección y el *water-filling* **solo trabajan cuando algún $\beta_k>0$**. Esto no es un defecto, pero hay que decirlo así ante el profesor: con $\beta=0$, la optimización no calcula nada que no se obtenga con una regla proporcional. Lo que aporta es (i) la justificación de esa regla como óptimo de un criterio declarado, (ii) el precio $\lambda_\phi$ como resumen hacia arriba y como variable de consenso, y (iii) la extensión a preferencias ($\beta_k$) sin cambiar la estructura.

### 4.5 Dos maneras de calcular $\lambda$

**Exacta por tramos (recomendada a mano y en el C-Script).** Se ordenan los $\bar\lambda_k$ de menor a mayor. Se prueba el tramo $[\bar\lambda_{(m)},\bar\lambda_{(m+1)}]$: las Micro-redes con $\bar\lambda_k\le\bar\lambda_{(m)}$ están saturadas (conjunto $\mathcal S$) y aportan $F_k$; el resto aporta $\lambda/c_k$. Despejando de $g(\lambda)=\Delta P_\phi$:

$$
\lambda=\frac{\Delta P_\phi-\sum_{k\in\mathcal S}F_k}{\sum_{k\notin\mathcal S}1/c_k} .
$$

Si el $\lambda$ obtenido cae dentro del tramo, es la solución; si no, se pasa al siguiente. Termina en a lo más $N$ pasos, y es exacta (sin error de iteración).

**Bisección.** Se busca en $[0,\max_k(1+\beta_k)]$. Como $g$ es monótona y continua, el error en $\lambda$ después de $n$ iteraciones es a lo más $\max_k(1+\beta_k)/2^n$. Con $n=30$ y $\beta_{\max}=3$: $4/2^{30}\approx4\cdot10^{-9}$. La convergencia está garantizada y su velocidad se conoce de antemano.

---

## 5. Propiedades que se deducen de KKT

**P1 (conservación).** Si $|\Delta P_\phi|\le F_\phi$, entonces $\sum_k\Delta P_k=\Delta P_\phi$ exactamente. Es la igualdad de (K2), que es factible por 4.1. El α efectivo $\alpha_k=\Delta P_k/\Delta P_\phi$ siempre suma 1, y la planta que ve el PI no cambia.

**P2 (existencia y unicidad).** Secciones 4.1 y 4.2.

**P3 (continuidad y monotonía).** $\lambda(\Delta P_\phi)$ es la inversa de una función continua, no decreciente y estrictamente creciente en su rango útil, así que es continua y no decreciente. Componiendo con $\Delta P_k(\lambda)$, cada $\Delta P_k$ es continua y no decreciente en $\Delta P_\phi$: si el PI pide más, ninguna Micro-red entrega menos y ninguna referencia salta.

**P4 (mismo sentido).** Sección 3.6: todas las Micro-redes corrigen en el sentido de $\Delta P_\phi$.

---

## 6. Ejemplo para hacer a mano (fase $a$ del 23-nov)

Datos: $F=2{,}5/0{,}5/0{,}5$ kW, $\beta=0/0/1$. Entonces $c=0{,}4/2{,}0/4{,}0$ kW⁻¹, $1/c=2{,}5/0{,}5/0{,}25$ kW y $\bar\lambda=1/1/2$.

**Pedido $\Delta P_a=1{,}5$ kW.** Se prueba "nadie saturado": $\lambda=1{,}5/(2{,}5+0{,}5+0{,}25)=1{,}5/3{,}25=0{,}4615$. Es menor que 1, así que el tramo es correcto. $\Delta P=1{,}154/0{,}231/0{,}115$ kW, que suma 1,500. Todos los $\mu$ son cero. Verificación de (K1): $c_k\Delta P_k=0{,}4\cdot1{,}154=2\cdot0{,}231=4\cdot0{,}115=0{,}46=\lambda$. Utilizaciones $u=0{,}46/0{,}46/0{,}23$: la Micro-red 3, con $\beta_3=1$, va a la mitad del ritmo relativo.

**Pedido $\Delta P_a=3{,}4$ kW.** "Nadie saturado" daría $\lambda=3{,}4/3{,}25=1{,}046>1$: fuera del tramo. Se prueba $\mathcal S=\{1,2\}$: $\lambda=(3{,}4-2{,}5-0{,}5)/0{,}25=1{,}6$, que está en $[1,2]$: correcto. $\Delta P=2{,}5/0{,}5/0{,}4$ kW. Multiplicadores: $\mu^{+}_1=\lambda-c_1F_1=1{,}6-1=0{,}6$, $\mu^{+}_2=0{,}6$, $\mu^{+}_3=0$. Lectura: la fase está pagando 1,6 por el último kW, que sale de la Micro-red "cara"; si la Micro-red 1 pudiera dar un kW más, el costo bajaría 0,6 por kW.

Conviene hacer este ejemplo en la pizarra: muestra los tres casos de KKT, el cálculo por tramos y la interpretación de los multiplicadores con números simples.

---

## 7. Corrección necesaria: el Teorema 2 de la pauta no vale tal como está escrito

### 7.1 Dónde falla

La pauta del 26-nov y la lámina del anexo B dicen: $\dot W_k=-\Delta P_k\ge-F_k\ge-W_k/\Theta$, luego $W_k(t)\ge W_k(t_0)e^{-(t-t_0)/\Theta}$. La primera igualdad, $\dot W_k=-\Delta P_k$, solo es cierta si $W_k$ es la energía de la batería sobre su mínimo y la Micro-red no tiene otro intercambio. Pero en la pauta $W_k$ se define como

$$
W_k(t)=\big(E_{B,k}(t)-E^{\min}_{B,k}\big)+\int_t^{t+\Theta}\big(\hat P_{\mathrm{net},k}-P^{\ast}_k\big)d\tau-z\,\sigma_{E,k}(\Theta).
$$

Con el balance DC de la Micro-red, $\dot E_{B,k}=P_{\mathrm{net},k}-P^{\ast}_k-\Delta P_k$ (con $P_{\mathrm{net}}$ = generación menos carga propia). Derivando con la regla de Leibniz, la ventana móvil agrega dos términos:

$$
\dot W_k=-\Delta P_k+\underbrace{\big(P_{\mathrm{net},k}(t)-\hat P_{\mathrm{net},k}(t)\big)}_{\text{error de pronóstico}}+\underbrace{\big(\hat P_{\mathrm{net},k}(t+\Theta)-P^{\ast}_k\big)}_{\text{lo que entra por el borde de la ventana}} .
$$

El último término puede ser negativo y grande. Por ejemplo, a las 18 h con $\Theta=4$ h, la ventana va ganando horas nocturnas sin FV y con carga. Entonces $W_k$ puede caer más rápido que $W_k/\Theta$, y la cota exponencial no está garantizada. El profesor puede detectar esto con solo derivar.

### 7.2 Versión que sí se puede demostrar (ventana con fin fijo)

Con la variante $\Theta(t)=t_{\mathrm{fin}}-t$ que ya propone la pauta, la ventana es $[t,t_{\mathrm{fin}}]$ y su borde derecho no se mueve. Leibniz da

$$
\dot W_k=-\Delta P_k+\big(P_{\mathrm{net},k}(t)-\hat P_{\mathrm{net},k}(t)\big)-z\,\dot\sigma_{E,k}.
$$

**Teorema 2′.** Supuestos: pronóstico exacto en $[t_0,t_{\mathrm{fin}}]$, $\sigma_{E,k}$ no creciente en el tiempo (la incertidumbre que queda disminuye al acortarse la ventana), $F_k$ recalculado continuamente y $|\Delta P_k|\le F_k\le W_k/(t_{\mathrm{fin}}-t)$. Entonces

$$
\dot W_k\ge-\frac{W_k}{t_{\mathrm{fin}}-t}\quad\Longrightarrow\quad W_k(t)\ge W_k(t_0)\,\frac{t_{\mathrm{fin}}-t}{t_{\mathrm{fin}}-t_0}\ \ge0\quad\text{para }t\in[t_0,t_{\mathrm{fin}}].
$$

*Demostración.* Por comparación con $\dot y=-y/(t_{\mathrm{fin}}-t)$, cuya solución es $y(t)=y_0(t_{\mathrm{fin}}-t)/(t_{\mathrm{fin}}-t_0)$. ∎

La holgura llega a cero exactamente en $t_{\mathrm{fin}}$, nunca antes, y decrece a lo más linealmente. Con error de pronóstico, la conclusión vale salvo un término acotado por el error acumulado, que es justamente lo que cubre el colchón $z\sigma_{E,k}$.

**Para $\Theta$ fijo**, hay dos salidas honestas: (a) definir $W_k$ solo con la batería, $W_k=E_{B,k}-E^{\min}_{B,k}$, y tratar el balance propio previsto como parte de $P^{\ast}_k$, con lo que el teorema original vale si $P^{\ast}_k$ sigue el balance propio; o (b) enunciar el teorema solo para la batería y presentar el término de pronóstico como corrección heurística.

### 7.3 Dos detalles de implementación que afectan la garantía

El filtro paso bajo sobre $F_k$ (pauta §10.1) **no es conservador**: si $W_k$ baja, el $F_k$ filtrado queda atrasado y por un rato es mayor que $W_k/\Theta$. La solución es filtrar solo los costos $c_k$ y usar como cota $\min(F_k^{\text{filtrado}},F_k^{\text{instantáneo}})$.

La actualización cada $T_\alpha$ es un efecto menor. Durante un período, $W_k$ baja a lo más $F_kT_\alpha$, así que la cota se viola a lo más en una fracción $T_\alpha/\Theta$ ($60\ \mathrm s/4\ \mathrm h\approx0{,}4\,\%$). Se corrige descontando $F_kT_\alpha$ de $W_k$ al calcular $F_k$.

---

## 8. ¿Se puede usar en un lazo de 1 s? Factibilidad y convergencia

### 8.1 Versión centralizada por fase (la de la tesis base): sí, sin reservas

El reparto no es un algoritmo iterativo con dinámica: es la evaluación de un mapa estático en cada período. Con el método exacto por tramos, el costo es ordenar $N$ números y hacer a lo más $N$ divisiones; con bisección son 30 evaluaciones de $N$ saturaciones. Para $N=3$ a 5 eso son del orden de cien operaciones de punto flotante: microsegundos en cualquier procesador, y despreciable en un C-Script de PLECS. **La convergencia no es un tema**: el método exacto termina en $N$ pasos y la bisección tiene un error conocido de antemano ($\bar\lambda_{\max}/2^n$).

Lo que limita el período de 1 s no es el reparto, sino la medición de $P_{h,\phi}$ (necesita al menos un ciclo de 20 ms para promediar), la comunicación hacia los IC y la respuesta del IC ($T_{\mathrm{IC}}$). Tampoco hay interacción dinámica con el PI: por P1, la suma es siempre exactamente $\Delta P_\phi$, así que el PI ve la misma planta que con α fijo. El único supuesto es que los IC de una fase tengan dinámicas parecidas, que es lo que tiene que mostrar la prueba de desacople en PLECS.

### 8.2 Versión distribuida por consenso entre IC: factible, pero hay que demostrarlo

Aquí sí hay un problema de convergencia. Los algoritmos de consenso de costo incremental convergen geométricamente, con una tasa dada por el segundo valor propio de mayor módulo de la matriz de pesos, $\rho<1$. El número de iteraciones para un error $\varepsilon$ es del orden de $\ln(1/\varepsilon)/\ln(1/\rho)$. Con 3 IC que se comunican todos con todos y pesos $1/3$, $\rho=0$ y el promedio es exacto en una ronda. Con un grafo en línea, $\rho$ está entre 0,3 y 0,6, y se necesitan del orden de 10 a 30 rondas para $\varepsilon=10^{-3}$. Pero el consenso de $\lambda$ con estimación del desajuste (pauta §12.2) usa un paso $\eta$ pequeño por estabilidad, y en la literatura suele necesitar decenas o cientos de iteraciones. Con rondas de comunicación de 10 a 20 ms, eso cae en el orden de 0,2 a 1 s: justo en el límite del período del lazo.

Por eso la recomendación de la pauta (§12.3) es la correcta y conviene defenderla así. En la escala lenta ($T_\alpha$ de 30 a 60 s) los IC acuerdan por consenso de promedio el agregado $G_\phi=\sum_jF_j/(1+\beta_j)$, lo que sobra de tiempo. En la escala rápida, cada IC calcula localmente $\Delta P_k=\Delta P_\phi\,(F_k/(1+\beta_k))/G_\phi$, que es exacto mientras nadie sature, y la cabecera solo difunde $\Delta P_\phi$. Así el lazo de 1 s no depende de que el consenso converja dentro del período. Lo que queda por probar es que el error transitorio del consenso no desestabiliza el PI. Es una perturbación acotada a la entrada de la planta y el integrador la absorbe, pero hay que demostrarlo. **Ese es el aporte que el profesor puede orientar**, por su trabajo con IC como agentes de consenso.

---

## 9. Veredicto: ¿vale la pena invertir tiempo en esto?

**Comprobado.** Que el problema es un QP convexo con restricciones afines, que KKT es necesario y suficiente, la solución por saturación y la ecuación escalar en $\lambda$, que $\lambda$ es el precio sombra del balance y que la regla coincide con los factores de participación clásicos $\alpha_i\propto1/C_i''$. Es material de libro (Boyd y Vandenberghe §5.5 y ej. 5.2; Wood y Wollenberg cap. 3) y no está en riesgo. También está comprobado que el cálculo centralizado es instantáneo frente a 1 s.

**Corregido aquí.** El Teorema 2 con ventana móvil no vale con la definición actual de $W_k$; vale en la versión de fin fijo (7.2) o con $W_k$ solo de batería.

**Por demostrar.** Que el consenso distribuido no desestabiliza el PI, y que en PLECS los IC con dinámicas distintas no alteran la respuesta del PI.

**No lo resuelve el reparto.** El hallazgo del 27-nov (cuando una fase satura, los PI de las otras dos integran hasta $-F^{\downarrow}$ y $\sum_\phi\Delta P_\phi$ deriva) es un problema del PI entre fases, no del reparto dentro de la fase. Se trata aparte.

**Recomendación de tiempo.** La parte de KKT ocupa de una a dos páginas de la tesis y ya está hecha. No conviene invertir más en solvers ni variantes: el valor está en defender bien el criterio (sección 2.2 y 2.3), corregir el teorema (sección 7) y mostrar en PLECS el desacople y las garantías. Si el profesor considera que $\beta_k$ no se usará, se presenta B con su interpretación de optimización en una lámina, y el KKT completo pasa al anexo.

### Preguntas para hacerle al profesor

1. ¿Acepta el criterio de utilización igual como requisito, y por lo tanto $c_k=1/F_k$ como consecuencia (Proposición A), o prefiere un costo con significado físico (pérdidas, degradación)?
2. ¿Prefiere el Teorema 2′ con ventana de fin fijo, o $W_k$ solo de batería con $\Theta$ fijo?
3. ¿El consenso entre IC entra en el alcance de la tesis o queda como trabajo futuro? Si entra, ¿con la arquitectura de dos escalas (consenso lento de $G_\phi$ y cálculo local rápido)?

---

## Referencias

- S. Boyd, L. Vandenberghe, *Convex Optimization*, Cambridge Univ. Press, 2004, §5.2.3 (Slater y restricciones afines), §5.5.3 (KKT para problemas convexos), §5.6 (sensibilidad), ejemplo 5.2 (*water-filling*). https://web.stanford.edu/~boyd/cvxbook/
- A. J. Wood, B. F. Wollenberg, G. B. Sheblé, *Power Generation, Operation and Control*, 3.ª ed., Wiley, 2014, cap. 3 (despacho económico, método λ, "Base point and participation factors").
- B. F. Wollenberg, "Power System Operation and Control," en *The Electric Power Engineering Handbook*, CRC Press: factores de participación proporcionales al inverso de la segunda derivada del costo.
- V. Kekatos, *Power System Operation and Control*, lecture 5 (despacho económico, igual costo incremental con límites), Purdue Univ. https://engineering.purdue.edu/~kekatos/psoc/lecture5.pdf
- D. P. Palomar, J. R. Fonollosa, "Practical algorithms for a family of waterfilling solutions," *IEEE Trans. Signal Process.*, vol. 53, no. 2, pp. 686–695, 2005.
- Z. Zhang, M.-Y. Chow, "Convergence analysis of the incremental cost consensus algorithm under different communication network topologies in a smart grid," *IEEE Trans. Power Syst.*, vol. 27, no. 4, pp. 1761–1768, 2012.
- F. Li et al., "Distributed consensus based algorithm for economic dispatch in a microgrid," *IEEE Trans. Smart Grid*, 2018, doi:10.1109/TSG.2018.2833108 (convergencia gobernada por el segundo valor propio).
- E. Espina, R. Cárdenas-Dobson, J. W. Simpson-Porco, D. Sáez, M. Kazerani, "A consensus-based secondary control strategy for hybrid AC/DC microgrids with experimental validation," *IEEE Trans. Power Electron.*, vol. 36, no. 5, pp. 5971–5984, 2021. https://www.control.utoronto.ca/~jwsimpson/papers/2020c.pdf
- E. Espina González, *Distributed Secondary Control of Hybrid ac/dc Microgrids*, tesis doctoral, Univ. of Waterloo, 2021. https://uwspace.uwaterloo.ca/handle/10012/17668

**Pendiente de verificar en la fuente:** el número de sección exacto de los factores de participación en la 3.ª edición de Wood y Wollenberg (la búsqueda lo ubica en el capítulo 3, pero no se leyó el texto), y los períodos de comunicación usados en los experimentos de Espina (no aparecen en los resúmenes; están en el PDF completo).
