# Acuerdos del 2-dic: notación, lazo rápido en potencias y límites físicos del costo marginal único por fase

**Preparado:** 9-dic-2026, como respaldo de `laminas_reunion_16dic.tex` (versión v10, aprobada por el profesor Espina).
**Fuente de los acuerdos:** correo enviado al profesor Espina el 2-dic-2026, 18:26.

| # | Acuerdo (textual, resumido) | Dónde se responde |
|---|---|---|
| 1 | Cambiar la definición de las variables para simplificarlas | §1; láminas 3, 4 y 10 |
| 2 | Lazo rápido solo en potencias; la energía, al terciario (trabajo futuro) | §2; láminas 5 a 9 |
| 3 | Analizar fenómenos físicos y limitaciones matemáticas de la interacción entre Micro-redes de una fase con un costo marginal fijo para todas | §3 a §5; láminas 11 a 15 y anexos B y C |
| 4 | Elaborar el índice de la tesis | §6; lámina 16 |

**Nivel de verificación** (misma convención de `estado_del_arte_y_aporte_tesis.md`): **L** leído; **R** solo resumen o metadatos; **B** solo fragmentos del buscador. Lo que en este documento se marca como *inferido* sale de análisis de circuito y no se ha medido.

---

## 1. Notación simplificada (acuerdo 1)

### 1.1 La regla

Hay dos familias de potencias, y el símbolo dice a cuál pertenece.

**Potencias de la red: sin sufijo.** Son las que se miden o se piden en la cabecera: $P_\phi$ (potencia de la fase $\phi$ en cabecera), $\bar P$ (promedio de las tres fases) y $\Delta P_\phi$ (corrección que el PI pide a la fase).

**Potencias de los IC: sufijo IC.** Toda potencia que pasa por un convertidor de interconexión lleva el sufijo del equipo, de modo que el símbolo copia el nombre del IC: IC$_k$ $\to$ $P_{\mathrm{IC},k}$. Se mide en bornes AC del IC. El **signo** es siempre el mismo: $P_{\mathrm{IC},k}>0$ significa que el IC entrega potencia a la red AC (sale de la Micro-red); $P_{\mathrm{IC},k}<0$, que la toma de la red (entra a la Micro-red). El **superíndice** dice cuál: $0$ es el plan propio, $+$ el margen para entregar y $-$ el margen para tomar. Así:

- $P^{0}_{\mathrm{IC},k}$: plan propio del IC$_k$;
- $\Delta P_{\mathrm{IC},k}$: aporte que el lazo rápido pide al IC$_k$;
- $P^{+}_{\mathrm{IC},k}$: cuánto más puede entregar el IC$_k$ a la red;
- $P^{-}_{\mathrm{IC},k}$: cuánto más puede tomar el IC$_k$ de la red;
- $P^{\pm}_{\mathrm{IC},\phi}=\sum_{k\in\mathcal N_\phi}P^{\pm}_{\mathrm{IC},k}$: suma de los márgenes de los IC de la fase $\phi$;
- $P^{\mathrm{ref}}_{\mathrm{IC},k}=P^{0}_{\mathrm{IC},k}+\Delta P_{\mathrm{IC},k}$: referencia que recibe el IC$_k$.

Las letras $a,b,c$ son fases y los números $1,2,3$ son Micro-redes (y sus IC). Con esta regla nadie confunde $P_a$ (la fase $a$ en cabecera) con $P_{\mathrm{IC},1}$ (lo que pasa por el IC$_1$), ni $\Delta P_a$ (lo que el PI pide a la fase) con $\Delta P_{\mathrm{IC},1}$ (lo que entrega el IC$_1$). La relación entre ambas queda explícita en la igualdad del reparto: $\sum_k\Delta P_{\mathrm{IC},k}=\Delta P_\phi$.

**No son potencias:** el peso $w_k$ (1 por defecto), la utilización $u_k=\Delta P_{\mathrm{IC},k}/P^{\pm}_{\mathrm{IC},k}$ y el costo marginal $\lambda_\phi$.

### 1.2 Tabla de equivalencias

