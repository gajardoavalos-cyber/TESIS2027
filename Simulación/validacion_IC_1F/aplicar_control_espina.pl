#!/usr/bin/perl
# =============================================================================
#  aplicar_control_espina.pl  (v2, 18-dic-2026: solo bloques nativos de PLECS)
#
#  Reemplaza el control del IC por el de la tesis de magister de E. Espina
#  (U. de Chile, 2017, cap. III), armado SOLO con bloques de la libreria de PLECS:
#    Gain, Sum, Product, Trigonometric Function, Math Function, Abs, Min/Max,
#    Constant, Saturation, Discrete Integrator, Discrete Transfer Fcn y
#    Discrete PID Controller. No se usa ningun bloque Function (f(u)) en el control.
#
#    B0 convencion generador | B1 APF (ec. 25) | B2 PLL con APF (fig. 25, ec. 40)
#    B3 P y Q por fase (ec. 23-29) | B4 PI de potencia | B5 i* | B6 PR de corriente
#
#  Uso (Git Bash, en Simulacion/validacion_IC_1F):
#    perl aplicar_control_espina.pl [entrada.plecs] [salida.plecs]
#  Por defecto: ../Alimentador_BT4H_IC_fase_1.plecs -> ../Alimentador_BT4H_IC_Espina.plecs
#  El archivo de entrada NO se modifica. La tension de fase se fija en 220 V.
# =============================================================================
use strict; use warnings;
use FindBin; use lib "$FindBin::Bin/../red_3F";
use plecs_io;

my $IN   = shift // "$FindBin::Bin/../Alimentador_BT4H_IC_fase_1.plecs";
my $OUT  = shift // "$FindBin::Bin/../Alimentador_BT4H_IC_Espina.plecs";
my $PDIR = "C:/Users/gajar/OneDrive/Documentos/Plexim/PLECS 5.0 (64 bit)";
my $LIB  = "$PDIR/components.plecs";                                         # libreria de PLECS
my $DEMO = "$PDIR/demos/electric_vehicle_with_active_damping/electric_vehicle_with_active_damping.plecs";

my $ARB = leer($IN);
my $P   = $ARB->[0];
my $UNI = buscar($P, 'IC 1 + MR 1')         or die "No encuentro la unidad 'IC 1 + MR 1'\n";
my $IC  = buscar($UNI, 'IC')                or die "No encuentro el subsistema IC\n";
my $PR  = buscar($UNI, 'Primario IC (g-f)') or die "No encuentro 'Primario IC (g-f)'\n";
my $CTL = 'Control IC (Espina)';

# ------------------------------ plantillas ----------------------------------
my %TPL;
my %del_modelo = (goto => 'G_pi_P', from => 'F_r_P', mux => 'Mux_r', demux => 'Demux_m', dtf => 'PR 50 Hz (Tustin)',
                  sat => 'V^ >= Vg_pk/2', input => 'P* (consigna)', output => 'PWM IC', scope => 'Scope IC + MR',
                  clock => 'Reloj', lookup => 'Perfil P_IC(t)', pavg => 'Promedio 1 ciclo (P)');
