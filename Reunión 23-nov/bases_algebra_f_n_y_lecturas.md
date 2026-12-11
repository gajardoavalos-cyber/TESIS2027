# Bases del álgebra de $f(n)$ y lecturas para el aporte de la tesis

Documento de estudio personal, 23-nov-2026. Complementa a `documento_formulacion_terciario_lazo_rapido.md` (sección 6.2) y al Anexo A de `laminas_reunion_23nov_v3.tex`. Aquí no se cambia nada de la formulación: se reconstruye desde cero la matemática que hay detrás de $f(n)$, se explicitan todas las herramientas que usa, se discuten sus supuestos y se propone un plan de lectura.

Todos los valores numéricos de este documento se comprobaron calculando la forma cerrada y la doble suma por separado (coinciden en todos los casos de la tabla de la sección 5).

---

## 0. Qué problema resuelve $f(n)$, en una frase

El terciario planifica cada 15 min, pero el pronóstico del desbalance $\hat D_\phi$ se equivoca en una cantidad $\xi_\phi$ en cada tramo. El lazo rápido corrige ese error en tiempo real y, al hacerlo, **gasta energía de las baterías** de las Micro-redes. La pregunta es: después de $n$ tramos, ¿cuánta energía puede haberse gastado "por sorpresa"? Esa energía es $\Delta t\sum_{i=1}^n \xi_i$, y $f(n)$ es el número que dice **cuánto crece la varianza de esa suma** cuando los errores no son independientes sino que se "arrastran" de un tramo al siguiente.

---

## 1. Herramientas previas (lo mínimo que hay que dominar)

### 1.1 Valor esperado, varianza y covarianza

Para una variable aleatoria $X$ con media $\mathbb E[X]=\mu$, la varianza mide su dispersión: $\mathrm{Var}(X)=\mathbb E[(X-\mu)^2]$, y la desviación estándar es $\sigma=\sqrt{\mathrm{Var}(X)}$, con las mismas unidades que $X$ (aquí kW).

Para dos variables, la covarianza mide si tienden a desviarse "hacia el mismo lado":

$$\mathrm{Cov}(X,Y)=\mathbb E\big[(X-\mu_X)(Y-\mu_Y)\big].$$

Si es positiva, cuando una está sobre su media la otra también tiende a estarlo. Si $X$ e $Y$ son independientes, la covarianza es cero. Normalizada, da la **correlación** $\rho=\mathrm{Cov}(X,Y)/(\sigma_X\sigma_Y)\in[-1,1]$.

Tres propiedades que se usan siempre (todas salen de que el valor esperado es lineal):

1. $\mathrm{Cov}(X,X)=\mathrm{Var}(X)$.
2. $\mathrm{Cov}(cX,Y)=c\,\mathrm{Cov}(X,Y)$ para una constante $c$; en particular $\mathrm{Var}(cX)=c^2\mathrm{Var}(X)$.
3. La covarianza es bilineal: $\mathrm{Cov}(X+Z,Y)=\mathrm{Cov}(X,Y)+\mathrm{Cov}(Z,Y)$.

### 1.2 La varianza de una suma (la idea central)

Aplicando la bilinealidad a $\sum_i\xi_i$ consigo misma:

$$\mathrm{Var}\Big(\sum_{i=1}^n\xi_i\Big)=\mathrm{Cov}\Big(\sum_i\xi_i,\sum_j\xi_j\Big)=\sum_{i=1}^n\sum_{j=1}^n\mathrm{Cov}(\xi_i,\xi_j).$$

Es decir, **la varianza de una suma es la suma de todos los elementos de la matriz de covarianzas** ($n\times n$). Esta es la única identidad de probabilidad que necesita toda la derivación. Dos casos límite dan la intuición:

- Si los $\xi_i$ son **independientes**, solo sobrevive la diagonal: $\mathrm{Var}=n\sigma^2$, la desviación crece como $\sqrt n$. Los errores se compensan parcialmente entre sí ("a veces me equivoco hacia arriba, a veces hacia abajo").
- Si son **idénticos** (correlación 1), todos los elementos valen $\sigma^2$: $\mathrm{Var}=n^2\sigma^2$, la desviación crece como $n$. No hay compensación: el error se repite.

$f(n)$ es lo que hay entre esos dos extremos.