| Antes (v5) | Ahora | Motivo |
|---|---|---|
| $P_{h,\phi}$, $\bar P_h$ | $P_\phi$, $\bar P$ | potencias de la red: se miden en cabecera y no llevan sufijo |
| $P^{*}_k$ | $P^{0}_{\mathrm{IC},k}$ | plan propio del IC$_k$; la estrella sugería un óptimo |
| $\Delta P_k$ | $\Delta P_{\mathrm{IC},k}$ | el aporte pasa por el IC$_k$: lleva su sufijo |
| $\Pi_k$, $W_k$, $\Theta$, $F_k$ | $P^{\pm}_{\mathrm{IC},k}$ | acuerdo 2: margen de potencia del IC$_k$, sin energía |
| $F^{\uparrow}_k$, $F^{\downarrow}_k$ | $P^{+}_{\mathrm{IC},k}$, $P^{-}_{\mathrm{IC},k}$ | $+$ margen para entregar, $-$ margen para tomar |
| $F^{\uparrow}_\phi$, $F^{\downarrow}_\phi$ | $P^{+}_{\mathrm{IC},\phi}$, $P^{-}_{\mathrm{IC},\phi}$ | suma de los márgenes de los IC de la fase |
| $1+\beta_k$ | $w_k$ | un peso que vale 1 por defecto se lee mejor que un recargo que vale 0 |
| $c_k=(1+\beta_k)/F_k$ | (anexo) $c_k=w_k/P^{\pm}_{\mathrm{IC},k}$ | no hace falta en el cuerpo: la condición se escribe $w_ku_k=\lambda_\phi$ |
| $\alpha_k$ | (eliminado) | es $\Delta P_{\mathrm{IC},k}/\Delta P_\phi$ |
| $e_\phi$, $\Delta P_\phi$, $u_k$, $\lambda_\phi$ | sin cambio | ya eran claros |

Se pasa de 18 a 11 símbolos: cuatro de red ($P_\phi$, $\bar P$, $e_\phi$, $\Delta P_\phi$), cuatro de IC ($P^{0}_{\mathrm{IC},k}$, $\Delta P_{\mathrm{IC},k}$, $P^{\pm}_{\mathrm{IC},k}$, $P^{\pm}_{\mathrm{IC},\phi}$) y tres sin unidad ($w_k$, $u_k$, $\lambda_\phi$). Fuera del lazo aparece solo $S_{\mathrm{IC},k}$ (potencia nominal del IC), con la que el IC calcula su potencia firme. Las variables de la BESS y de energía quedan para el terciario.

En el `.tex` la notación está concentrada en macros (`\Pic`, `\dP`, `\Pm`, `\Pu`, `\Pd`, `\Pz`, `\ICs`), de modo que si el profesor prefiere otro sufijo se cambia en una sola línea.

### 1.3 Consecuencia en la regla de reparto

La condición de óptimo sin cotas activas, que antes se escribía $c_k\Delta P_{\mathrm{IC},k}=\lambda_\phi$, queda

$$
w_k\,u_k=\lambda_\phi,\qquad u_k=\frac{\Delta P_{\mathrm{IC},k}}{P^{\pm}_{\mathrm{IC},k}},
$$

es decir, *utilización ponderada igual para todas*. La solución es $\Delta P_{\mathrm{IC},k}=\lambda_\phi P^{\pm}_{\mathrm{IC},k}/w_k$ con $\lambda_\phi=\Delta P_\phi/\sum_j(P^{\pm}_{\mathrm{IC},j}/w_j)$; en el caso base ($w_k=1$), $\Delta P_{\mathrm{IC},k}=(P^{\pm}_{\mathrm{IC},k}/P^{\pm}_{\mathrm{IC},\phi})\Delta P_\phi$ y $\lambda_\phi=u_k$.

---

## 2. Lazo rápido solo en potencias (acuerdo 2)

**Decisión (9-dic-2026):** la potencia firme depende **solo de la capacidad del inversor**. Los límites de la BESS y la energía disponible en cada Micro-red DC se definen en el control terciario, que es el nivel que trabaja con energía. El lazo rápido trabaja únicamente con potencias.

La potencia firme $F_k=\min(\Pi_k,W_k/\Theta)$ se reemplaza por la capacidad libre del IC:

$$
P^{+}_{\mathrm{IC},k}=S_{\mathrm{IC},k}-P^{0}_{\mathrm{IC},k},\qquad P^{-}_{\mathrm{IC},k}=S_{\mathrm{IC},k}+P^{0}_{\mathrm{IC},k}\qquad[\mathrm{kW}],
$$