for my $k (keys %del_modelo) { $TPL{$k} = clonar(buscar($P, $del_modelo{$k}) or die "Falta la plantilla $del_modelo{$k}\n") }
{
  my $L = leer($LIB);
  my %tipo = (gain => 'Gain', sum => 'Sum', prod => 'Product', trig => 'Trigonometry', math => 'Math', abs => 'Abs',
              minmax => 'MinMax', const => 'Constant', dint => 'DiscreteIntegrator', sine => 'SineGenerator');
  my %hall;
  my $rec; $rec = sub {
    for my $it (@{ $_[0]{c} || [] }) {
      next unless $it->{c};
      if ($it->{k} eq 'Component') {
        my $t = attr($it, 'Type') // '';
        for my $k (keys %tipo) { $hall{$k} //= clonar($it) if $t eq $tipo{$k} }
      }
      $rec->($it);
    }
  };
  $rec->({ c => $L });
  for my $k (keys %tipo) {
    my $c = $hall{$k} or die "La libreria no tiene $tipo{$k}\n";
    $c->{c} = [ grep { !(!$_->{c} && $_->{k} =~ /^(LibraryType|LibraryKeywords)$/) } @{ $c->{c} } ];
    $TPL{$k} = $c;
  }
  my $D = leer($DEMO);
  $TPL{pid} = clonar(buscar({ c => $D }, 'Discrete PID\nController') or die "No encontre el PID discreto en la demo\n");
}

# ------------------------------ utilidades ----------------------------------
sub P_ { '[' . join('; ', map { "$_->[0], $_->[1]" } @_) . ']' }
sub nuevo {
  my ($tpl, %o) = @_;
  my $c = clonar($TPL{$tpl});
  set_attr($c, 'Name', $o{name}, 1);
  set_attr($c, 'Position', "[$o{x}, $o{y}]");
  set_attr($c, 'Direction', $o{dir}) if $o{dir};          # si no se indica, se respeta la orientacion de la libreria
  set_attr($c, 'Flipped', 'off');
  set_attr($c, 'Show', $o{show} // 'on');
  set_attr($c, 'LabelPosition', $o{lab} // 'south');
  set_attr($c, 'Frame', $o{frame}) if $o{frame};
  set_param($c, $_, $o{p}{$_}) for keys %{ $o{p} || {} };
  return $c;
}
sub conn {
  my ($tipo, $src, $st, $arbol) = @_;
  return { k => 'Connection', c => [ { k => 'Type', v => $tipo }, { k => 'SrcComponent', s => $src },
                                     { k => 'SrcTerminal', v => $st }, _rama($arbol) ] };
}
sub _rama {
  my $t = shift; my @c;
  push @c, { k => 'Points', v => P_(@{ $t->{pts} }) } if $t->{pts} && @{ $t->{pts} };
  if ($t->{dst}) { push @c, { k => 'DstComponent', s => $t->{dst}[0] }, { k => 'DstTerminal', v => $t->{dst}[1] } }
  else { push @c, { k => 'Branch', c => [ _rama($_) ] } for @{ $t->{br} } }
  return @c;
}
sub sig { my ($s, $st, $d, $dt, @p) = @_; conn('Signal', $s, $st, { pts => \@p, dst => [$d, $dt] }) }
sub nota { my ($x, $y, @p) = @_;
  { k => 'Annotation', c => [ { k => 'Name', s => '<html><body>' . join('', @p) . '</body></html>' },
                               { k => 'Position', v => "[$x, $y]" } ] } }
sub titulo { my ($t, $col) = @_; '<p><span style=\" font-size:10pt; font-weight:600; color:' . $col . ';\">' . $t . '</span></p>' }
sub linea  { my ($t) = @_; '<p><span style=\" font-size:8pt; color:#37474F;\">' . $t . '</span></p>' }
sub muxin  { my ($n, $i) = @_; -10 * $n + 10 + 20 * $i }

# ---- bloques nativos: tipo => [terminales de entrada], terminal de salida, semiancho ----
my %KIND = (
  gain => [[1], 2, 15], trig => [[1], 2, 20], abs => [[1], 2, 15], sat => [[1], 2, 15], dtf => [[1], 2, 40],
  dint => [[1], 2, 25], pid => [[1, 6], 2, 40], sum => [undef, 1, 15], prod => [undef, 1, 15], minmax => [undef, 1, 20],
  math => [[2], 1, 20], const => [[], 1, 20], goto => [[1], undef, 15], output => [[1], undef, 10], mux => [undef, 1, 5],
);
my $NF = 0;
my @k;            # contenido del esquematico que se esta armando
# bloque($kind, $nombre, $x, $y, \%param, @entradas)
#   cada entrada es [componente, terminal] o una etiqueta (texto): para la etiqueta se crea un From a la izquierda.
sub bloque {
  my ($kind, $nom, $x, $y, $par, @in) = @_;
  my %p = %{ $par || {} };
  my %o = (name => $nom, x => $x, y => $y, p => {});
  my $n = @in;
  if ($kind eq 'sum')    { $o{p} = { IconShape => '1', Inputs => $p{signos} } }
  if ($kind eq 'prod')   { $o{p} = { IconShape => '1', Inputs => $p{ops} } }
  if ($kind eq 'minmax') { $o{p} = { Operation => ($p{op} eq 'min' ? '1' : '2'), Inputs => '2' } }
  if ($kind eq 'gain')   { $o{p} = { K => $p{K} } }
  if ($kind eq 'trig')   { $o{p} = { Operator => ($p{op} eq 'sin' ? '1' : '2'), Unit => '1' } }
  if ($kind eq 'math')   { $o{p} = { Operator => ($p{op} eq 'square' ? '1' : '2') } }
  if ($kind eq 'const')  { $o{p} = { Value => $p{v} } }
  if ($kind eq 'sat')    { $o{p} = { LowerLimit => $p{lo}, UpperLimit => $p{hi} } }
  if ($kind eq 'dtf')    { $o{p} = { Numerator => $p{num}, Denominator => $p{den}, Ts => 'Ts', X0 => '0' }; $o{frame} = '[-40, -15; 40, 15]' }
  if ($kind eq 'dint')   { $o{p} = { ExternalReset => '1', InitialConditionSource => '1', x0 => ($p{x0} // '0'), ShowStatePort => '1',
                                     EnableWrapping => ($p{wrap} ? '2' : '1'), UpperLimit => ($p{hi} // 'inf'),
                                     LowerLimit => ($p{lo} // '-inf'), IntegrationMethod => '1', SampleTime => 'Ts' } }
  if ($kind eq 'pid')    { $o{p} = { cont_type => '3', par_source => '1', kp => $p{kp}, ki => $p{ki}, kd => '0', kf => '1',
                                     ex_reset => '1', x0_source => '1', x0 => '0', ex_sat => ($p{ext} ? '2' : '1'), sat_lim => '1',
                                     int_method => '1', t_sample => 'Ts', up_limit => 'inf', low_limit => '-inf',
                                     aw_method => ($p{ext} ? '2' : '1'), kbc => ($p{kbc} // '1') } }
  if ($kind eq 'goto')   { $o{p} = { Tag => $p{tag}, Visibility => '2' }; $o{show} = 'off'; $o{dir} = 'right' }
  if ($kind eq 'output') { $o{p} = { Index => $p{idx} }; $o{show} = 'off'; $o{dir} = 'right' }
  if ($kind eq 'mux')    { $o{p} = { Width => $n }; $o{show} = 'off'; $o{dir} = 'right'; $o{frame} = "[-2, -" . (10 * $n) . "; 7, " . (10 * $n) . "]" }
  my $tpl = $kind;
  push @k, nuevo($tpl, %o);
  my ($tin, undef, $w) = @{ $KIND{$kind} };
  my @tin = $tin ? @$tin : map { $_ + 2 } 0 .. $n - 1;
  for my $i (0 .. $n - 1) {
    my $e = $in[$i];
    next unless defined $e;
    my $yi = $n > 1 && !$tin ? $y + muxin($n, $i) : $y + ($kind eq 'pid' && $i == 1 ? 30 : 0);
    if (!ref $e) {                                    # etiqueta -> From local
      my $f = 'F' . (++$NF) . "_$e";
      push @k, nuevo('from', name => $f, x => $x - $w - 45, y => $yi, show => 'off', dir => 'right', p => { Tag => $e, Visibility => '2' });
      $e = [$f, 1];
    }
    push @k, sig($e->[0], $e->[1], $nom, $tin[$i]);
  }
  return [$nom, $KIND{$kind}[1]];
}
sub publica { my ($src, $tag, $x, $y) = @_; bloque('goto', 'G' . (++$NF) . "_$tag", $x, $y, { tag => $tag }, $src) }

# Scope con varios ejes; cada eje recibe el vector publicado con la etiqueta $e->[2]
sub scope_ {
  my ($nombre, $xs, $ys, @ejes) = @_;
  my $n = @ejes;
  my $sc = clonar($TPL{scope});
  set_attr($sc, 'Name', $nombre, 1);
  set_attr($sc, 'Position', "[$xs, $ys]");
  set_attr($sc, 'Show', 'on');
  my $h = 5 * $n + 10;
  set_attr($sc, 'Frame', "[-15, -$h; 15, $h]");
  set_attr($sc, 'Axes', $n, 1);
  my @c;
  for my $it (@{ $sc->{c} }) {
    next if !$it->{c} && $it->{k} =~ /^(State|SavedViews|HeaderState|PlotPalettes)$/;
    next if $it->{c} && $it->{k} eq 'Axis';
    if ($it->{c} && $it->{k} eq 'Fourier') {
      my @f = grep { !($_->{c} && $_->{k} eq 'Axis') } @{ $it->{c} };
      for my $e (@ejes) {
        push @f, { k => 'Axis', c => [ { k => 'Name', s => '' }, { k => 'AutoScale', v => 1 }, { k => 'MinValue', v => 0 },
          { k => 'MaxValue', v => 1 }, { k => 'Signals', v => '{' . join(', ', map { "\"$_\"" } @{ $e->[1] }) . '}' },
          { k => 'Untangle', v => 0 }, { k => 'KeepBaseline', v => 'off' }, { k => 'BaselineValue', v => 0 } ] };
      }
      push @c, { k => 'Fourier', c => \@f };
      next;
    }
    push @c, $it;
    if (!$it->{c} && $it->{k} eq 'ShowLegend') {
      for my $e (@ejes) {
        push @c, { k => 'Axis', c => [ { k => 'Name', s => $e->[0] }, { k => 'AutoScale', v => 1 },
          { k => 'MinValue', v => 0 }, { k => 'MaxValue', v => 1 }, { k => 'Signals', v => '{' . join(', ', map { "\"$_\"" } @{ $e->[1] }) . '}' },
          { k => 'SignalTypes', v => '[ ]' }, { k => 'Untangle', v => 0 }, { k => 'KeepBaseline', v => 'off' },
          { k => 'BaselineValue', v => 0 } ] };
      }
    }
  }
  $sc->{c} = \@c;
  push @k, $sc;
  for my $j (0 .. $n - 1) {
    my $tags = $ejes[$j][2];
    my $src;
    if (@$tags > 1) { $src = bloque('mux', 'Mux' . (++$NF), $xs - 80, $ys + 60 * ($j - ($n - 1) / 2), {}, @$tags) }
    else {
      my $f = 'F' . (++$NF) . "_$tags->[0]";
      push @k, nuevo('from', name => $f, x => $xs - 80, y => $ys + 60 * ($j - ($n - 1) / 2), show => 'off', dir => 'right',
                     p => { Tag => $tags->[0], Visibility => '2' });
      $src = [$f, 1];
    }
    push @k, sig($src->[0], $src->[1], $nombre, $j + 1);
  }
}
sub toca {
  my ($x, $f) = @_;
  for my $it (@{ $x->{c} }) {
    if ($it->{c}) { return 1 if toca($it, $f) }
    elsif (defined $it->{s} && $it->{k} =~ /^(SrcComponent|DstComponent)$/) { return 1 if $f->{ $it->{s} } }
  }
  return 0;
}
sub renombrar {
  my ($x, $de, $a) = @_;
  for my $it (@{ $x->{c} }) {
    if ($it->{c}) { renombrar($it, $de, $a) }
    elsif (defined $it->{s} && $it->{k} =~ /^(SrcComponent|DstComponent)$/ && $it->{s} eq $de) { $it->{s} = $a }
  }
}
sub quitar {                     # quita componentes por nombre y las conexiones que los tocan
  my ($s, @n) = @_;
  my %f = map { $_ => 1 } @n;
  @{ $s->{c} } = grep {
    !($_->{c} && $_->{k} eq 'Component' && $f{ attr($_, 'Name') // '' }) &&
    !($_->{c} && $_->{k} eq 'Connection' && toca($_, \%f))
  } @{ $s->{c} };
}

# =============================================================================
#  1. Initialization commands
# =============================================================================
my $INIT = <<'INI';
%% ---------- 3b. CONTROL DEL IC SEGUN LA TESIS DE E. ESPINA (U. de Chile, 2017), CAP. III ----------
%% Bloques nativos de PLECS, discretos a Ts (como se programaria en el DSP, tesis p. 23).
w_e = 2*pi*f_g;                      % frecuencia nominal [rad/s]
%% (B1) Filtro pasa-todo (APF), ec. (25): G(s) = -(s - w_e)/(s + w_e) -> -90 grados a 50 Hz, ganancia 1
%%      Tustin con prewarping en w_e: G(z) = (a z + 1)/(z + a)
k_apf = w_e/tan(w_e*Ts/2);  a_apf = (w_e - k_apf)/(w_e + k_apf);
num_APF = [a_apf 1];  den_APF = [1 a_apf];
%% (B2) PLL monofasico con APF, fig. 25 / ec. (40): PI (bloque Discrete PID Controller) sobre el error de angulo
wn_pll = 2*pi*20;  zeta_pll = 0.707;             % ~20 Hz, amortiguamiento 0.707
Kp_pll = 2*zeta_pll*wn_pll;  Ki_pll = wn_pll^2;
%% (B3) Calculo de potencia por fase: LPF ec. (26) y Notch ec. (27), en Discrete Transfer Fcn
w_c = 2*pi*5;                                    % corte del pasa-bajos [rad/s] (tau = 32 ms)
a_lp = w_c*Ts/(2 + w_c*Ts);  b_lp = (2 - w_c*Ts)/(2 + w_c*Ts);
num_LPF = [a_lp a_lp];  den_LPF = [1 -b_lp];
w_N = 2*w_e;  z_N = 0.5;  N1 = 2*z_N*w_N;        % Notch en 100 Hz, N2 = w_N, k_N = 1
k_n = w_N/tan(w_N*Ts/2);                         % prewarping: cero exacto en 100 Hz
n0 = k_n^2 + w_N^2;  n1 = 2*w_N^2 - 2*k_n^2;
d0n = k_n^2 + N1*k_n + w_N^2;  d2n = k_n^2 - N1*k_n + w_N^2;
num_N = [n0 n1 n0]/d0n;  den_N = [d0n n1 d2n]/d0n;
%% (B4) Lazo externo de potencia: Discrete PID Controller (PI) + prealimentacion 2P*/V^
S_IC  = 6000;                                    % potencia aparente del IC [VA] (margen sobre 5 kW)
I_max = sqrt(2)*S_IC/Vg_rms;                     % limite de amplitud de corriente [A]
Kp_P  = 2/Vg_pk;  Ki_P = Kp_P*w_c;               % [A/W], [A/(W s)]: cero del PI sobre el polo del LPF
Kbc_P = Ki_P/Kp_P;                               % anti-windup por recalculo (sugerencia PLECS para PI: Ki/Kp)
%% Consigna de potencia reactiva del IC 1 (ensayo del canal Q)
t_q1  = [0 1.7 1.7001 1e6];
Q_IC1 = [0 0 2000 2000];                         % [var] (> 0: el IC entrega reactiva inductiva)

INI
{
  my ($nodo) = grep { !$_->{c} && $_->{k} eq 'InitializationCommands' } @{ $P->{c} };
  die "Sin InitializationCommands\n" unless $nodo;
  my $s = $nodo->{s};
  my $ini = $INIT; $ini =~ s/\x5c/\x5c\x5c/g; $ini =~ s/"/\x5c"/g; $ini =~ s/\n/\x5cn/g;
  $s =~ s/(%% ---------- 4\. SUBESTACION)/$ini$1/ or die "No encontre la seccion 4 del init\n";
  $s =~ s/Vg_rms = 230;/Vg_rms = 220;/;
  $s =~ s/El bloque IC usa P\* > 0 = importa \(igual que MicroRed_ACDC_IC\): P\* = -P_IC\./Control del IC: tesis Espina (APF + PLL + P\/Q + PR), solo bloques nativos. P* = P_IC (convencion generador)./;
  $nodo->{s} = $s;
}

# =============================================================================
#  2. Subsistema IC: solo la planta (modelo promedio) y sus sensores, con bloques nativos
# =============================================================================
{
  my $s = schematic($IC);
  quitar($s, 'F_pa_v', 'F_pa_i', 'Mux_pac', 'p_ac = v_g i_ac', 'Promedio 1 ciclo (P)', 'G_icp_Pac',
             'F_qa_v', 'v_g retrasada T/4', 'F_qa_i', 'Mux_qac', 'q_ac = v_g(t-T/4) i_ac', 'Promedio 1 ciclo (Q)',
             'G_icp_Qac', 'Mux_med', 'P_ac, Q_ac, V_dc, P_dc (medidas)', 'F_med_P_ac', 'F_med_Q_ac', 'F_med_V_dc', 'F_med_P_dc',
             'Mux_b', 'i_dc = v_inv i_ac / V_dc', 'Mux_pdc', 'P_dc = V_dc i_dc');
  # balance de potencia del puente con un Product nativo: i_dc = v_inv * i_ac / V_dc
  @k = ();
  mk('prod', 'i_dc = v_inv x i_ac div V_dc', 440, 580, { ops => '**/' });
  w('F_b_v', 1, 'i_dc = v_inv x i_ac div V_dc', 2, [400, 540], [400, 570]);
  w('F_b_i', 1, 'i_dc = v_inv x i_ac div V_dc', 3);
  w('Vdc >= Vdc_min', 2, 'i_dc = v_inv x i_ac div V_dc', 4, [390, 610], [390, 590]);
  push @k, sig('i_dc = v_inv x i_ac div V_dc', 1, 'G_idc_cmd', 1);
  mk('prod', 'P_dc = V_dc x i_dc', 880, 600, { ops => '**' });
  w('F_p_V', 1, 'P_dc = V_dc x i_dc', 2, [840, 585], [840, 595]);
  w('F_p_i', 1, 'P_dc = V_dc x i_dc', 3, [840, 615], [840, 605]);
  push @k, conn('Signal', 'P_dc = V_dc x i_dc', 1, { br => [ { dst => ['P_IC (a la fase)', 1] }, { pts => [[940, 600], [940, 640]], dst => ['G_icp_Pdc', 1] } ] });
  push @{ $s->{c} }, @k;
  set_attr(buscar($IC, 'P_IC (a la fase)'), 'Name', 'P_dc instantanea', 1);
  renombrar($s, 'P_IC (a la fase)', 'P_dc instantanea');
  set_attr(buscar($IC, 'V_dc, i_dc, v_g, i_ac (al primario IC)'), 'Name', 'V_dc, i_dc, v_g, i_ac (al control)', 1);
  renombrar($s, 'V_dc, i_dc, v_g, i_ac (al primario IC)', 'V_dc, i_dc, v_g, i_ac (al control)');
  set_attr(buscar($IC, 'v_inv* (del primario IC)'), 'Name', 'v_inv* (del control)', 1);
  renombrar($s, 'v_inv* (del primario IC)', 'v_inv* (del control)');
  my @c = @{ $IC->{c} };                         # se quita el terminal 8 (ultimo) del bloque IC
  my ($ult) = grep { $c[$_]{c} && $c[$_]{k} eq 'Terminal' } reverse 0 .. $#c;
  splice @c, $ult, 1;
  $IC->{c} = \@c;
  my $md = attr($IC, 'MaskDisplay');
  $md =~ s/\x5cnIcon:text\(78, 50, 'med'\)//;
  $md =~ s/\x5cnIcon:text\(0, -58, 'med'\)//;
  set_attr($IC, 'MaskDisplay', $md, 1);
  push @{ $s->{c} },
    nota(820, 560, titulo('Planta: modelo promedio del puente H', '#455A64'),
         linea('v_inv impuesta por el control &middot; i_dc = v_inv i_ac / V_dc (balance de potencia, sin p&eacute;rdidas)'),
         linea('Sensores: V_dc, i_dc, v_g, i_ac. Sentido medido: i_ac &gt; 0 entra al IC; i_dc &gt; 0 entra al bus DC.'),
         linea('El c&aacute;lculo de P y Q est&aacute; en el control (como en el DSP de la tesis).'));
}

# =============================================================================
#  3. El control nuevo (reemplaza "Primario IC (g-f)"), solo bloques nativos.
#     Se ordena como diagrama de bloques: 7 subsistemas B0..B6 (sin mascara, se ven los nombres
#     de sus puertos), cableados entre si por senales con nombre. Dentro de cada subsistema,
#     los bloques nativos van unidos con cables reales y rectos.
#     Terminales del control: 1 P* (arriba) | 2 mediciones (abajo) | 3 v_inv* (abajo) | 4 Q* (arriba) | 5 med (derecha)
# =============================================================================
my %C = (b0 => '#455A64', b1 => '#6A1B9A', b2 => '#1F5FAF', b3 => '#E77500', b4 => '#2E7D32', b5 => '#00838F', b6 => '#C62828');

# --- utilidades para armar un subsistema ---
sub mk  { bloque($_[0], $_[1], $_[2], $_[3], $_[4] // {}) }            # crea el bloque sin cablear
sub w   { my ($s, $st, $d, $dt, @p) = @_; push @k, sig($s, $st, $d, $dt, @p) }   # cable con puntos de quiebre
sub pin { my ($nom, $idx, $x, $y) = @_; push @k, nuevo('input', name => $nom, x => $x, y => $y, show => 'on', dir => 'right', lab => 'north', p => { Index => $idx }) }
sub pout { my ($nom, $idx, $x, $y) = @_; push @k, nuevo('output', name => $nom, x => $x, y => $y, show => 'on', dir => 'right', lab => 'north', p => { Index => $idx }) }
sub pgoto  { my ($tag, $x, $y) = @_; my $n = "G_$tag"; push @k, nuevo('goto', name => $n, x => $x, y => $y, show => 'off', dir => 'right', p => { Tag => $tag, Visibility => '2' }); $n }
sub pfrom  { my ($tag, $x, $y, $sfx) = @_; my $n = "F_$tag" . ($sfx // ''); push @k, nuevo('from', name => $n, x => $x, y => $y, show => 'off', dir => 'right', p => { Tag => $tag, Visibility => '2' }); $n }
# subsistema sin mascara: entradas a la izquierda, salidas a la derecha, en el orden dado
sub subsis {
  my ($nombre, $x, $y, $ins, $outs, $items) = @_;
  my $n = @$ins > @$outs ? scalar @$ins : scalar @$outs;
  my $h = 20 * $n + 10; my $wd = 70;
  my $s = clonar($PR);
  set_attr($s, 'Name', $nombre, 1);
  set_attr($s, 'Position', "[$x, $y]");
  set_attr($s, 'Frame', "[-$wd, -$h; $wd, $h]");
  set_attr($s, 'Show', 'on');
  set_attr($s, 'LabelPosition', 'south');
  my @c = grep { !($_->{c} && ($_->{k} eq 'Terminal' || $_->{k} eq 'Schematic')) && !(!$_->{c} && $_->{k} =~ /^Mask/) } @{ $s->{c} };
  my $pos = sub { my ($i, $m) = @_; -20 * ($m - 1) + 40 * $i };
  push @c, { k => 'Terminal', c => [ { k => 'Type', v => 'Input' }, { k => 'Position', v => "[-$wd, " . $pos->($_, scalar @$ins) . "]" },
                                     { k => 'Direction', v => 'left' } ] } for 0 .. $#$ins;
  push @c, { k => 'Terminal', c => [ { k => 'Type', v => 'Output' }, { k => 'Position', v => '[' . ($wd + 4) . ', ' . $pos->($_, scalar @$outs) . "]" },
                                     { k => 'Direction', v => 'right' } ] } for 0 .. $#$outs;
  my ($sch0) = grep { $_->{c} && $_->{k} eq 'Schematic' } @{ $PR->{c} };
  push @c, { k => 'Schematic', c => [ (grep { !$_->{c} } @{ $sch0->{c} }), @$items ] };
  $s->{c} = \@c;
  return ($s, map { [$x - $wd, $y + $pos->($_, scalar @$ins)] } 0 .. $#$ins), $s;
}
my @SUB;   # [componente, ins, outs]

# ---------------- B0 · convencion generador ----------------
@k = ();
pin('i_ac', 1, 50, 60);  mk('gain', 'i_o = -i_ac', 170, 60, { K => '-1' });  pout('i_o', 4, 290, 60);
w('i_ac', 1, 'i_o = -i_ac', 1);  w('i_o = -i_ac', 2, 'i_o', 1);
pin('V_dc', 2, 50, 120);  pin('i_dc', 3, 50, 170);
mk('prod', 'V_dc x i_dc', 170, 140, { ops => '**' });  mk('gain', 'p_dc = -V_dc i_dc', 270, 140, { K => '-1' });  pout('p_dc', 5, 380, 140);
w('V_dc', 1, 'V_dc x i_dc', 2, [130, 120], [130, 135]);  w('i_dc', 1, 'V_dc x i_dc', 3, [130, 170], [130, 145]);
w('V_dc x i_dc', 1, 'p_dc = -V_dc i_dc', 1);  w('p_dc = -V_dc i_dc', 2, 'p_dc', 1);
push @k, nota(200, 10, linea('El amper&iacute;metro del IC mide i_ac entrando: i_o = -i_ac sale hacia la fase (convenci&oacute;n generador).'));
push @SUB, ['B0 Convencion generador', ['i_ac', 'V_dc', 'i_dc'], ['i_o', 'p_dc'], [@k]];

# ---------------- B1 · APF ----------------
@k = ();
pin('v_g', 1, 50, 60);  mk('dtf', 'APF (ec. 25)', 190, 60, { num => 'num_APF', den => 'den_APF' });  pout('v_beta', 2, 330, 60);
w('v_g', 1, 'APF (ec. 25)', 1);  w('APF (ec. 25)', 2, 'v_beta', 1);
push @k, nota(190, 10, linea('G(s) = -(s - w_e)/(s + w_e): ganancia 1, desfase -90&deg; a 50 Hz &rarr; v_beta = v_g atrasada 90&deg;'));
push @SUB, ['B1 APF', ['v_g'], ['v_beta'], [@k]];

# ---------------- B2 · PLL monofasico con APF (fig. 25, ec. 40) ----------------
@k = ();
pin('v_alfa (= v_g)', 1, 50, 80);  pin('v_beta', 2, 50, 240);
mk('math', 'v_a^2', 200, 120, { op => 'square' });  mk('math', 'v_b^2', 200, 190, { op => 'square' });
mk('sum', 'v_a^2 + v_b^2', 290, 155, { signos => '++' });  mk('math', 'raiz', 370, 155, { op => 'sqrt' });
mk('sat', 'V^ >= Vg_pk div 2', 450, 155, { lo => '0.5*Vg_pk', hi => 'inf' });  pout('V^', 5, 570, 155);
mk('prod', 'v^a = v_a div V^', 600, 85, { ops => '*/' });  mk('prod', 'v^b = v_b div V^', 600, 235, { ops => '/*' });
mk('trig', 'cos(th)', 600, 330, { op => 'cos' });  mk('trig', 'sin(th)', 600, 390, { op => 'sin' });
mk('prod', 'v^b cos(th)', 740, 285, { ops => '**' });  mk('prod', 'v^a sin(th)', 740, 385, { ops => '**' });
mk('sum', 'xi (ec. 40)', 840, 335, { signos => '+-' });
mk('pid', 'PI del PLL', 960, 335, { kp => 'Kp_pll', ki => 'Ki_pll' });
mk('const', 'w_e', 960, 260, { v => 'w_e' });
mk('sum', 'w = w_e + dw', 1080, 300, { signos => '++' });
mk('dint', 'th = integral de w', 1180, 300);
pout('th', 3, 1330, 300);  pout('w', 4, 1210, 230);  pout('xi', 6, 960, 430);
w('v_alfa (= v_g)', 1, 'v_a^2', 2, [150, 80], [150, 120]);  w('v_alfa (= v_g)', 1, 'v^a = v_a div V^', 2);
w('v_beta', 1, 'v_b^2', 2, [150, 240], [150, 190]);  w('v_beta', 1, 'v^b = v_b div V^', 3);
w('v_a^2', 1, 'v_a^2 + v_b^2', 2, [250, 120], [250, 150]);  w('v_b^2', 1, 'v_a^2 + v_b^2', 3, [250, 190], [250, 160]);
w('v_a^2 + v_b^2', 1, 'raiz', 2);  w('raiz', 1, 'V^ >= Vg_pk div 2', 1);
w('V^ >= Vg_pk div 2', 2, 'V^', 1);
w('V^ >= Vg_pk div 2', 2, 'v^a = v_a div V^', 3, [530, 155], [530, 90]);
w('V^ >= Vg_pk div 2', 2, 'v^b = v_b div V^', 2, [530, 155], [530, 230]);
w('v^b = v_b div V^', 1, 'v^b cos(th)', 2, [690, 235], [690, 280]);  w('cos(th)', 2, 'v^b cos(th)', 3, [680, 330], [680, 290]);
w('v^a = v_a div V^', 1, 'v^a sin(th)', 2, [710, 85], [710, 380]);  w('sin(th)', 2, 'v^a sin(th)', 3, [700, 390]);
w('v^b cos(th)', 1, 'xi (ec. 40)', 2, [800, 285], [800, 330]);  w('v^a sin(th)', 1, 'xi (ec. 40)', 3, [800, 385], [800, 340]);
w('xi (ec. 40)', 1, 'PI del PLL', 1);  w('xi (ec. 40)', 1, 'xi', 1, [880, 335], [880, 430]);
w('w_e', 1, 'w = w_e + dw', 2, [1040, 260], [1040, 295]);  w('PI del PLL', 2, 'w = w_e + dw', 3, [1050, 335], [1050, 305]);
w('w = w_e + dw', 1, 'th = integral de w', 1);  w('w = w_e + dw', 1, 'w', 1, [1130, 300], [1130, 230]);
w('th = integral de w', 2, 'th', 1);
w('th = integral de w', 2, 'cos(th)', 1, [1250, 300], [1250, 470], [560, 470], [560, 330]);
w('th = integral de w', 2, 'sin(th)', 1, [1250, 300], [1250, 470], [560, 470], [560, 390]);
push @k, nota(330, 20, linea('Amplitud: V^ = sqrt(v_a^2 + v_b^2)')),
         nota(830, 200, linea('Error de &aacute;ngulo (ec. 40): xi = v^b cos(th) - v^a sin(th) = sin(th_g - th)')),
         nota(900, 500, linea('Lazo del PLL: xi &rarr; PI &rarr; w = w_e + dw &rarr; integral &rarr; th (realimentado a cos y sin)'));
push @SUB, ['B2 PLL monofasico (APF)', ['v_alfa (= v_g)', 'v_beta'], ['th', 'w', 'V^', 'xi'], [@k]];

# ---------------- B3 · calculo de P y Q por fase (ec. 23-29) ----------------
@k = ();
pin('v_g', 1, 50, 60);  pin('i_o', 3, 50, 140);  pin('v_beta', 2, 50, 220);  pin('p_dc', 4, 50, 300);
mk('prod', 'p = v_g i_o (ec. 23)', 220, 100, { ops => '**' });  mk('prod', 'q = v_beta i_o (ec. 24)', 220, 180, { ops => '**' });
w('v_g', 1, 'p = v_g i_o (ec. 23)', 2, [170, 60], [170, 95]);  w('i_o', 1, 'p = v_g i_o (ec. 23)', 3, [170, 140], [170, 105]);
w('i_o', 1, 'q = v_beta i_o (ec. 24)', 2, [160, 140], [160, 175]);
w('v_beta', 1, 'q = v_beta i_o (ec. 24)', 3, [170, 220], [170, 185]);
for my $r (['P', 'p = v_g i_o (ec. 23)', 100, 5], ['Q', 'q = v_beta i_o (ec. 24)', 180, 6], ['P_dc', 'p_dc', 300, 7]) {
  my ($t, $src, $y, $idx) = @$r;
  mk('dtf', "LPF $t (ec. 26)", 350, $y, { num => 'num_LPF', den => 'den_LPF' });
  mk('dtf', "Notch $t (ec. 27)", 480, $y, { num => 'num_N', den => 'den_N' });
  pout($t, $idx, 610, $y);
  w($src, 1, "LPF $t (ec. 26)", 1);  w("LPF $t (ec. 26)", 2, "Notch $t (ec. 27)", 1);  w("Notch $t (ec. 27)", 2, $t, 1);
}
push @k, nota(350, 20, linea('producto v&middot;i &rarr; pasa-bajos (w_c = 2&pi;&middot;5 rad/s) &rarr; Notch en 100 Hz = valor medio'));
push @SUB, ['B3 Potencias P y Q', ['v_g', 'v_beta', 'i_o', 'p_dc'], ['P', 'Q', 'P_dc'], [@k]];

# ---------------- B4 · lazo externo de potencia ----------------
@k = ();
pin('V^', 5, 50, 500);  pgoto('V4', 110, 500);  w('V^', 1, 'G_V4', 1);
for my $c (['P', 1, 3, 0, 'Id'], ['Q', 2, 4, 260, 'Iq']) {
  my ($t, $iref, $imed, $dy, $sal) = @$c;
  my $y0 = 60 + $dy;
  pin("$t*", $iref, 50, $y0);  pin($t, $imed, 230, $y0 + 35);
  mk('dtf', "LPF $t*", 180, $y0, { num => 'num_LPF', den => 'den_LPF' });
  mk('sum', "e_$t", 300, $y0 + 5, { signos => '+-' });
  mk('pid', "PI de potencia $t", 440, $y0 + 5, { kp => 'Kp_P', ki => 'Ki_P', ext => 1, kbc => 'Kbc_P' });
  mk('gain', "2 x $t*", 180, $y0 + 80, { K => '2' });
  mk('prod', "prealim. 2$t* div V^", 300, $y0 + 85, { ops => '*/' });
  pfrom('V4', 250, $y0 + 90, $t);
  mk('sum', "${sal}_u = prealim. + PI", 560, $y0 + 10, { signos => '++' });
  push @k, conn('Signal', "$t*", 1, { br => [ { dst => ["LPF $t*", 1] }, { pts => [[110, $y0], [110, $y0 + 80]], dst => ["2 x $t*", 1] } ] });
  w("LPF $t*", 2, "e_$t", 2);  w($t, 1, "e_$t", 3, [270, $y0 + 35], [270, $y0 + 10]);
  w("e_$t", 1, "PI de potencia $t", 1);
  w("2 x $t*", 2, "prealim. 2$t* div V^", 2);  w("F_V4$t", 1, "prealim. 2$t* div V^", 3);
  w("PI de potencia $t", 2, "${sal}_u = prealim. + PI", 2);
  w("prealim. 2$t* div V^", 1, "${sal}_u = prealim. + PI", 3, [510, $y0 + 85], [510, $y0 + 15]);
  # anti-windup: u* = I saturada - prealimentacion, devuelta al puerto u* del PI
  mk('sum', "u*_$t = $sal - prealim.", 580, $y0 + 125, { signos => '-+' });
  w("prealim. 2$t* div V^", 1, "u*_$t = $sal - prealim.", 2, [490, $y0 + 85], [490, $y0 + 120]);
  pfrom("${sal}4", 520, $y0 + 130, 'aw');  w("F_${sal}4aw", 1, "u*_$t = $sal - prealim.", 3);
  pgoto("u_$t", 660, $y0 + 125);  w("u*_$t = $sal - prealim.", 1, "G_u_$t", 1);
  pfrom("u_$t", 360, $y0 - 10);  w("F_u_$t", 1, "PI de potencia $t", 6);
}
# canal P: saturacion fija
mk('sat', '|Id| <= I_max', 650, 70, { lo => '-I_max', hi => 'I_max' });
w('Id_u = prealim. + PI', 1, '|Id| <= I_max', 1);
pout('Id', 6, 820, 70);  w('|Id| <= I_max', 2, 'Id', 1);  pgoto('Id4', 760, 110);  w('|Id| <= I_max', 2, 'G_Id4', 1, [710, 70], [710, 110]);
# canal Q: limite variable L = sqrt(I_max^2 - Id^2), con min y max
pfrom('Id4', 180, 560, 'L');  mk('math', 'Id^2', 260, 560, { op => 'square' });  mk('const', 'I_max^2', 260, 610, { v => 'I_max^2' });
mk('sum', 'I_max^2 - Id^2', 380, 565, { signos => '-+' });  mk('abs', '|.|', 460, 565);  mk('math', 'L = raiz', 540, 565, { op => 'sqrt' });
mk('gain', '-L', 640, 620, { K => '-1' });  pgoto('L', 660, 565);  pgoto('mL', 720, 620);
w('F_Id4L', 1, 'Id^2', 2);  w('Id^2', 1, 'I_max^2 - Id^2', 2);  w('I_max^2', 1, 'I_max^2 - Id^2', 3, [340, 610], [340, 570]);
w('I_max^2 - Id^2', 1, '|.|', 1);  w('|.|', 2, 'L = raiz', 2);  w('L = raiz', 1, 'G_L', 1);  w('L = raiz', 1, '-L', 1, [600, 565], [600, 620]);
w('-L', 2, 'G_mL', 1);
mk('minmax', 'min(Iq_u, L)', 660, 335, { op => 'min' });  mk('minmax', 'max(., -L)', 770, 340, { op => 'max' });
w('Iq_u = prealim. + PI', 1, 'min(Iq_u, L)', 2);  pfrom('L', 610, 340);  w('F_L', 1, 'min(Iq_u, L)', 3);
w('min(Iq_u, L)', 1, 'max(., -L)', 2);  pfrom('mL', 720, 345);  w('F_mL', 1, 'max(., -L)', 3);
pout('Iq', 7, 900, 340);  w('max(., -L)', 1, 'Iq', 1);  pgoto('Iq4', 960, 390);  w('max(., -L)', 1, 'G_Iq4', 1, [830, 340], [830, 390]);
push @k, nota(420, 10, linea('Canal P: LPF de la consigna &middot; error &middot; PI (Discrete PID) + prealimentaci&oacute;n 2P*/V^ &middot; l&iacute;mite I_max &middot; anti-windup por u*')),
         nota(420, 270, linea('Canal Q: igual, con l&iacute;mite variable |Iq| &lt;= L (prioridad a P)')),
         nota(420, 660, linea('L = sqrt(I_max^2 - Id^2): corriente que deja libre la potencia activa'));
push @SUB, ['B4 Lazo de potencia', ['P*', 'Q*', 'P', 'Q', 'V^'], ['Id', 'Iq'], [@k]];

# ---------------- B5 · referencia de corriente ----------------
@k = ();
pin('Id', 1, 50, 60);  pin('th', 3, 50, 130);  pin('Iq', 2, 50, 200);
mk('trig', 'cos(th)', 220, 100, { op => 'cos' });  mk('trig', 'sin(th)', 220, 160, { op => 'sin' });
mk('prod', 'Id cos(th)', 330, 65, { ops => '**' });  mk('prod', 'Iq sin(th)', 330, 195, { ops => '**' });
mk('sum', 'i* = Id cos + Iq sin', 440, 130, { signos => '++' });  pout('i*', 4, 560, 130);  w('i* = Id cos + Iq sin', 1, 'i*', 1);
w('th', 1, 'cos(th)', 1, [150, 130], [150, 100]);  w('th', 1, 'sin(th)', 1, [150, 130], [150, 160]);
w('Id', 1, 'Id cos(th)', 2);  w('cos(th)', 2, 'Id cos(th)', 3, [290, 100], [290, 70]);
w('sin(th)', 2, 'Iq sin(th)', 2, [290, 160], [290, 190]);  w('Iq', 1, 'Iq sin(th)', 3);
w('Id cos(th)', 1, 'i* = Id cos + Iq sin', 2, [400, 65], [400, 125]);  w('Iq sin(th)', 1, 'i* = Id cos + Iq sin', 3, [400, 195], [400, 135]);
push @k, nota(300, 10, linea('cos(th) en fase con v_g (corriente activa) &middot; sin(th) atrasada 90&deg; (reactiva)'));
push @SUB, ['B5 Referencia de corriente', ['Id', 'Iq', 'th'], ['i*'], [@k]];

# ---------------- B6 · lazo interno de corriente ----------------
@k = ();
pin('i*', 1, 50, 55);  pin('i_o', 2, 50, 100);  pin('v_g', 3, 50, 150);  pin('V_dc', 4, 50, 220);
mk('sum', 'e_i = i* - i_o', 170, 60, { signos => '+-' });  mk('dtf', 'PR 50 Hz (Tustin)', 300, 60, { num => 'num_PR', den => 'den_PR' });
mk('sum', 'v_inv* = v_g + v_L', 430, 65, { signos => '++' });  mk('minmax', 'min(v, V_dc)', 540, 70, { op => 'min' });
mk('minmax', 'max(v, -V_dc)', 650, 75, { op => 'max' });  mk('gain', '-V_dc', 430, 250, { K => '-1' });
pout('v_inv*', 5, 770, 75);
w('i*', 1, 'e_i = i* - i_o', 2);  w('i_o', 1, 'e_i = i* - i_o', 3, [130, 100], [130, 65]);
w('e_i = i* - i_o', 1, 'PR 50 Hz (Tustin)', 1);  w('PR 50 Hz (Tustin)', 2, 'v_inv* = v_g + v_L', 2);
w('v_g', 1, 'v_inv* = v_g + v_L', 3, [390, 150], [390, 70]);
w('v_inv* = v_g + v_L', 1, 'min(v, V_dc)', 2);  w('V_dc', 1, 'min(v, V_dc)', 3, [500, 220], [500, 75]);
w('V_dc', 1, '-V_dc', 1, [380, 220], [380, 250]);
w('min(v, V_dc)', 1, 'max(v, -V_dc)', 2);  w('-V_dc', 2, 'max(v, -V_dc)', 3, [610, 250], [610, 80]);
w('max(v, -V_dc)', 1, 'v_inv*', 1);
push @k, nota(330, 10, linea('PR: seguimiento sin error a 50 Hz &middot; v_inv* = v_g + v_L (prealimentaci&oacute;n) &middot; |v_inv*| &lt;= V_dc'));
push @SUB, ['B6 Lazo de corriente (PR)', ['i*', 'i_o', 'v_g', 'V_dc'], ['v_inv*'], [@k]];

# ---------------- nivel superior del control: diagrama de bloques ----------------
# Cada subsistema recibe sus entradas desde etiquetas (From) pegadas a su terminal y publica
# sus salidas con Goto pegados a su terminal: se lee como un diagrama de bloques con nombres.
@k = ();
my %pos = ('B0 Convencion generador' => [380, 380], 'B1 APF' => [380, 620],
           'B2 PLL monofasico (APF)' => [700, 640], 'B3 Potencias P y Q' => [700, 330],
           'B4 Lazo de potencia' => [1040, 330], 'B5 Referencia de corriente' => [1360, 330],
           'B6 Lazo de corriente (PR)' => [1360, 640]);
my %col = ('B0 Convencion generador' => $C{b0}, 'B1 APF' => $C{b1}, 'B2 PLL monofasico (APF)' => $C{b2},
           'B3 Potencias P y Q' => $C{b3}, 'B4 Lazo de potencia' => $C{b4}, 'B5 Referencia de corriente' => $C{b5},
           'B6 Lazo de corriente (PR)' => $C{b6});
# nombre de etiqueta de cada puerto (las senales del diagrama)
my %tagde = ('v_alfa (= v_g)' => 'v_g', 'V^' => 'Vpk', 'i*' => 'iref', 'P*' => 'P_ref', 'Q*' => 'Q_ref', 'v_inv*' => 'vinv',
             'th' => 'th', 'w' => 'w', 'xi' => 'xi');
my $tag = sub { my $p = shift; $tagde{$p} // $p };
my %texto = ('B0 Convencion generador' => 'B0 &middot; signos: i_o = -i_ac, p_dc',
             'B1 APF' => 'B1 &middot; APF (ec. 25): v_beta',
             'B2 PLL monofasico (APF)' => 'B2 &middot; PLL (fig. 25, ec. 40): th, w, V^',
             'B3 Potencias P y Q' => 'B3 &middot; P y Q por fase (ec. 23-29)',
             'B4 Lazo de potencia' => 'B4 &middot; PI de potencia: Id, Iq',
             'B5 Referencia de corriente' => 'B5 &middot; i* = Id cos + Iq sin',
             'B6 Lazo de corriente (PR)' => 'B6 &middot; PR: v_inv*');
my %usado;
for my $sb (@SUB) {
  my ($nom, $ins, $outs, $items) = @$sb;
  my ($x, $y) = @{ $pos{$nom} };
  my ($comp) = subsis($nom, $x, $y, $ins, $outs, $items);
  push @k, $comp;
  my $n = @$ins > @$outs ? scalar @$ins : scalar @$outs;
  for my $i (0 .. $#$ins) {
    my $yi = $y - 20 * (@$ins - 1) + 40 * $i;
    my $t = $tag->($ins->[$i]);
    my $f = 'F_' . $t . '_' . (++$usado{$t});
    push @k, nuevo('from', name => $f, x => $x - 70 - 45, y => $yi, show => 'off', dir => 'right', p => { Tag => $t, Visibility => '2' }),
             sig($f, 1, $nom, $i + 1);
  }
  for my $j (0 .. $#$outs) {
    my $yo = $y - 20 * (@$outs - 1) + 40 * $j;
    my $t = $tag->($outs->[$j]);
    push @k, nuevo('goto', name => "G_$t", x => $x + 74 + 45, y => $yo, show => 'off', dir => 'right', p => { Tag => $t, Visibility => '2' }),
             sig($nom, @$ins + $j + 1, "G_$t", 1);
  }
  push @k, nota($x, $y - 20 * $n - 40, titulo($texto{$nom}, $col{$nom}));
}
# entradas y salidas del control
push @k,
  nuevo('input', name => 'P* (consigna)', x => 60, y => 120, show => 'on', dir => 'right', p => { Index => 1 }),
  nuevo('goto', name => 'G_P_ref', x => 130, y => 120, show => 'off', dir => 'right', p => { Tag => 'P_ref', Visibility => '2' }),
  sig('P* (consigna)', 1, 'G_P_ref', 1),
  nuevo('input', name => 'Q* (consigna)', x => 60, y => 180, show => 'on', dir => 'right', p => { Index => 4 }),
  nuevo('goto', name => 'G_Q_ref', x => 130, y => 180, show => 'off', dir => 'right', p => { Tag => 'Q_ref', Visibility => '2' }),
  sig('Q* (consigna)', 1, 'G_Q_ref', 1),
  nuevo('input', name => 'V_dc, i_dc, v_g, i_ac (del IC)', x => 60, y => 400, show => 'on', dir => 'right', p => { Index => 2 }),
  nuevo('demux', name => 'Demux_med', x => 110, y => 400, show => 'off', dir => 'right', p => { Width => 4 }),
  sig('V_dc, i_dc, v_g, i_ac (del IC)', 1, 'Demux_med', 1);
for (['V_dc', 0], ['i_dc', 1], ['v_g', 2], ['i_ac', 3]) {
  push @k, nuevo('goto', name => "G_$_->[0]", x => 170, y => 400 + muxin(4, $_->[1]), show => 'off', dir => 'right',
                 p => { Tag => $_->[0], Visibility => '2' }),
           sig('Demux_med', $_->[1] + 2, "G_$_->[0]", 1);
}
@k = (@k);
my $mx = bloque('mux', 'Mux_med', 1700, 330, {}, 'P', 'Q', 'V_dc', 'P_dc');
bloque('output', 'med = [P, Q, V_dc, P_dc]', 1750, 330, { idx => 5 }, $mx);
push @k, nuevo('from', name => 'F_vinv_out', x => 1640, y => 640, show => 'off', dir => 'right', p => { Tag => 'vinv', Visibility => '2' }),
         nuevo('output', name => 'v_inv* (al IC)', x => 1700, y => 640, show => 'on', dir => 'right', p => { Index => 3 }),
         sig('F_vinv_out', 1, 'v_inv* (al IC)', 1);
push @k, nota(900, 90, titulo('Control del IC seg&uacute;n la tesis de E. Espina (2017), cap. III', '#37474F', 12),
              linea('Se lee de izquierda a derecha: mediciones &rarr; B0 &rarr; B1 &rarr; B2 (PLL) y B3 (P, Q) &rarr; B4 (PI de potencia) &rarr; B5 (i*) &rarr; B6 (PR) &rarr; v_inv*'),
              linea('Doble clic en cada bloque para ver sus bloques nativos. Las se&ntilde;ales viajan con nombre (From/Goto).'));
# --- scopes internos ---
scope_('Scope potencia', 600, 900, ['P [W]', ['P*', 'P medida'], ['P_ref', 'P']],
       ['Q [var]', ['Q*', 'Q medida'], ['Q_ref', 'Q']], ['Id, Iq [A]', ['Id', 'Iq'], ['Id', 'Iq']]);
scope_('Scope PLL', 1000, 900, ['w [rad/s]', ['w'], ['w']], ['V^ [V]', ['V^'], ['Vpk']], ['xi', ['xi'], ['xi']]);
scope_('Scope corriente', 1400, 900, ['i [A]', ['i*', 'i_o'], ['iref', 'i_o']], ['v [V]', ['v_g', 'v_beta'], ['v_g', 'v_beta']]);

my $NUEVO = clonar($PR);
set_attr($NUEVO, 'Name', $CTL, 1);
set_attr($NUEVO, 'Frame', '[-85, -65; 85, 65]');
set_attr($NUEVO, 'MaskDisplay', join('\n',
  "Icon:text(0, -45, 'Control IC (tesis Espina)')",
  "Icon:line({-75, -35, -35, -75, -75}, {-25, -25, 5, 5, -25})", "Icon:text(-55, -10, 'APF')",
  "Icon:line({-30, 10, 10, -30, -30}, {-25, -25, 5, 5, -25})", "Icon:text(-10, -10, 'PLL')",
  "Icon:line({15, 75, 75, 15, 15}, {-25, -25, 5, 5, -25})", "Icon:text(45, -10, 'P, Q')",
  "Icon:line({-40, 0, 0, -40, -40}, {15, 15, 40, 40, 15})", "Icon:text(-20, 28, 'PI P,Q')",
  "Icon:line({10, 50, 50, 10, 10}, {15, 15, 40, 40, 15})", "Icon:text(30, 28, 'PR')",
  "Icon:text(-15, -56, 'P*')", "Icon:text(-55, -56, 'Q*')", "Icon:text(-45, 56, 'v*')",
  "Icon:text(15, 56, 'med')", "Icon:text(70, 10, 'out')"), 1);
{
  my @c = grep { !($_->{c} && ($_->{k} eq 'Terminal' || $_->{k} eq 'Schematic')) } @{ $NUEVO->{c} };
  for my $t (['Input', [-15, -65], 'up'], ['Input', [15, 65], 'down'], ['Output', [-45, 69], 'down'],
             ['Input', [-55, -65], 'up'], ['Output', [89, 10], 'right']) {
    push @c, { k => 'Terminal', c => [ { k => 'Type', v => $t->[0] }, { k => 'Position', v => "[$t->[1][0], $t->[1][1]]" },
                                       { k => 'Direction', v => $t->[2] } ] };
  }
  my ($sch0) = grep { $_->{c} && $_->{k} eq 'Schematic' } @{ $PR->{c} };
  my @cab = grep { !$_->{c} } @{ $sch0->{c} };
  for my $b (@k) { set_attr($b, 'Show', 'off') if $b->{k} eq 'Component' && attr($b, 'Type') =~ /^(Input|Output)$/ }
  push @c, { k => 'Schematic', c => [ @cab, @k ] };
  $NUEVO->{c} = \@c;
}

# =============================================================================
#  4. Nivel de la unidad "IC 1 + MR 1": sin inversiones de signo; consigna de Q; scope con P, Q y V_dc
# =============================================================================
{
  my $s = schematic($UNI);
  my @fuera = ('P* = -P_IC', 'Mux_u', 'F_u_0', 'F_u_1', 'F_u_2', 'F_u_3', 'P_IC = -P_ac', 'Q_ac', 'V_dc', 'P_DC = -P_dc',
               'F_s_ref', 'F_s_med', 'P_IC medida', 'Mux_sP', 'G_sP', 'F_s_V', 'V_dc medida', 'G_sV',
               'Scope IC + MR', 'F_Scope IC + MR_0', 'F_Scope IC + MR_1', 'G_ic_Pdc');
  my %f = map { $_ => 1 } @fuera;
  my @c;
  for my $it (@{ $s->{c} }) {
    next if $it->{c} && $it->{k} eq 'Component' && $f{ attr($it, 'Name') // '' };
    next if $it->{c} && $it->{k} eq 'Connection' && toca($it, \%f);
    next if $it->{c} && $it->{k} eq 'Connection' && (attr($it, 'SrcComponent') // '') eq 'IC'
            && (attr($it, 'SrcTerminal') // '') =~ /^(5|8)$/;
    next if $it->{c} && $it->{k} eq 'Annotation' && (attr($it, 'Name') // '') =~ /salida med|Scope1, Scope2/;
    if ($it->{c} && $it->{k} eq 'Component' && (attr($it, 'Name') // '') eq 'Primario IC (g-f)') { push @c, $NUEVO; next }
    push @c, $it;
  }
  $s->{c} = \@c;
  renombrar($s, 'Primario IC (g-f)', $CTL);
  set_attr(buscar($UNI, 'G_ic_med'), 'Position', '[540, 190]');
  my ($xc, $yc) = (attr($NUEVO, 'Position') =~ /\[(-?[\d.]+),\s*(-?[\d.]+)\]/);
  @k = ();
  push @k,
    conn('Signal', 'P_IC*', 1, { pts => [[100, 80]], br => [ { pts => [[$xc - 15, 80]], dst => [$CTL, 1] },
                                                             { pts => [[100, 40]], dst => ['G_u_Pref', 1] } ] }),
    nuevo('clock', name => 'Reloj Q', x => 60, y => 150, show => 'off'),
    nuevo('lookup', name => 'Perfil Q_IC(t)', x => 140, y => 150, show => 'on', p => { x => 't_q1', 'f(x)' => 'Q_IC1' }),
    sig('Reloj Q', 1, 'Perfil Q_IC(t)', 1),
    conn('Signal', 'Perfil Q_IC(t)', 2, { pts => [[230, 150]], br => [ { pts => [[230, 100], [$xc - 55, 100]], dst => [$CTL, 4] },
                                                                      { pts => [[230, 190]], dst => ['G_u_Qref', 1] } ] }),
    nuevo('goto', name => 'G_u_Qref', x => 270, y => 190, show => 'off', dir => 'right', p => { Tag => 'u_Qref', Visibility => '2' }),
    sig($CTL, 5, 'G_ic_med', 1),
    nuevo('from', name => 'F_u_med', x => 420, y => 640, show => 'off', dir => 'right', p => { Tag => 'ic_med', Visibility => '2' }),
    sig('F_u_med', 1, 'med', 1);
  # separar med con un Demux nativo
  push @k,
    nuevo('from', name => 'F_u_dm', x => 600, y => 570, show => 'off', dir => 'right', p => { Tag => 'ic_med', Visibility => '2' }),
    nuevo('demux', name => 'Demux_u', x => 650, y => 570, show => 'off', dir => 'right', p => { Width => 4 }),
    sig('F_u_dm', 1, 'Demux_u', 1);
  for (['u_Pm', 0], ['u_Qm', 1], ['u_Vm', 2]) { publica(['Demux_u', $_->[1] + 2], $_->[0], 720, 570 + muxin(4, $_->[1])) }
  scope_('Scope IC + MR', 1000, 620, ['P_IC [W] (> 0 entrega)', ['consigna', 'medida'], ['u_Pref', 'u_Pm']],
         ['Q_IC [var] (> 0 entrega)', ['consigna', 'medida'], ['u_Qref', 'u_Qm']], ['V_dc [V]', ['V_dc'], ['u_Vm']]);
  push @k,
    nota(320, 740, linea('salida med = [P_IC, Q_IC, V_dc, P_DC] &middot; P, Q &gt; 0: el IC entrega a la fase &middot; P_DC &gt; 0: la Micro-red entrega al IC')),
    nota(1000, 720, linea('Detalle del control (PLL, P y Q, corrientes): doble clic en Control IC'));
  push @{ $s->{c} }, @k;
}

# =============================================================================
#  5. Subsistema Mediciones: solo bloques nativos (Demux, Sine Wave, Product/Math + Periodic Average)
# =============================================================================
{
  my $M = buscar($P, 'Mediciones') or die "Sin Mediciones\n";
  my $s = schematic($M);
  quitar($s, 'F_Pic', 'P_IC (IC 1)', 'F_Qac1', 'Q_ac (IC 1)', 'F_Vdc1', 'V_dc (IC 1)', 'F_PDC1', 'P_DC (IC 1)');
  push @{ $s->{c} },
    nuevo('from', name => 'F_IC1_med', x => 60, y => 935, show => 'off', dir => 'right', p => { Tag => 'IC1_med', Visibility => '3' }),
    nuevo('demux', name => 'Demux IC 1', x => 200, y => 935, show => 'off', dir => 'right', p => { Width => 4 }),
    sig('F_IC1_med', 1, 'Demux IC 1', 1),
    sig('Demux IC 1', 2, 'G_Pic', 1, [280, 925], [280, 875]),
    sig('Demux IC 1', 3, 'G_Qac1', 1, [300, 945], [300, 915]),
    sig('Demux IC 1', 4, 'G_Vdc1', 1, [300, 955]),
    sig('Demux IC 1', 5, 'G_PDC1', 1, [280, 965], [280, 995]);
  # tensiones de la S/E con el bloque nativo Sine Wave (fase en [0, 2pi): phi_b = -2pi/3 se escribe phi_b + 2pi)
  quitar($s, 'F_t_a', 'va en cabecera', 'F_t_b', 'vb en cabecera', 'F_t_c', 'vc en cabecera');
  for (['a', 60], ['b', 105], ['c', 150]) {
    my ($f, $y) = @$_;
    push @{ $s->{c} }, nuevo('sine', name => "v$f en cabecera", x => 190, y => $y, show => 'on',
                                 p => { Amplitude => 'Vg_pk', Bias => '0', Frequency => 'w_g', Phase => ($f eq 'b' ? 'phi_b + 2*pi' : "phi_$f"), Units => '1' }),
                          sig("v$f en cabecera", 1, "G_v${f}h", 1);
  }
  # promedio de un ciclo (P) y valor rms con bloques nativos, en vez de C-Script:
  #   P = Periodic Average( v x i )        rms = sqrt( Periodic Average( x^2 ) )
  for my $m (['Pa', 'Pa = prom(va ia)', 0], ['Pb', 'Pb = prom(vb ib)', 0], ['Pc', 'Pc = prom(vc ic)', 0],
             ['Van', 'Van rms', 1], ['Vbn', 'Vbn rms', 1], ['Vcn', 'Vcn rms', 1], ['Ia', 'Ia rms', 1], ['Ib', 'Ib rms', 1],
             ['Ic', 'Ic rms', 1], ['In', 'In rms', 1], ['Vn', 'Vn rms', 1]) {
    my ($t, $cs, $rms) = @$m;
    my $c = buscar($M, $cs) or die "Sin $cs\n";
    my ($y) = attr($c, 'Position') =~ /, (-?[\d.]+)\]/;
    quitar($s, $cs, "Mux_$t", ($rms ? ("F_${t}_y") : ()));
    @k = ();
    my $x;
    if ($rms) { mk('math', "${t}^2", 150, $y, { op => 'square' });  w("F_${t}_x", 1, "${t}^2", 2, [110, $y - 10], [110, $y]);  $x = ["${t}^2", 1] }
    else { mk('prod', "${t}: v x i", 150, $y, { ops => '**' });
           w("F_${t}_x", 1, "${t}: v x i", 2, [110, $y - 10], [110, $y - 5]);  w("F_${t}_y", 1, "${t}: v x i", 3, [110, $y + 10], [110, $y + 5]);
           $x = ["${t}: v x i", 1] }
    push @k, nuevo('pavg', name => "prom. 1 ciclo $t", x => 225, y => $y, show => 'on', p => { T_average => '1/f_g' }),
             sig($x->[0], $x->[1], "prom. 1 ciclo $t", 2);
    my $o = ["prom. 1 ciclo $t", 1];
    $o = bloque('math', "raiz $t", 290, $y, { op => 'sqrt' }, $o) if $rms;
    push @k, sig($o->[0], $o->[1], "G_$t", 1);
    push @{ $s->{c} }, @k;
  }
}

# Una salida que va a varios destinos debe ser UNA conexion con derivaciones (Branch).
# PLECS rechaza dos conexiones que parten del mismo terminal ("Cannot create connection").
sub fusionar {
  my ($n) = @_;
  for my $it (@{ $n->{c} || [] }) { fusionar($it) if $it->{c} }
  return unless $n->{k} && $n->{k} eq 'Schematic';
  my (%grupo, @orden);
  for my $it (@{ $n->{c} }) {
    next unless $it->{c} && $it->{k} eq 'Connection';
    my $key = (attr($it, 'SrcComponent') // '') . '#' . (attr($it, 'SrcTerminal') // '');
    push @orden, $key unless $grupo{$key};
    push @{ $grupo{$key} }, $it;
  }
  my %reemplazo;
  for my $key (@orden) {
    my $g = $grupo{$key};
    next if @$g < 2;
    my $base = $g->[0];
    my @cab = grep { !$_->{c} && $_->{k} =~ /^(Type|SrcComponent|SrcTerminal)$/ } @{ $base->{c} };
    my @br = map { my $x = $_; { k => 'Branch', c => [ grep { !(!$_->{c} && $_->{k} =~ /^(Type|SrcComponent|SrcTerminal)$/) } @{ $x->{c} } ] } } @$g;
    $reemplazo{$base} = { k => 'Connection', c => [ @cab, @br ] };
    $reemplazo{$_} = 0 for @$g[1 .. $#$g];
  }
  $n->{c} = [ map { exists $reemplazo{$_} ? ($reemplazo{$_} ? $reemplazo{$_} : ()) : $_ } @{ $n->{c} } ];
}
fusionar($P);

ordenar($P);
escribir($ARB, $OUT);
print "Escrito: $OUT\n";