### 1.3 La serie geométrica y su derivada

Para $a\neq1$:

$$\sum_{d=0}^{m}a^d=\frac{1-a^{m+1}}{1-a},\qquad\sum_{d=1}^{m}a^d=\frac{a(1-a^{m})}{1-a}.$$

Demostración en una línea: si $G=1+a+\dots+a^m$, entonces $aG=a+\dots+a^{m+1}$; restando, $(1-a)G=1-a^{m+1}$.

Esto es todo el "álgebra" que pide la forma cerrada. (El documento de formulación menciona la derivada de la serie para $\sum d\,a^d$; la derivación de la sección 3 evita ese paso reordenando la suma, que es más fácil de seguir y de defender.)

---

## 2. El modelo del error: AR(1)

### 2.1 Qué dice

$$\xi_i=a\,\xi_{i-1}+\eta_i,\qquad |a|<1,$$

donde $\eta_i$ es un "error nuevo" de media cero, independiente de todo lo anterior. En palabras: el error de este tramo es una fracción $a$ del error del tramo anterior más algo nuevo. Si el pronóstico subestimó la demanda a las 18:00, probablemente la siga subestimando a las 18:15. AR(1) significa "autorregresivo de orden 1": solo se mira un tramo hacia atrás.

### 2.2 Varianza estacionaria

"Estacionario" significa que la varianza no cambia de tramo en tramo: $\mathrm{Var}(\xi_i)=\sigma^2$ para todo $i$. Tomando varianza a ambos lados del modelo, y como $\eta_i$ es independiente de $\xi_{i-1}$:

$$\sigma^2=a^2\sigma^2+\sigma_\eta^2\quad\Longrightarrow\quad\sigma_\eta^2=\sigma^2(1-a^2).$$

Consecuencia física: con $a=0{,}8$, solo el $1-0{,}64=36\,\%$ de la varianza de cada tramo es información nueva; el $64\,\%$ es arrastre. Además se ve por qué hace falta $|a|<1$: si $a=1$ no existe $\sigma_\eta^2>0$ que mantenga la varianza constante (el proceso es una caminata aleatoria y su varianza crece sin límite).

### 2.3 Covarianza a distancia $d$

Se multiplica el modelo por $\xi_{i-d}$ (con $d\ge1$) y se toma valor esperado. Como $\eta_i$ es posterior a $\xi_{i-d}$, su covarianza es cero:

$$\mathrm{Cov}(\xi_i,\xi_{i-d})=a\,\mathrm{Cov}(\xi_{i-1},\xi_{i-d})+0.$$

Cada paso hacia atrás multiplica por $a$; aplicándolo $d$ veces se llega a $\mathrm{Cov}(\xi_{i-d},\xi_{i-d})=\sigma^2$. Por lo tanto

$$\boxed{\mathrm{Cov}(\xi_i,\xi_j)=\sigma^2a^{|i-j|}}$$

La correlación entre dos tramos decae geométricamente con la distancia: con $a=0{,}8$ vale $1;\,0{,}8;\,0{,}64;\,0{,}51;\,0{,}41;\dots$ La "memoria" del error dura unos pocos tramos.

---

## 3. Derivación de $f(n)$ paso a paso

### 3.1 La matriz y el conteo por diagonales

Juntando 1.2 y 2.3:

$$\mathrm{Var}\Big(\sum_{i=1}^n\xi_i\Big)=\sigma^2\sum_{i=1}^n\sum_{j=1}^na^{|i-j|}\equiv\sigma^2 f(n).$$

**Definición:** $f(n)$ es la suma de todos los elementos de la matriz $[a^{|i-j|}]_{n\times n}$. Para $n=4$:

$$\begin{pmatrix}1&a&a^2&a^3\\a&1&a&a^2\\a^2&a&1&a\\a^3&a^2&a&1\end{pmatrix}$$

Los elementos con el mismo valor están en la misma diagonal. La diagonal principal ($d=0$) tiene $n$ unos. A distancia $d\ge1$ hay **dos** diagonales (una sobre y otra bajo la principal), cada una con $n-d$ elementos iguales a $a^d$. Entonces

$$f(n)=n+2\sum_{d=1}^{n-1}(n-d)\,a^d.\tag{forma de suma}$$