donde $S_{\mathrm{IC},k}$ es la potencia nominal del IC (con $Q=0$, la cota es $|P_{\mathrm{IC},k}|\le S_{\mathrm{IC},k}$) y $P^{0}_{\mathrm{IC},k}$ su plan. Depende solo del convertidor y de su plan, por lo que el propio IC la conoce sin medir nada más; cambia únicamente cuando cambia el plan. Si el IC entrega reactivos, la cota de activa pasa a ser $\sqrt{S_{\mathrm{IC},k}^2-Q_{\mathrm{IC},k}^2}$ y la definición se mantiene con ese valor en lugar de $S_{\mathrm{IC},k}$.

**Regla de recorte (v9, 9-dic).** La potencia firme solo la puede recortar una protección local del propio IC, medida en sus bornes, y el IC informa al lazo el valor ya recortado. Son dos: la curva volt-watt, cuando la tensión AC del punto de conexión se acerca a su límite (fenómeno 2), y la caída de $V_{dc,k}$, cuando la BESS no sostiene lo pedido porque T1 no se cumplió. Así la decisión "la potencia firme depende solo del IC" no se contradice con la condición de tensión: ambas cotas las calcula el IC con medidas propias, y el lazo, al recibir un $P^{\pm}_{\mathrm{IC},k}$ menor, reparte automáticamente lo que falta entre los demás IC de la fase. En las tablas, $P^{0}_{\mathrm{IC},k}$ es de tipo T (lo fija el terciario) y $P^{\pm}_{\mathrm{IC},k}$ de tipo I (lo informa el IC); el único parámetro de diseño es $S_{\mathrm{IC},k}$.

**Supuesto T1 (interfaz con el terciario).** Al fijar $P^{0}_{\mathrm{IC},k}$, el terciario deja en la BESS de cada Micro-red la potencia y la energía suficientes para sostener $P^{\pm}_{\mathrm{IC},k}$ durante su intervalo. El lazo rápido no ve SoC ni kWh.

**Lo que hay que decir en la reunión.** Con este cambio, el lazo rápido puede pedir a un IC toda su capacidad aunque la BESS de esa Micro-red no pueda darla en ese instante. La seguridad física depende de T1. Si T1 no se cumple, la BESS se satura o llega a su piso, cae $V_{dc,k}$ y debe actuar una protección local del IC que limite su potencia (no es control, es protección). Los teoremas de no agotamiento del anexo B de la v5 dejan de aplicar en el lazo rápido y pasan a ser una obligación del terciario. Es coherente con la arquitectura: cada nivel garantiza lo que ve.

### 2.1 La energía en forma implícita (lámina 9)

**Idea.** En ninguna ecuación del lazo rápido aparecen el SoC, los kWh ni los límites de la BESS. La energía entra solo a través de las cotas $b^{\pm}_k(t)\equiv P^{\pm}_{\mathrm{IC},k}(t)$, por dos canales.

**Canal lento: el terciario (T1).** Como $P^{0}_{\mathrm{IC},k}+P^{+}_{\mathrm{IC},k}=S_{\mathrm{IC},k}$ para cualquier plan, el plan no cambia cuánto puede llegar a entregar el IC; cambia solo dónde parte. Por eso T1 no es una condición sobre $P^0_{\mathrm{IC},k}$, sino sobre el estado de la BESS. Del balance del bus DC sin pérdidas, $P_{\mathrm{IC},k}=P_{FV,k}-P_{L,k}+P_{B,k}$, si el lazo pidiera la capacidad completa durante todo el intervalo $T_3$ del terciario, la BESS tendría que entregar $(S_{\mathrm{IC},k}-\hat P_{FV,k}+\hat P_{L,k})^+$. T1 queda entonces como una banda de resguardo del SoC:

$$
E_k(t)-E_{\min,k}\ \ge\ T_3\big(S_{\mathrm{IC},k}-\hat P_{FV,k}+\hat P_{L,k}\big)^+,\qquad
E_{\max,k}-E_k(t)\ \ge\ T_3\big(S_{\mathrm{IC},k}+\hat P_{FV,k}-\hat P_{L,k}\big)^+,
$$

con $\hat P_{FV,k}$ y $\hat P_{L,k}$ pronósticos del terciario en el intervalo, y la condición de potencia análoga con la potencia máxima de carga y descarga de la BESS. Es una cota conservadora (supone que el lazo usa toda la capacidad durante todo $T_3$); el terciario puede relajarla con un pronóstico del aporte esperado, pero eso es materia del capítulo de trabajo futuro.

**Canal rápido: la protección del IC.** Si T1 falla, la BESS llega a su límite, cae $V_{dc,k}$ y el IC recorta con medidas propias:

$$
b^{\pm}_k(t)=\min\!\big(S_{\mathrm{IC},k}\mp P^{0}_{\mathrm{IC},k},\ P^{\pm}_{\mathrm{prot},k}(V_{ac,k},V_{dc,k})\big).
$$

**El reparto con las cotas como parámetro.** Para cada fase, el lazo resuelve $\mathcal P(b)$: el mismo problema de la lámina 7 con $b^{\pm}_k$ en lugar de $P^{\pm}_{\mathrm{IC},k}$, tratados como parámetros externos. En la dirección de entregar (la de tomar es simétrica), la solución se escribe

$$
\boxed{\Delta P_{\mathrm{IC},k}=b_k\,\min\!\big(\lambda_\phi/w_k,\,1\big)},\qquad \sum_k b_k\,\min\!\big(\lambda_\phi/w_k,\,1\big)=\Delta P_\phi ,
$$

que es la misma $\mathrm{sat}(\lambda_\phi b_k/w_k)$ de la lámina 8 escrita de otra forma. Separa las dos cosas: la utilización $u_k=\min(\lambda_\phi/w_k,1)$ es puramente económica y no depende de la energía; la cota $b_k$, que es donde vive la energía, solo escala el aporte. Si una BESS se agota, su $b_k$ baja y su aporte baja en proporción; lo que falta lo toman los demás IC a través de $\lambda_\phi$, sin cambiar la regla.

**Qué hay que demostrar, para cualquier $b\ge0$.**

1. *Factibilidad:* existe solución si y solo si $-\sum_kb^-_k\le\Delta P_\phi\le\sum_kb^+_k$; lo garantiza la saturación del PI en $[-P^-_{\mathrm{IC},\phi},P^+_{\mathrm{IC},\phi}]$.
2. *Unicidad:* con $b_k>0$ el costo es estrictamente convexo; con $b_k=0$ la variable queda fija en $0$. En la implementación se usa la forma cerrada, no el costo $w_k/b_k$, que se indefine.
3. *Continuidad en $b$:* $\Delta P_{\mathrm{IC},k}(b,\Delta P_\phi)$ es continua, y se busca una cota de Lipschitz; así un recorte por protección es una perturbación acotada para el PI. **Por demostrar.**
4. *Anti-windup con banda variable:* cuando $P^{\pm}_{\mathrm{IC},\phi}(t)$ se angosta, el integrador se proyecta sobre la nueva banda (por ejemplo, back-calculation); sin eso hay windup.
5. *Separación de escalas:* con valores ilustrativos ($S=3$ kW, paso del lazo $1$ s, $E=10$ kWh), en un paso la energía cambia a lo más $0{,}83$ Wh, del orden de $10^{-4}$ de lo almacenado. Con $\varepsilon=T_{\text{lazo}}/\tau_E\ll1$, un argumento de perturbación singular justifica tratar la energía como parámetro congelado: el lazo la ve solo como $b(t)$.

**Consecuencia para la tesis.** El lazo rápido demuestra sus propiedades para cualquier trayectoria de cotas admisible; el terciario responde por que esas cotas sean físicamente sostenibles (T1); y si no lo son, la protección local las corrige sin invalidar los resultados del lazo, porque estos no dependen del valor de $b$.

---

## 3. Interacciones físicas con un costo marginal único por fase (acuerdo 3)

### 3.1 Qué significa físicamente un $\lambda_\phi$ único