Para $n=4$: $f(4)=4+2(3a+2a^2+a^3)$; con $a=0{,}8$, $f(4)=4+2(2{,}4+1{,}28+0{,}512)=12{,}384$.

### 3.2 Forma cerrada

Llamemos $S=\sum_{d=1}^{n-1}(n-d)a^d$. El truco es notar que el coeficiente $(n-d)$ **cuenta** cuántos enteros $j$ cumplen $d\le j\le n-1$. Entonces se puede escribir $S$ como una doble suma y cambiar el orden:

$$S=\sum_{d=1}^{n-1}\ \sum_{j=d}^{n-1}a^d=\sum_{j=1}^{n-1}\ \sum_{d=1}^{j}a^d.$$

(Es contar los mismos puntos de una grilla triangular, primero por columnas y luego por filas.)

La suma interior es geométrica (sección 1.3):

$$\sum_{d=1}^{j}a^d=\frac{a(1-a^j)}{1-a}.$$

Sumando en $j$:

$$S=\frac{a}{1-a}\sum_{j=1}^{n-1}(1-a^j)=\frac{a}{1-a}\Big[(n-1)-\frac{a(1-a^{n-1})}{1-a}\Big].$$

Denominador común $(1-a)$ dentro del corchete:

$$S=\frac{a}{(1-a)^2}\Big[(n-1)(1-a)-a+a^n\Big]=\frac{a}{(1-a)^2}\Big[n(1-a)-(1-a^n)\Big].$$

(Verificación del corchete: $(n-1)(1-a)-a+a^n=n-na-1+a-a+a^n=n(1-a)-1+a^n$.)

Finalmente $f=n+2S$:

$$f(n)=n+\frac{2an}{1-a}-\frac{2a(1-a^n)}{(1-a)^2}=n\,\frac{(1-a)+2a}{1-a}-\frac{2a(1-a^n)}{(1-a)^2}$$

$$\boxed{f(n)=\frac{n(1+a)}{1-a}-\frac{2a(1-a^n)}{(1-a)^2}}$$

### 3.3 Una tercera forma: recursiva (útil para programar y para intuir)

Al pasar de $n-1$ a $n$ tramos, la matriz gana una fila y una columna: un 1 en la esquina y dos copias de $a,a^2,\dots,a^{n-1}$. Por lo tanto

$$f(n)=f(n-1)+1+2\sum_{d=1}^{n-1}a^d=f(n-1)+1+\frac{2a(1-a^{n-1})}{1-a},\qquad f(1)=1.$$

Lectura física: cada tramo nuevo aporta su propia varianza (el 1) **más** dos veces su covarianza con todos los tramos anteriores. Cuando $n$ es grande, ese incremento tiende a $1+\frac{2a}{1-a}=\frac{1+a}{1-a}$, que es la pendiente del crecimiento lineal (sección 4.2).

---

## 4. Cómo leer el resultado

### 4.1 Comprobaciones que conviene hacer a mano

| Caso | Resultado | Lectura |
|---|---|---|
| $n=1$ | $f=1$ | un solo tramo: la varianza es $\sigma^2$ |
| $n=2$ | $f=2(1+a)$ | $\mathrm{Var}(\xi_1+\xi_2)=2\sigma^2+2\sigma^2a$ |
| $a=0$ | $f=n$ | errores independientes; desviación $\propto\sqrt n$ |
| $a\to1$ | $f\to n^2$ | error que se repite; desviación $\propto n$ |
| $a<0$ | $f<n$ | errores que se alternan de signo y se compensan |

Nota sobre $a\to1$: la forma cerrada tiene $0/0$ en $a=1$ y **no se puede evaluar directamente**; el límite se obtiene de la forma de suma: con $a=1$ todos los elementos de la matriz valen 1, así que $f=n^2$. En la práctica, si el $\hat a$ estimado queda muy cerca de 1 (digamos $>0{,}99$), conviene calcular $f$ con la recursión o con la doble suma para evitar errores numéricos por cancelación.

### 4.2 Los dos términos

$$f(n)=\underbrace{\frac{n(1+a)}{1-a}}_{\text{régimen permanente}}-\underbrace{\frac{2a(1-a^n)}{(1-a)^2}}_{\text{corrección de arranque}}$$

El primer término crece linealmente con $n$, con pendiente $\frac{1+a}{1-a}$. El segundo se estabiliza en $\frac{2a}{(1-a)^2}$ cuando $n$ crece: refleja que los primeros tramos todavía no tienen "pasado" con el cual correlacionarse. Por eso, para $n$ grande:

$$f(n)\approx n\,\frac{1+a}{1-a},\qquad \sqrt{f(n)}\approx\sqrt n\,\sqrt{\frac{1+a}{1-a}}.$$

Con $a=0{,}8$, $\frac{1+a}{1-a}=9$: **la varianza del error acumulado es unas 9 veces la que tendría si los errores fueran independientes**, y la desviación estándar unas 3 veces.

> **Ojo con una frase de la lámina A.4.** Dice "el error acumulado vale como $n/9$ tramos independientes". Eso es correcto para otra pregunta (cuánta *información* tienen $n$ datos correlacionados al estimar un promedio: el llamado *tamaño muestral efectivo*, $n_{\text{ef}}\approx n/9$), pero para la energía acumulada la lectura correcta es la contraria: la suma tiene la varianza de **$9n$** tramos independientes. Sugiero reescribirla como "el error acumulado tiene la varianza de $9n$ tramos independientes: la desviación es 3 veces mayor que si los errores se compensaran".

### 4.3 De $f(n)$ al margen de energía

El error de energía de la fase tras $n$ tramos es $\Delta t\sum_i\xi_i$, cuya desviación estándar es (propiedad 2 de la sección 1.1)

$$\sigma_{E,\phi}(n)=\sigma_\phi\,\Delta t\,\sqrt{f(n)}\quad[\text{kWh}].$$

Si la suma es aproximadamente gaussiana, cubrirla con probabilidad $1-\varepsilon$ exige $z=\Phi^{-1}(1-\varepsilon)$ desviaciones; sumando el término $m$ por lo que el promedio de 15 min no ve, se obtiene el margen del documento de formulación:

$$Z_\phi(t)=\big(z\,\sigma_\phi\sqrt{f(t+1)}+m\big)\Delta t,$$

y a la Micro-red $k$ le corresponde $\alpha_kZ_\phi(t)$ por la política afín.

---

## 5. Valores de referencia (comprobados)

| $a$ | $\frac{1+a}{1-a}$ | $f(4)$ (1 h) | $\sqrt{f(4)}$ | $\sqrt{f(8)}$ (2 h) | $\sqrt{f(16)}$ (4 h) |
|---|---|---|---|---|---|
| $-0{,}5$ | 0,33 | 1,75 | 1,32 | 1,76 | 2,40 |
| $0$ | 1 | 4,00 | 2,00 | 2,83 | 4,00 |
| $0{,}5$ | 3 | 8,25 | 2,87 | 4,47 | 6,63 |
| $0{,}8$ | 9 | 12,38 | 3,52 | 6,22 | 10,25 |
| $0{,}95$ | 39 | 15,03 | 3,88 | 7,50 | 14,09 |

La tabla muestra la **sensibilidad a $a$**: a 4 h, pasar de $a=0{,}8$ a $a=0{,}95$ aumenta el margen en un 37 % ($14{,}09/10{,}25$). Por eso la estimación de $a$ es tan importante como la de $\sigma$ (sección 6.3).

---

## 6. Consideraciones y supuestos (lo que hay que poder defender)

Esta sección distingue qué es **exacto** (se deriva sin aproximaciones) de qué es **supuesto de modelación** (debe justificarse con datos o declararse como limitación).

### 6.1 Lo exacto

Dado que el error sigue un AR(1) estacionario con $|a|<1$, la fórmula de $f(n)$ es exacta: no hay aproximaciones en las secciones 2 y 3. La identidad de la sección 1.2 es válida para cualquier distribución, no solo la gaussiana.

### 6.2 Supuestos de modelación, uno por uno

**(a) Media cero.** Si el pronóstico tiene un sesgo $\mu\neq0$ (por ejemplo, subestima sistemáticamente la tarde), el error acumulado tiene media $n\mu$, que crece **linealmente** y no con $\sqrt{f}$. El sesgo no se cubre con margen: se corrige en el pronóstico (restando el sesgo histórico por hora) antes de estimar $\sigma$ y $a$. Conviene verificar en los datos que, tras la corrección, la media por hora es estadísticamente cero.