Matemáticamente, el reparto equivale a resortes en serie: el costo $\tfrac12(w_k/P^{\pm}_{\mathrm{IC},k})\Delta P_{\mathrm{IC},k}^2$ es una energía elástica de rigidez $w_k/P^{\pm}_{\mathrm{IC},k}$, la igualdad $\sum_k\Delta P_{\mathrm{IC},k}=\Delta P_\phi$ impone el largo total y el multiplicador $\lambda_\phi$ es la fuerza, que en resortes en serie es la misma para todos. Cada Micro-red "se estira" en proporción a su blandura, es decir, a su margen. El margen hace de tope. Esta analogía (lámina 11) es exacta para el problema de optimización, pero muestra también su debilidad: los resortes no saben dónde están colgados, y en la red la ubicación importa.

### 3.2 Los siete fenómenos

La lámina 12 los ubica en un diagrama del alimentador (fase $a$ con una Micro-red cerca de la cabecera y otra al final; las fases $b$ y $c$ tienen el mismo esquema). A continuación se describe cada uno, qué le hace al $\lambda_\phi$ único y en qué se apoya.

**1. Pérdidas en el alimentador.** Lo que inyecta la Micro-red $k$ no llega íntegro a la cabecera. Con $P_a=D_a-\sum_k\Delta P_{\mathrm{IC},k}+L_a(\Delta P)$, el factor de llegada es

$$
\eta_k=-\frac{\partial P_a}{\partial\Delta P_{\mathrm{IC},k}}=1-\frac{\partial L_a}{\partial\Delta P_{\mathrm{IC},k}}\approx1+\frac{2R_kP_{\ell,k}}{V^2},
$$

con $R_k$ la resistencia del lazo fase–neutro hasta el nodo de $k$ y $P_{\ell,k}$ el flujo que va hacia ese nodo. Si la línea lleva carga hacia la Micro-red, inyectar alivia la línea y $\eta_k>1$; con pérdidas del orden de 3 %, $\eta_k\approx1{,}06$ (inferido). Si se quisiera igual costo marginal *medido en cabecera*, la condición correcta sería $w_ku_k=\lambda_\phi\eta_k$: es exactamente la corrección por factores de penalización del despacho económico con pérdidas (Binetti et al. 2014 [3], **R**). Efecto sobre el lazo: el PI ve una ganancia $g=\sum_k\eta_k\Delta P_{\mathrm{IC},k}/\Delta P_a$ cercana a 1, y su integrador elimina el error en régimen. **Gravedad inferida: baja.**

**2. Subida de tensión local.** En baja tensión la razón $R/X$ es alta, por lo que la potencia activa mueve la tensión más que la reactiva. Con $Q_k=0$, $\Delta V_k\approx\tfrac1V\sum_jR_{kj}\Delta P_{\mathrm{IC},j}$, con $R_{kj}$ la resistencia del tramo compartido. La Micro-red al final del alimentador sube (o baja, si absorbe) su tensión mucho más que la cercana, aun con la misma utilización $u_k$. El $\lambda_\phi$ único no ve esto. Es el mismo problema documentado en el recorte de potencia de inversores FV: cuando se reparte con coeficientes iguales, los del final del alimentador cargan con la regulación de tensión (Tonkoski et al. 2011 [1], **R**; Latif et al. 2016 [2], **R**, que además cuantifican la "injusticia" y la corrigen con coeficientes de sensibilidad). **Gravedad inferida: alta**, porque puede violar límites de tensión. **Tratamiento propuesto:** que el IC reduzca su $P^{+}_{\mathrm{IC},k}$ cuando su tensión local se acerca al límite (curva volt-watt local, protección del propio IC); se mantiene todo en potencias y no se cambia la regla de reparto.

**3. Acople por el neutro.** En una red de cuatro hilos, $\underline I_n=\underline I_a+\underline I_b+\underline I_c$ y $\underline V_n\approx\underline Z_n\underline I_n$. Cuando un IC de la fase $a$ cambia su $P_{\mathrm{IC},k}$, cambia $\underline I_n$, cambia el potencial del neutro y con él las tensiones $\underline V_{bn}$ y $\underline V_{cn}$. Las cargas de $b$ y $c$ que dependen de la tensión cambian su potencia ($\Delta P_b\approx2P_b\Delta|V_{bn}|/V$ para impedancia constante). Por lo tanto, las tres plantas de fase no son independientes: $P=D-G\,\Delta P$ con $G=I+$ términos fuera de la diagonal. El acople disminuye a medida que el balance mejora y $I_n$ baja (inferido). La subida de corriente y tensión de neutro por FV monofásica desbalanceada está documentada (Pinthurat y Hredzak 2020 [4], **L**). **Gravedad inferida: media**; hay que medirla.

**4. El promedio común $\bar P$ (modo común de los tres PI).** Es el límite matemático más importante, y explica el hallazgo de la simulación del 27-nov. Como $e_\phi=P_\phi-\bar P$, se cumple $\sum_\phi e_\phi=0$ siempre. Con tres PI iguales, $\Delta P_\phi=K_pe_\phi+K_ix_\phi$, $\dot x_\phi=e_\phi$:

$$
\sum_\phi\dot x_\phi=0\ \Rightarrow\ \sum_\phi\Delta P_\phi=K_i\sum_\phi x_\phi(0).
$$

La suma de las correcciones no se regula: queda fijada por la condición inicial. Si una fase satura y su anti-windup congela su integrador ($\dot x_a=0$), entonces $\sum_\phi\dot x_\phi=-e_a\ne0$ y la suma deriva. Si la fase $a$ sigue sobre el promedio, la suma baja: las Micro-redes de $b$ y $c$ absorben cada vez más, la cabecera importa más en neto y el balance se logra "subiendo las fases livianas". **Gravedad: alta**, porque cambia el significado físico de la corrección. Hay dos opciones legítimas, y es una decisión de diseño:

- **neutra:** proyectar las correcciones para que $\sum_\phi\Delta P_\phi=0$; solo se traspasa potencia entre fases a través de las baterías y, cuando una fase satura, el balance queda parcial;
- **libre:** aceptar la deriva; se sigue igualando, pero a costa de un intercambio neto con la red.

**5. Rizado a $2\omega$ en el bus DC.** Un IC monofásico con factor de potencia unitario entrega $p_{\mathrm{IC},k}(t)=P_{\mathrm{IC},k}(1-\cos2\omega t)$. La componente a $2\omega$ la absorbe el condensador del bus DC (rizado de tensión del orden de $P_{\mathrm{IC},k}/(2\omega CV_{dc})$) o la batería, si no hay desacople activo. Al aumentar $\Delta P_{\mathrm{IC},k}$ aumenta el rizado. Este punto tiene una particularidad de la arquitectura de la tesis: como **no hay barra DC común** y las referencias $0V_a$, $0V_b$, $0V_c$ son independientes, las componentes de $2\omega$ de las tres fases no se cancelan, como sí ocurriría en un convertidor trifásico con un solo bus. La literatura de desacople activo de potencia en monofásico trata este problema (Wang et al., TPEL 2020 [7], **R**). **Gravedad inferida: media**; condiciona que $S_{\mathrm{IC},k}$ en $P^{+}_{\mathrm{IC},k}$ sea la potencia que el bus DC tolera, no solo la nominal del IC.

**6. La batería sostiene el aporte.** Sin barra común, la única forma de "mover potencia" de una fase a otra es que las baterías de una fase descarguen y las de otra carguen. Ante un desbalance persistente $d=D_a-\bar D$, en la opción neutra las BESS de la fase $a$ descargan a razón $d$ indefinidamente. El tiempo hasta agotar el margen es del orden de la energía útil dividida por $d$: horas, es decir, la escala del terciario. Hashmi et al. (2020) [5] (**L\***) muestran que almacenamiento relativamente pequeño reduce el desbalance, pero con horarios fijos y sin control en tiempo real. **Gravedad: alta** para desbalance sostenido; **nula** para transitorios. Es precisamente la frontera que fija el acuerdo 2.

**7. Varios IC en paralelo en la misma fase.** Los IC grid-following comparten la fase y pueden interactuar por sus PLL y lazos de corriente, con resonancias armónicas (Wang y Blaabjerg, TSG 2019 [6], **R**). No lo causa el $\lambda_\phi$ único: existiría con cualquier regla de reparto. Se menciona porque es un fenómeno de la misma topología que el profesor podría preguntar. **Gravedad inferida: media**, depende de la impedancia de la red.

---

## 4. Límites matemáticos del costo marginal único