**(b) Estructura AR(1).** Es un supuesto, no un hecho. Se verifica mirando la función de autocorrelación (ACF) empírica de los errores históricos: si decae aproximadamente como $a^d$ en los primeros rezagos, AR(1) es razonable. Si decae más lento (por ejemplo, por un componente de error que dura todo el día), AR(1) **subestima** $f(n)$ para horizontes largos. Alternativa robusta que no depende del modelo: usar directamente la doble suma $\sum_i\sum_j\hat\rho(|i-j|)$ con las autocorrelaciones empíricas $\hat\rho(d)$. Esto es exactamente lo que en series de tiempo se llama *varianza de largo plazo* (ver lecturas A3 y A4).

**(c) Varianza constante.** Con $\sigma_\phi$ que cambia con la hora del día, la fórmula general es la doble suma ponderada del documento de formulación, $\sigma^2_E=\Delta t^2\sum_i\sum_j\sigma_i\sigma_ja^{|i-j|}$. Sigue siendo un número que se calcula fuera del LP, así que no rompe la linealidad.

**(d) Gaussianidad de la suma.** El paso de $\sigma_E$ a "$z\,\sigma_E$ cubre el $1-\varepsilon$" supone que la suma es gaussiana. Hay un argumento a favor: la suma de muchos errores con memoria corta tiende a ser gaussiana (teorema central del límite para procesos dependientes), aunque cada error no lo sea. Pero con pocos tramos o colas pesadas puede fallar. Las alternativas ya identificadas en el documento de formulación son el cuantil empírico (pide mucha historia, porque hay que formar sumas de $n$ tramos) o Chebyshev/distribucionalmente robusto (más conservador).

**(e) Restricción de probabilidad por tramo, no conjunta.** La formulación exige que el margen alcance con probabilidad $1-\varepsilon$ **en cada tramo por separado**. Eso no garantiza que alcance en **todos** los tramos del horizonte a la vez: la probabilidad de fallar en alguno puede ser mayor que $\varepsilon$ (por la cota de Bonferroni, como mucho $T\varepsilon$; en la práctica bastante menos, porque los eventos están muy correlacionados). Esto no es un error, es una elección estándar (restricciones de probabilidad *individuales* frente a *conjuntas*) que conviene declarar explícitamente. Mitiga el efecto que el terciario re-planifique cada 15 min con el SoC medido (sección 6.4 del documento de formulación).

**(f) Separar el error de la fase y el de la Micro-red.** Ya está discutido en la sección 6.3 del documento de formulación: si son independientes, sumar márgenes es conservador frente a sumar varianzas. Ambas formas son lineales con $\alpha_k$ fijo.

### 6.3 Estimación de $\sigma$ y $a$ desde los datos

Con la serie histórica de errores $\xi_1,\dots,\xi_N$ (por fase y, si se quiere, por hora):

$$\hat\sigma^2=\frac1N\sum_i(\xi_i-\bar\xi)^2,\qquad\hat a=\hat\rho(1)=\frac{\sum_{i=2}^{N}(\xi_i-\bar\xi)(\xi_{i-1}-\bar\xi)}{\sum_{i=1}^N(\xi_i-\bar\xi)^2}.$$

Dos cuidados. Primero, $\hat a$ tiene incertidumbre propia (su error estándar aproximado es $\sqrt{(1-a^2)/N}$), y por la sensibilidad de la sección 5 conviene reportar el margen con $\hat a$ y con un valor pesimista (por ejemplo, el límite superior de su intervalo de confianza). Segundo, si se estima "por hora del día", cada hora tiene pocos datos: hay que decidir si $a$ se estima global y solo $\sigma$ por hora, que es lo más defendible con poca historia.

### 6.4 Qué significa $f$ para el horizonte rodante

Como el terciario re-planifica cada 15 min con el SoC **medido**, el error ya ocurrido se "reinicia": en cada resolución solo el tramo en curso es crítico ($f(1)=1$, el margen coincide con $R\cdot\Delta t$). El crecimiento con $\sqrt{f(n)}$ sirve para que el **plan futuro** siga siendo alcanzable. De ahí las dos variantes (c-i) optimista y (c-ii) conservadora, cuya comparación en simulación es un resultado de la tesis.

---

## 7. Lecturas recomendadas, ordenadas por propósito