1. **Modo común sin regular** (fenómeno 4). Es estructural: viene de usar $\bar P$ como referencia común. Se resuelve con una decisión explícita sobre $\sum_\phi\Delta P_\phi$.
2. **El $\lambda$ único no ve la ubicación** (fenómenos 1 y 2). Para pérdidas el error es pequeño y el integrador lo absorbe; para tensión hay que acotar $P^{+}_{\mathrm{IC},k}$ localmente.
3. **La BESS no está en el lazo** (fenómeno 6). La potencia firme es solo la capacidad del IC; que la BESS pueda sostenerla, en potencia y en energía, es el supuesto T1 que debe cumplir el terciario.
4. **Saltos cuando cambia el plan.** $P^{\pm}_{\mathrm{IC},k}$ solo cambia cuando el terciario cambia $P^{0}_{\mathrm{IC},k}$; en ese paso los demás IC reciben el traspaso de golpe. Se suaviza aplicando el nuevo plan en rampa.
5. **Igualar $P$ no anula $I_n$.** Con $Q$ desigual entre fases o armónicos triples, $I_n\ne0$ aunque $P_a=P_b=P_c$. Es un límite del objetivo de control (equilibrar potencia activa en cabecera), no del reparto.
6. **Comunicación.** El cálculo central por fase necesita los márgenes de todas las Micro-redes cada segundo. Si en el futuro se distribuye por consenso, los retardos de comunicación pueden enlentecer la convergencia o llevar a un equilibrio incorrecto (Zhang y Chow 2012 [8] y trabajos posteriores sobre retardos, **R**).

---

## 5. Veredicto de viabilidad

**Demostrado** (matemática del reparto, independiente de la red): la suma de los aportes es exactamente $\Delta P_\phi$; la solución es única, continua y no decreciente; ninguna Micro-red supera su margen; el cálculo es exacto en a lo más $N$ pasos.

**Viable con tres condiciones** (inferido del análisis de circuito):
1. que $P^{+}_{\mathrm{IC},k}$ incorpore un límite local de tensión;
2. que se decida explícitamente el modo común $\sum_\phi\Delta P_\phi$;
3. que el terciario cumpla T1 (reserva de potencia y energía en cada BESS) y absorba el desbalance sostenido.

**Falta medir en PLECS** con `Red_3F_2MR_por_fase.plecs`: la subida de tensión de la Micro-red al final del alimentador; la magnitud del acople por neutro; la deriva de la suma con una fase saturada (repetir el caso del 27-nov con las dos opciones de modo común); qué pasa con $V_{dc,k}$ si una BESS no tiene la reserva que supone T1; y el rizado en $V_{dc,k}$.

En una frase: el $\lambda_\phi$ único es un buen mecanismo de reparto de *potencia* en la escala de segundos; no ve la ubicación ni la energía, y esas dos cosas se resuelven con cotas locales y con el terciario.

---

## 6. Propuesta de índice de la tesis (acuerdo 4)

1. **Introducción.** Motivación; planteamiento del problema; hipótesis; objetivos general y específicos; aportes; alcance y limitaciones; estructura del documento.
2. **Estado del arte.** Desbalance en redes de BT de cuatro hilos; Micro-redes híbridas AC/DC y convertidores de interconexión; almacenamiento monofásico para balance de fases; despacho por igual costo incremental y factores de participación; brecha que aborda la tesis.
3. **Sistema en estudio y modelo.** Red trifásica de cuatro hilos; IC monofásicos por fase; Micro-redes DC con referencias independientes ($0V_a$, $0V_b$, $0V_c$); modelo de potencia por fase; métricas ($I_n$, VUF, CUF, THD, pérdidas, rizado de $V_{dc}$).
4. **Arquitectura jerárquica de control.** Primario (DER e IC); secundario de cada Micro-red y cálculo de su margen; lazo rápido por fase; interfaz con un terciario energético.
5. **Lazo rápido de balance de fases.** Medición en cabecera y error de fase; PI con anti-windup; margen $P^{\pm}_{\mathrm{IC},k}$; reparto por igual costo marginal (formulación, KKT, solución cerrada, propiedades).
6. **Límites físicos del reparto.** Pérdidas y factor de llegada; tensión local; acople por neutro; modo común de los tres PI; rizado a $2\omega$; energía y desbalance sostenido.
7. **Validación en PLECS.** Casos: equilibrado; carga DC desigual; FV desigual; EV monofásico; saturación de una fase; Micro-red al final del alimentador; pérdida de un recurso; cambios simultáneos.
8. **Discusión.** Comparación con otras reglas de reparto; sensibilidad a $w_k$; alcance de los resultados.
9. **Conclusiones y trabajo futuro.** Terciario energético; consenso distribuido entre IC; validación experimental.