Primero se indica qué leer de cada texto y por qué se relaciona con el aporte. Las referencias del grupo A son de fundamento (para dominar el álgebra); las de los grupos B a E son las que sitúan el aporte en la literatura. Las marcadas con ✔ se verificaron en una búsqueda (autores, revista, año); los números de capítulo de los libros son orientativos y conviene confirmarlos en el índice de la edición que se consiga.

### Grupo A — Fundamentos de probabilidad y series de tiempo (para $f(n)$)

**A1. R. J. Hyndman y G. Athanasopoulos, *Forecasting: Principles and Practice*, 3.ª ed. OTexts, 2021. Gratis en https://otexts.com/fpp3/** ✔
Es la entrada más amable. Leer: autocorrelación y ACF (cap. 2), diagnóstico de residuos de pronóstico (cap. 5, que incluye el método *naive* estacional que usa la tesis) y modelos ARIMA (cap. 9, sección de modelos autorregresivos). Sirve para entender qué es $a$, cómo se estima y cómo se verifica que AR(1) es razonable.

**A2. P. J. Brockwell y R. A. Davis, *Introduction to Time Series and Forecasting*, 3.ª ed. Springer, 2016.**
Capítulo 2 (procesos estacionarios). Contiene la fórmula de la varianza de la media muestral de un proceso estacionario, $\mathrm{Var}(\bar X_n)=\frac1n\sum_{|h|<n}\big(1-\frac{|h|}{n}\big)\gamma(h)$. Si se multiplica por $n^2$ es exactamente la forma de suma de $f(n)$ (con $\gamma(h)=\sigma^2a^{|h|}$). Es la mejor referencia formal para citar la derivación en la tesis.

**A3. J. D. Hamilton, *Time Series Analysis*. Princeton University Press, 1994.**
Capítulo 3 (procesos ARMA estacionarios): autocovarianzas del AR(1), condición $|a|<1$. Más denso que A2; útil como respaldo y para el concepto de varianza de largo plazo.

**A4. W. K. Newey y K. D. West, "A simple, positive semi-definite, heteroskedasticity and autocorrelation consistent covariance matrix," *Econometrica*, vol. 55, no. 3, pp. 703–708, 1987.**
Opcional. Es el estimador clásico de la varianza de una suma de datos autocorrelacionados sin suponer AR(1) (consideración 6.2-b). Solo si el profesor pide una alternativa no paramétrica.

**A5. A. Papoulis y S. U. Pillai, *Probability, Random Variables and Stochastic Processes*, 4.ª ed. McGraw-Hill, 2002.**
Referencia de ingeniería para varianza, covarianza y procesos estocásticos. Útil si hace falta repasar la sección 1 con el lenguaje que se usa en ingeniería eléctrica.

### Grupo B — Error de pronóstico autocorrelacionado y energía de almacenamiento (lo más cercano a $f(n)$)

Este grupo es el que más directamente respalda que **la autocorrelación del error determina la energía que hay que reservar**, que es la idea de la sección 6 del documento de formulación.

**B1. P. Haessig, B. Multon, H. Ben Ahmed, S. Lascaud y P. Bondon, "Energy storage sizing for wind power: impact of the autocorrelation of day-ahead forecast errors," *Wind Energy*, vol. 18, no. 1, pp. 43–57, 2015. DOI 10.1002/we.1680. Versión abierta: https://hal.archives-ouvertes.fr/hal-00863901** ✔
**Lectura prioritaria.** Ajustan un modelo autorregresivo al error de pronóstico y muestran por simulación que la correlación temporal del error cambia fuertemente la capacidad de almacenamiento necesaria. Es el precedente directo de usar AR para dimensionar energía; la diferencia con la tesis es que ellos dimensionan la batería (diseño) y tú reservas energía dentro de un LP de operación con política afín.

**B2. H. Bludszuweit y J. A. Domínguez-Navarro, "A probabilistic method for energy storage sizing based on wind power forecast uncertainty," *IEEE Trans. Power Syst.*, vol. 26, no. 3, pp. 1651–1658, 2011.** ✔ (venue a confirmar en IEEE Xplore)
Dimensiona potencia y energía del almacenamiento a partir de la distribución empírica del error de pronóstico, eligiendo un nivel de incertidumbre remanente. Es el antecedente del enfoque de cuantil empírico.

**B3. J. Lei, C. A. Hans y P. Sopasakis, "Optimal operation of microgrids with risk-constrained state of charge," *Proc. European Control Conference (ECC)*, 2021, pp. 2116–2122. arXiv:2104.08357** ✔
Restricciones de riesgo sobre el SoC en la operación de una Micro-red. Muy cercano a la restricción (c) y útil para discutir la alternativa CVaR frente al cuantil gaussiano.

### Grupo C — Dimensionamiento de reservas a partir del error de pronóstico

**C1. H. Holttinen et al., "Methodologies to determine operating reserves due to increased wind power," *IEEE Trans. Sustain. Energy*, vol. 3, no. 4, pp. 713–723, 2012. DOI 10.1109/TSTE.2012.2208207** ✔
Revisión de cómo se dimensiona la reserva a partir de la desviación estándar del error y de un nivel de riesgo, y de por qué la reserva debería variar por hora. Respalda el uso de $\sigma_\phi(h)$ por hora del día y de $z\sigma$.

**C2. Reglamento (UE) 2017/1485 (SOGL), art. 157** (ya citado en la tesis como [7]): precedente normativo del cuantil al 99 %.

### Grupo D — Política afín y restricciones de probabilidad (el núcleo metodológico)

**D1. J. Warrington, P. Goulart, S. Mariéthoz y M. Morari, "Policy-based reserves for power systems," *IEEE Trans. Power Syst.*, 2013. arXiv:1212.2119** (ya citado como [1]; texto completo revisado).
Origen de la idea "plan + reacción proporcional" con factores de participación. Es la referencia que hay que dominar para explicar los $\alpha_k$.

**D2. A. Ben-Tal, A. Goryashko, E. Guslitzer y A. Nemirovski, "Adjustable robust solutions of uncertain linear programs," *Mathematical Programming*, vol. 99, no. 2, pp. 351–376, 2004. DOI 10.1007/s10107-003-0454-y** ✔
Fundamento matemático de las reglas de decisión afines: por qué restringir la reacción a una forma lineal en la incertidumbre mantiene el problema tratable. Leer introducción y la sección donde introducen la *affinely adjustable robust counterpart*; el resto es técnico.

**D3. D. Bienstock, M. Chertkov y S. Harnett, "Chance-constrained optimal power flow," *SIAM Review*, 2014. arXiv:1209.5779** (ya citado como [2]).
Cómo una restricción de probabilidad con error gaussiano se convierte en una restricción determinista con $z\sigma$: es el mismo paso de la sección 4.3.

**D4. L. Roald et al. (2015) y T. Summers et al. (2015)** (ya citados como [3] y [4]): versiones distribucionalmente robustas y CVaR, para la consideración 6.2-d.

### Grupo E — Contexto de la arquitectura (Micro-redes híbridas y desbalance por fase)

**E1. E. Unamuno y J. A. Barrena, "Hybrid ac/dc microgrids—Part II: Review and classification of control strategies," *Renew. Sustain. Energy Rev.*, vol. 52, pp. 1123–1134, 2015.** ✔
Clasifica el control jerárquico (primario, secundario, terciario) en Micro-redes híbridas. Sirve para ubicar el terciario y el lazo rápido dentro de la jerarquía clásica. (La Parte I, de los mismos autores, cubre topologías.)

**E2. F. Nejabatkhah, *Unbalanced voltage compensation using interfacing converters in hybrid AC/DC microgrids*, tesis doctoral, University of Alberta, 2017.** Disponible en https://era.library.ualberta.ca/files/czk51vh18g/Nejabatkhah_Farzam_201709_PhD.pdf ✔
Compara convertidores de interfaz trifásicos, trifásicos en paralelo y **monofásicos** para compensar desbalance en Micro-redes híbridas. Es lo más cercano encontrado a la arquitectura de IC monofásicos por fase; útil para el estado del arte y para diferenciar el aporte (ellos compensan en el nivel de control del convertidor; la tesis coordina energía en el terciario).

**E3. S. Sun, B. Liang, M. Dong y J. A. Taylor, "Phase balancing using energy storage in power grids under uncertainty," arXiv:1505.03187** (ya citado como [9]; texto completo revisado). Balance de fases con almacenamiento bajo incertidumbre: el antecedente más directo del problema.