**Anexos.** A: condiciones KKT y cálculo de $\lambda_\phi$. B: expresiones de pérdidas, tensión y neutro. C: modo común de los PI. D: parámetros del modelo PLECS.

El capítulo 6 es nuevo respecto de lo conversado hasta el 25-nov: sale del acuerdo 3 y, si las mediciones lo respaldan, es un aporte en sí mismo (ninguno de los trabajos leídos en el estado del arte analiza estos límites para un reparto con precio común entre recursos monofásicos de una misma fase).

---

## 7. Referencias

[1] R. Tonkoski, L. A. C. Lopes, T. H. M. El-Fouly, "Coordinated active power curtailment of grid connected PV inverters for overvoltage prevention," *IEEE Trans. Sustain. Energy*, vol. 2, no. 2, pp. 139–147, Apr. 2011, doi: 10.1109/TSTE.2010.2098483. **R** — https://openprairie.sdstate.edu/ee-cs_pubs/6

[2] A. Latif, W. Gawlik, P. Palensky, "Quantification and mitigation of unfairness in active power curtailment of rooftop photovoltaic systems using sensitivity based coordinated control," *Energies*, vol. 9, no. 6, 436, 2016, doi: 10.3390/en9060436. **R** (acceso abierto) — https://www.mdpi.com/1996-1073/9/6/436

[3] G. Binetti, A. Davoudi, F. L. Lewis, D. Naso, B. Turchiano, "Distributed consensus-based economic dispatch with transmission losses," *IEEE Trans. Power Syst.*, vol. 29, no. 4, pp. 1711–1720, 2014, doi: 10.1109/TPWRS.2014.2299436. **R**

[4] W. Pinthurat, B. Hredzak, "Dynamic power balancing algorithm for single-phase energy storage systems in LV distribution network with unbalanced PV systems distribution," arXiv:2011.06181, 2020 (preprint). **L** — https://arxiv.org/abs/2011.06181

[5] M. U. Hashmi, J. Horta, L. Pereira, Z. Lee, A. Bušić, D. Kofman, "Towards phase balancing using energy storage," arXiv:2002.04177, 2020 (preprint; título confirmado el 9-dic). **L\*** — https://arxiv.org/pdf/2002.04177.pdf

[6] X. Wang, F. Blaabjerg, "Harmonic stability in power electronic-based power systems: concept, modeling, and analysis," *IEEE Trans. Smart Grid*, vol. 10, no. 3, pp. 2858–2870, 2019, doi: 10.1109/TSG.2018.2812712. **R** — https://vbn.aau.dk/ws/files/309744567/08323197.pdf

[7] H. Wang, H. Wang, G. Zhu, F. Blaabjerg, "An overview of capacitive DC-links—topology derivation and scalability analysis," *IEEE Trans. Power Electron.*, vol. 35, no. 2, pp. 1805–1829, 2020. **R** — https://vbn.aau.dk/ws/files/308354263/An_Overview_of_Capacitive_DC_Links_Topology_Derivation_and_Scalability_Analysis.pdf

[8] Z. Zhang, M.-Y. Chow, "Convergence analysis of the incremental cost consensus algorithm under different communication network topologies in a smart grid," *IEEE Trans. Power Syst.*, vol. 27, no. 4, pp. 1761–1768, 2012. **R**

**Para leer después (B):** "Reducing the unfairness of coordinated inverter dispatch in PV-rich distribution networks" (autores por confirmar; https://arxiv.org/pdf/2002.05833); Lusis, Andrew, Liebman (Monash, 2019), despacho óptimo y justo de inversores (referencia por ubicar); Gupta y Turitsyn (2024), equidad en el recorte de potencia (https://arxiv.org/html/2404.00394v1); X. Wang, F. Blaabjerg, W. Wu, "Modeling and analysis of harmonic stability in an AC power-electronics-based power system," *IEEE TPEL*, vol. 29, no. 12, pp. 6421–6432, 2014; trabajos sobre retardos en consenso de costo incremental (PNNL 2015: https://www.pnnl.gov/publications/impacts-time-delays-distributed-algorithms-economic-dispatch).