**E4. F. L. Müller et al., "Aggregation and disaggregation of energetic flexibility from distributed energy resources," *IEEE Trans. Smart Grid*, 2019. arXiv:1705.02815** (ya citado como [5]): base de la envolvente de flexibilidad de cada Micro-red.

### Orden sugerido de lectura

Si el tiempo es limitado, este orden cubre primero lo que más probablemente pregunte el profesor:

1. **A1**, caps. 2 y 9 (autocorrelación y AR): 2 a 3 horas. Después de esto, la sección 2 de este documento debería leerse sin esfuerzo.
2. **B1** completo: es el paper que más se parece a "el error acumulado con memoria consume energía de la batería".
3. **D1** (Warrington): ya revisado, pero releer con foco en los factores de participación.
4. **A2**, cap. 2, la fórmula de $\mathrm{Var}(\bar X_n)$: para poder citar formalmente $f(n)$.
5. **C1** y **D3**: para defender $z\sigma$ y el dimensionamiento por hora.
6. **E1**, **E2** y **E3**: para el capítulo de estado del arte.
7. **B2**, **B3**, **D2**, **A3**, **A4**: profundización según lo que se pida.

### Cómo se ubica el aporte frente a estas lecturas (propuesta de redacción, a validar)

Ninguna de las lecturas encontradas combina los tres elementos que reúne la formulación: (i) Micro-redes DC conectadas cada una a una sola fase mediante su propio IC monofásico, sin bus DC común; (ii) un lazo rápido de balance por fase modelado como política afín con factores de participación, cuyo consumo de energía el terciario anticipa; y (iii) un margen de energía en el LP que crece con el horizonte según la autocorrelación del error de pronóstico del desbalance. Los grupos B y C tratan (iii) para dimensionar almacenamiento o reservas, pero no dentro de un problema de balance de fases; el grupo D trata (ii) en sistemas de transmisión; y el grupo E trata (i) desde el control del convertidor. Esa intersección es el aporte que conviene defender, **con la advertencia de que esta afirmación se basa en una búsqueda acotada y debe confirmarse con una revisión sistemática** (IEEE Xplore y Scopus, con términos como *single-phase interlinking converter*, *phase balancing*, *affine policy*, *chance-constrained*, *autocorrelated forecast error*).

---

## 8. Ejercicios para fijar la idea (con solución)

1. **Calcular $f(3)$ con $a=0{,}5$ por las tres vías.** Suma: $3+2(2\cdot0{,}5+1\cdot0{,}25)=3+2{,}5=5{,}5$. Cerrada: $\frac{3\cdot1{,}5}{0{,}5}-\frac{2\cdot0{,}5(1-0{,}125)}{0{,}25}=9-3{,}5=5{,}5$. Recursión: $f(2)=3$; $f(3)=3+1+2(0{,}5+0{,}25)=5{,}5$. ✓
2. **¿Por qué con $a<0$ el margen es menor que con errores independientes?** Porque las covarianzas fuera de la diagonal son negativas en distancias impares: un error hacia arriba tiende a seguirse por uno hacia abajo y se compensan. Con errores de pronóstico de demanda esto es raro; si apareciera en los datos, conviene revisar el método de pronóstico antes de aprovecharlo.
3. **Si $\sigma=0{,}5$ kW, $a=0{,}8$, $\Delta t=0{,}25$ h y $z=2{,}33$, ¿cuál es el margen de energía a 2 h sin $m$?** $n=8$, $\sqrt{f(8)}=6{,}22$; $Z=2{,}33\cdot0{,}5\cdot6{,}22\cdot0{,}25=1{,}81$ kWh. Con $m=0{,}2$ kW se suma $0{,}05$ kWh y se obtiene $1{,}86$ kWh, como en la tabla del documento de formulación.
4. **¿Qué pasa con el margen a 4 h si en vez de $a=0{,}8$ el verdadero es $0{,}9$?** $f(16)$ con $a=0{,}9$: $\frac{16\cdot1{,}9}{0{,}1}-\frac{1{,}8(1-0{,}9^{16})}{0{,}01}=304-180(1-0{,}1853)=304-146{,}6=157{,}4$; $\sqrt{f}=12{,}54$ frente a $10{,}25$: un 22 % más de margen. Esto ilustra la consideración 6.3.
