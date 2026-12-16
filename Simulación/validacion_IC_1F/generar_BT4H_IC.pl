#!/usr/bin/perl
# =============================================================================
#  generar_BT4H_IC.pl - alimentador BT trifasico de 4 hilos con un IC en la fase a
#
#  S/E en estrella a tierra -> alimentador R-L por fase y en el neutro -> cargas
#  monofasicas no gestionadas al final (3000 / 1500 / 800 W) -> IC entre la
#  fase a y el neutro (PLL + PR, el de MicroRed_ACDC_IC) -> Micro-red vista desde
#  el IC como equivalente de Thevenin. Initialization trae el calculo fasorial.
#
#  Uso (Git Bash, en esta carpeta):  perl generar_BT4H_IC.pl
#  Salida: ../Alimentador_BT4H_IC_fase_a.plecs
# =============================================================================
use strict; use warnings;
use FindBin; use lib "$FindBin::Bin/../red_3F";
use plecs_io;

my $BASE = "$FindBin::Bin/../MicroRed_ACDC_IC.plecs";
my $CSCR = "$FindBin::Bin/../Parte 2.plecs";      # plantillas C-Script y Constant
my $OUT  = "$FindBin::Bin/../Alimentador_BT4H_IC_fase_a.plecs";
$OUT = shift if @ARGV;

my %COL = (terc => '#E77500', lazo => '#2E7D32', sec => '#009688', prim => '#1F5FAF',
           red => '#455A64', gris => '#78909C');

my $ARB   = leer($BASE);
my $PLECS = $ARB->[0];
my $TOP   = schematic($PLECS);
my $AUX   = leer($CSCR)->[0];

my %TPL;
for my $n ('p_ac = v_g i_ac', 'R_f', 'L_f', 'Am_ac', 'Vm_g', 'Red fase a (50 Hz)', 'Neutro', 'DC+',
           'Consigna P* (IC)', 'G_ic_vcmd', 'F_idc_cmd', 'Mux_e', 'Demux_in', 'Clock_plan', 'C_bus',
           'Fuente promedio v_inv', 'Secundario MR a1', 'MR a1 vista desde la fase', 'IC', 'Primario IC (g-f)',
           'P_IC (a la fase)', 'v_inv* (del primario IC)') {
  $TPL{$n} = clonar(buscar($PLECS, $n) or die "Falta la plantilla '$n' en la MR base\n");
}
$TPL{cscript}  = clonar(buscar($AUX, 'Filtro primer orden1') or die "No encontre la plantilla C-Script\n");
$TPL{constant} = clonar(buscar($AUX, 'Vnom') or die "No encontre la plantilla Constant\n");

# ------------------------------- utilidades ----------------------------------
# (las mismas de red_3F/generar_red.pl; se copian para no tocar ese generador)
sub P { '[' . join('; ', map { "$_->[0], $_->[1]" } @_) . ']' }

sub nuevo {
  my ($tpl, %o) = @_;
  my $c = clonar($TPL{$tpl});
  set_attr($c, 'Name', $o{name}, 1);
  set_attr($c, 'Position', "[$o{x}, $o{y}]");
  set_attr($c, 'Direction', $o{dir} // 'right');
  set_attr($c, 'Flipped', $o{flip} // 'off');
  set_attr($c, 'Show', $o{show}) if $o{show};
  set_attr($c, 'LabelPosition', $o{lab}) if $o{lab};
  set_attr($c, 'Frame', $o{frame}) if $o{frame};
  set_param($c, $_, $o{p}{$_}) for keys %{ $o{p} || {} };
  return $c;
}
sub goto_ { my ($nm, $tag, $x, $y) = @_;
  nuevo('G_ic_vcmd', name => $nm, x => $x, y => $y, show => 'off', p => { Tag => $tag }) }
sub from_ { my ($nm, $tag, $x, $y) = @_;
  nuevo('F_idc_cmd', name => $nm, x => $x, y => $y, show => 'off', p => { Tag => $tag }) }
# Etiquetas locales: en PLECS 5 el parámetro "Visibility" de Goto/From es el Scope
# (1 = Global, 2 = Schematic, 3 = Masked Subsystem). Se usa 2 (Schematic): la etiqueta solo se ve
# en su propio esquemático, así que al copiar y pegar la unidad IC + MR las copias no chocan.
# (Hasta el 15-dic se usaba 1 por error, que es Global; ver corregir_scope.pl.)
sub goto_l { my $g = goto_(@_); set_param($g, 'Visibility', '2'); $g }
sub from_l { my $f = from_(@_); set_param($f, 'Visibility', '2') if defined param($f, 'Visibility'); $f }
sub localizar_tags {
  my $s = schematic(shift) or return;
  for my $c (@{ $s->{c} }) {
    next unless $c->{c} && $c->{k} eq 'Component';
    my $t = attr($c, 'Type');
    set_param($c, 'Visibility', '2') if $t =~ /^(Goto|From)$/ && defined param($c, 'Visibility');
    localizar_tags($c) if $t eq 'Subsystem';
  }
}
sub mux_  { my ($nm, $n, $x, $y) = @_; my $h = 10 * $n;
  nuevo('Mux_e', name => $nm, x => $x, y => $y, show => 'off', frame => "[-2, -$h; 7, $h]", p => { Width => $n }) }
sub fcn_  { my ($nm, $expr, $x, $y, $w) = @_; $w //= 55;
  nuevo('p_ac = v_g i_ac', name => $nm, x => $x, y => $y, frame => "[-$w, -12; $w, 12]", p => { 'f(u)' => $expr }) }
sub muxin { my ($n, $i) = @_; -10 * $n + 10 + 20 * $i }

sub conn {
  my ($tipo, $src, $st, $arbol) = @_;
  my @c = ({ k => 'Type', v => $tipo }, { k => 'SrcComponent', s => $src }, { k => 'SrcTerminal', v => $st });
  push @c, _rama($arbol);
  return { k => 'Connection', c => \@c };
}
sub _rama {
  my $t = shift; my @c;
  push @c, { k => 'Points', v => P(@{ $t->{pts} }) } if $t->{pts} && @{ $t->{pts} };
  if ($t->{dst}) {
    push @c, { k => 'DstComponent', s => $t->{dst}[0] }, { k => 'DstTerminal', v => $t->{dst}[1] };
  } else {
    push @c, { k => 'Branch', c => [ _rama($_) ] } for @{ $t->{br} };
  }
  return @c;
}
sub sig { my ($s, $st, $d, $dt, @p) = @_; conn('Signal', $s, $st, { pts => \@p, dst => [$d, $dt] }) }
sub cab { my ($s, $st, $d, $dt, @p) = @_; conn('Wire',   $s, $st, { pts => \@p, dst => [$d, $dt] }) }

sub titulo { my ($txt, $col, $pt) = @_; $pt //= 10;
  '<p><span style=\" font-size:' . $pt . 'pt; font-weight:600; color:' . $col . ';\">' . $txt . '</span></p>' }
sub linea { my ($txt, $col) = @_; $col //= '#37474F';
  '<p><span style=\" font-size:8pt; color:' . $col . ';\">' . $txt . '</span></p>' }
sub nota { my ($x, $y, @p) = @_;
  { k => 'Annotation', c => [ { k => 'Name', s => '<html><body>' . join('', @p) . '</body></html>' },
                               { k => 'Position', v => "[$x, $y]" } ] } }
sub zona {
  my ($x1, $y1, $x2, $y2, $col) = @_;
  { k => 'RectangleAnnotation', c => [
      { k => 'Position', v => '[' . (($x1 + $x2) / 2) . ', ' . (($y1 + $y2) / 2) . ']' },
      { k => 'Width', v => $x2 - $x1 }, { k => 'Height', v => $y2 - $y1 },
      { k => 'CornerRadius', v => 4 }, { k => 'Thickness', v => 2 },
      { k => 'PenColor', v => rgb($col) }, { k => 'PenAlpha', v => 1 },
      { k => 'BrushColor', v => 0 }, { k => 'BrushAlpha', v => 0 } ] }
}

sub subsistema {
  my ($nombre, $x, $y, $frame, $terms, $items) = @_;
  my $s = clonar($TPL{'Secundario MR a1'});
  set_attr($s, 'Name', $nombre, 1);
  set_attr($s, 'Position', "[$x, $y]");
  set_attr($s, 'Frame', $frame);
  my @c = grep { !($_->{c} && ($_->{k} eq 'Terminal' || $_->{k} eq 'Schematic')) } @{ $s->{c} };
  for my $t (@$terms) {
    push @c, { k => 'Terminal', c => [ { k => 'Type', v => $t->[0] }, { k => 'Position', v => "[$t->[1][0], $t->[1][1]]" },
                                       { k => 'Direction', v => $t->[2] } ] };
  }
  push @c, { k => 'Schematic', c => [
      { k => 'Location', v => '[0, 26; 1536, 800]' }, { k => 'ZoomFactor', v => '0.8' },
      { k => 'SliderPosition', v => '[0, 0]' }, { k => 'ShowBrowser', v => 'off' },
      { k => 'BrowserWidth', v => '100' }, @$items ] };
  $s->{c} = \@c;
  return $s;
}

sub cscript {
  my (%o) = @_;
  my $c = clonar($TPL{cscript});
  set_attr($c, 'Name', $o{name}, 1);
  set_attr($c, 'Show', 'on');
  set_attr($c, 'Position', "[$o{x}, $o{y}]");
  set_attr($c, 'Direction', 'up');
  my $nl = sub { my $t = shift; $t =~ s/\x5c/\x5c\x5c/g; $t =~ s/"/\x5c"/g; $t =~ s/\n/\x5cn/g; $t };
  my %p = (NumInputs => "[$o{nin}]", NumOutputs => "[$o{nout}]", NumContStates => '0',
           NumDiscStates => $o{nd}, NumZCSignals => '0', DirectFeedthrough => $o{df}, Ts => $o{ts},
           Parameters => $o{par}, Declarations => $nl->($o{decl}), StartFcn => $nl->($o{start}),
           OutputFcn => $nl->($o{out}), UpdateFcn => $nl->($o{upd}), DialogGeometry => '');
  set_param($c, $_, $p{$_}) for keys %p;
  return $c;
}

our $SCOPE_LOCAL = 0;      # 1: los From del scope usan etiquetas locales
sub scope_ {               # ejes: [titulo, [[etiqueta, tag], ...], tag del vector, [min, max]?]
  my ($nombre, $xs, $ys, @ejes) = @_;
  my $n = @ejes;
  my $sc = clonar($TPL{'MR a1 vista desde la fase'});
  set_attr($sc, 'Name', $nombre, 1);
  set_attr($sc, 'Position', "[$xs, $ys]");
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
          { k => 'MaxValue', v => 1 }, { k => 'Signals', v => '{' . join(', ', map { "\"$_->[0]\"" } @{ $e->[1] }) . '}' },
          { k => 'Untangle', v => 0 }, { k => 'KeepBaseline', v => 'off' }, { k => 'BaselineValue', v => 0 } ] };
      }
      push @c, { k => 'Fourier', c => \@f };
      next;
    }
    push @c, $it;
    if (!$it->{c} && $it->{k} eq 'ShowLegend') {
      for my $e (@ejes) {
        my ($mn, $mx) = $e->[3] ? @{ $e->[3] } : (0, 1);
        push @c, { k => 'Axis', c => [ { k => 'Name', s => $e->[0] }, { k => 'AutoScale', v => ($e->[3] ? 0 : 1) },
          { k => 'MinValue', v => $mn }, { k => 'MaxValue', v => $mx }, { k => 'Signals', v => '{' . join(', ', map { "\"$_->[0]\"" } @{ $e->[1] }) . '}' },
          { k => 'SignalTypes', v => '[ ]' }, { k => 'Untangle', v => 0 }, { k => 'KeepBaseline', v => 'off' },
          { k => 'BaselineValue', v => 0 } ] };
      }
    }
  }
  $sc->{c} = \@c;
  my @items = ($sc);
  for my $k (0 .. $n - 1) {
    my $yc  = $ys + 30 * ($k - ($n - 1) / 2);
    my $yin = $ys - 5 * ($n - 1) + 10 * $k;
    my $fn  = "F_${nombre}_$k";
    push @items, ($SCOPE_LOCAL ? from_l($fn, $ejes[$k][2], $xs - 110, $yc) : from_($fn, $ejes[$k][2], $xs - 110, $yc));
    my $xb = $yc < $yin ? $xs - 45 - 10 * $k : $xs - 45 - 10 * ($n - 1 - $k);
    push @items, abs($yc - $yin) < 0.5 ? sig($fn, 1, $nombre, $k + 1)
                                       : sig($fn, 1, $nombre, $k + 1, [$xb, $yc], [$xb, $yin]);
  }
  return @items;
}

# --------------------- el IC: la red de 50 Hz sale por L y N --------------------
# Igual que ajustar_ic de red_3F/generar_red.pl (ya probado en PLECS el 27-nov).
sub _toca {
  my ($x, @nombres) = @_;
  for my $it (@{ $x->{c} }) {
    if ($it->{c}) { return 1 if _toca($it, @nombres) }
    elsif (defined $it->{s} && $it->{k} =~ /^(SrcComponent|DstComponent)$/) { return 1 if grep { $it->{s} eq $_ } @nombres }
  }
  return 0;
}
sub ic_con_bornes {
  my $ic = clonar($TPL{IC});
  my $s = schematic($ic);
  quitar_por_nombre($s, 'Red fase a (50 Hz)');
  quitar_por_nombre($s, 'Neutro');
  push @{ $s->{c} },
    nuevo('DC+', name => 'L', x => 910, y => 175, dir => 'up', show => 'on', lab => 'east', p => { Index => 6 }),
    nuevo('DC+', name => 'N', x => 910, y => 285, dir => 'up', show => 'on', lab => 'east', p => { Index => 7 });
  @{ $s->{c} } = grep {
    !($_->{c} && $_->{k} eq 'Connection' && _toca($_, 'Red fase a (50 Hz)', 'Neutro'))
  } @{ $s->{c} };
  push @{ $s->{c} },
    conn('Wire', 'Am_ac', 1, { pts => [[910, 120]], br => [ { dst => ['L', 1] }, { pts => [[1045, 120]], dst => ['Vm_g', 1] } ] }),
    conn('Wire', 'N', 1, { pts => [[910, 230]], br => [ { pts => [[600, 230]], dst => ['Fuente promedio v_inv', 2] },
                                                       { pts => [[1045, 230]], dst => ['Vm_g', 2] } ] });
  # salida 8: mediciones del IC hacia afuera [P_ac, Q_ac, V_dc, P_dc] (convencion interna: > 0 importa)
  my @t = (['icp_Pac', 'P_ac'], ['icp_Qac', 'Q_ac'], ['icp_Vdc', 'V_dc'], ['icp_Pdc', 'P_dc']);
  push @{ $s->{c} }, mux_('Mux_med', 4, 1250, 710),
    nuevo('P_IC (a la fase)', name => 'P_ac, Q_ac, V_dc, P_dc (medidas)', x => 1300, y => 710, show => 'on', lab => 'south', p => { Index => 8 }),
    sig('Mux_med', 1, 'P_ac, Q_ac, V_dc, P_dc (medidas)', 1);
  for my $i (0 .. 3) {
    push @{ $s->{c} }, from_("F_med_$t[$i][1]", $t[$i][0], 1200, 710 + muxin(4, $i)), sig("F_med_$t[$i][1]", 1, 'Mux_med', $i + 2);
  }
  my @c = @{ $ic->{c} };
  my ($ult) = grep { $c[$_]{c} && $c[$_]{k} eq 'Terminal' } reverse 0 .. $#c;
  splice @c, $ult + 1, 0,
    { k => 'Terminal', c => [ { k => 'Type', v => 'Port' }, { k => 'Position', v => '[100, -40]' }, { k => 'Direction', v => 'right' } ] },
    { k => 'Terminal', c => [ { k => 'Type', v => 'Port' }, { k => 'Position', v => '[100, -10]' }, { k => 'Direction', v => 'right' } ] },
    { k => 'Terminal', c => [ { k => 'Type', v => 'Output' }, { k => 'Position', v => '[104, 50]' }, { k => 'Direction', v => 'right' } ] };
  $ic->{c} = \@c;
  return $ic;
}

# --------------------- C-Script: promedio de x*y en un ciclo --------------------
my $CS_M = <<'C';
#include <math.h>
/* Promedio movil de x*y sobre un ciclo de la red (raiz = 1: devuelve la raiz, es decir el valor RMS si x = y).
   Parametros: [f_g, Ts_m, raiz]   Entradas: x, y   Estados: buffer (NB), suma, indice */
#define NB    400
#define NCALC ((int)(1.0 / (ParamRealData(0,0) * ParamRealData(0,1)) + 0.5))
#define NPROM (NCALC > NB ? NB : (NCALC < 1 ? 1 : NCALC))
#define RAIZ  (ParamRealData(0,2) > 0.5)
#define SUMA  DiscState(NB)
#define IDX   DiscState(NB + 1)
C
my $CS_M_INI = "{ int i; for (i = 0; i < NB + 2; i++) DiscState(i) = 0.0; }";
my $CS_M_OUT = <<'C';
{
  double m = SUMA / NPROM;
  if (RAIZ) m = sqrt(m > 0.0 ? m : 0.0);
  OutputSignal(0,0) = m;
}
C
my $CS_M_UPD = <<'C';
{
  int k = (int)IDX;
  double p = InputSignal(0,0) * InputSignal(0,1);
  SUMA += p - DiscState(k);
  DiscState(k) = p;
  k++; if (k >= NPROM) k = 0;
  IDX = k;
}
C


# ---- barra horizontal con derivaciones; cada nodo: [x, componente, terminal, puntos extra] ----
sub barra {
  my ($src, $st, $y, @n) = @_;
  @n = sort { $a->[0] <=> $b->[0] } @n;
  return conn('Wire', $src, $st, _barra($y, @n));
}
sub _barra {
  my ($y, $n, @resto) = @_;
  my $hoja = { $n->[3] ? (pts => $n->[3]) : (), dst => [$n->[1], $n->[2]] };
  return { pts => [[$n->[0], $y], @{ $n->[3] || [] }], dst => [$n->[1], $n->[2]] } unless @resto;
  return { pts => [[$n->[0], $y]], br => [ $hoja, _barra($y, @resto) ] };
}

# ---- Mascaras: icono dibujado con Lua (MaskDisplayLang 2) ----
sub mascara {
  my ($c, $lua) = @_;
  my @c = grep { !(!$_->{c} && $_->{k} =~ /^MaskDisplay(Lang)?$/) } @{ $c->{c} };
  my ($i) = grep { !$c[$_]{c} && $c[$_]{k} eq 'MaskIconFrame' } 0 .. $#c;
  splice @c, $i, 0, { k => 'MaskDisplay', s => $lua }, { k => 'MaskDisplayLang', s => '2' };
  $c->{c} = \@c;
}
sub lua { join('\n', @_) }
# El nombre de cada Port/Input/Output interno se dibuja sobre el icono del subsistema;
# con la mascara eso queda encima del dibujo, asi que se ocultan (el icono trae rotulos cortos).
sub ocultar_puertos {
  my $s = schematic(shift);
  for my $c (@{ $s->{c} }) {
    next unless $c->{c} && $c->{k} eq 'Component' && attr($c, 'Type') =~ /^(Port|Input|Output)$/;
    set_attr($c, 'Show', 'off');
  }
}
# IC: el simbolo del inversor (cuadro con diagonal, continua arriba a la izquierda, alterna abajo a la derecha)
my @sx = map { 8 + 3.5 * $_ } 0 .. 8;  my @sy = map { 30 - 7 * sin(3.14159265 * $_ / 4) } 0 .. 8;
our $ICONO_IC = lua(
  "Icon:line({-45, 45, 45, -45, -45}, {-45, -45, 45, 45, -45})",
  "Icon:line({-45, 45}, {45, -45})",
  "Icon:line({-36, -12}, {-31, -31})",
  "Icon:line({-36, -12}, {-24, -24})",
  'Icon:line({' . join(', ', map { sprintf '%.1f', $_ } @sx) . '}, {' . join(', ', map { sprintf '%.1f', $_ } @sy) . '})',
  "Icon:text(-88, 0, '+')", "Icon:text(-88, 40, '-')",
  "Icon:text(88, -40, 'L')", "Icon:text(88, -10, 'N')", "Icon:text(76, 20, 'P_dc')", "Icon:text(78, 50, 'med')",
  "Icon:text(-60, -58, 'v*')", "Icon:text(0, -58, 'med')");
# Control del IC (nivel primario): PLL -> PR
our $ICONO_PR = lua(
  "Icon:text(0, -38, 'Nivel primario')",
  "Icon:line({-65, -15, -15, -65, -65}, {-15, -15, 15, 15, -15})", "Icon:text(-40, 0, 'PLL')",
  "Icon:line({-15, 15}, {0, 0})", "Icon:line({8, 15, 8}, {-5, 0, 5})",
  "Icon:line({15, 65, 65, 15, 15}, {-15, -15, 15, 15, -15})", "Icon:text(40, 0, 'PR')",
  "Icon:text(-15, -54, 'P*')", "Icon:text(-45, 54, 'v*')", "Icon:text(15, 54, 'med')");
# Consigna de P_IC (lo que en la tesis entregan los niveles superiores): perfil escalonado en el tiempo
our $ICONO_CONS = lua(
  "Icon:line({-40, -40, 40}, {-20, 18, 18})",
  "Icon:line({-40, -20, -20, 0, 0, 20, 20, 38}, {8, 8, -6, -6, 14, 14, -16, -16})",
  "Icon:text(32, 6, 'P*')");
# Unidad IC + Micro-red (como en el esquema de la red: IC conectado abajo a la linea, MR al lado)
our $ICONO_UNI = lua(
  "Icon:line({-58, -12, -12, -58, -58}, {-22, -22, 15, 15, -22})", "Icon:text(-35, -3, 'IC')",
  "Icon:line({8, 62, 62, 8, 8}, {-22, -22, 15, 15, -22})", "Icon:text(35, -3, 'MR')",
  "Icon:line({-12, 8}, {-7, -7})", "Icon:line({-12, 8}, {0, 0})",
  "Icon:line({-35, -35}, {-45, -22})", "Icon:text(-24, -35, 'P*')",
  "Icon:line({-45, -45}, {15, 45})", "Icon:line({-25, -25}, {15, 45})",
  "Icon:text(-53, 32, 'L')", "Icon:text(-17, 32, 'N')", "Icon:text(52, 30, 'med')");
our $ICONO_MED  = lua("Icon:text(0, 0, 'RMS y P (1 ciclo)')");
our $ICONO_SEN  = lua("Icon:text(0, 0, 'tags -> scopes')");
# Micro-red: fuente (bateria) detras de R_th, con el bus DC (condensador) en bornes
our $ICONO_MR = lua(
  "Icon:line({-42, -18}, {-4, -4})", "Icon:line({-36, -24}, {4, 4})",
  "Icon:line({-30, -30, -12}, {-4, -20, -20})",
  "Icon:line({-12, -9, -3, 3, 9, 15, 18}, {-20, -26, -14, -26, -14, -26, -20})",
  "Icon:line({18, 60}, {-20, -20})",
  "Icon:line({-30, -30, 60}, {4, 20, 20})",
  "Icon:line({40, 40}, {-20, -4})", "Icon:line({32, 48}, {-4, -4})",
  "Icon:line({32, 48}, {4, 4})", "Icon:line({40, 40}, {4, 20})",
  "Icon:text(-30, 32, 'V_th')",
  "Icon:text(3, -6, 'R_th')");

# =============================================================================
#  Nivel superior: S/E, alimentador de 4 hilos en dos tramos, cargas y la unidad IC + MR
#  (mismo orden que el esquema de la red de la reunion del 9-dic: conductores a, b, c, n en horizontal,
#   la S/E a la izquierda, la medicion en cabecera, y los IC conectados desde arriba)
#  Convencion de dibujo: elementos en serie con el terminal 1 hacia la S/E (Direction left), fuentes y
#  condensadores con el + arriba (down + Flipped), amperimetros de fase en el sentido S/E -> carga y el
#  del neutro en el sentido del retorno (carga -> S/E), de modo que i_n = i_a + i_b + i_c.
# =============================================================================
my %yF = (a => 400, b => 460, c => 520);       # conductores de fase
my $yN = 600;                                  # neutro
my %xS = (a => 60, b => 100, c => 140);        # fuentes de la S/E
my %xL = (c => 1100, b => 1220, a => 1340);    # cargas en escalera: cada fase termina en su carga
my @F = qw(a b c);
my @top;
my %Y = (%yF, n => $yN);

# ---- Subestacion: tres fuentes en estrella, neutro a tierra ----
push @top, nuevo('Neutro', name => 'Tierra SE', x => 60, y => 800, dir => 'up', show => 'off');
for my $f (@F) {
  push @top,
    nuevo('Red fase a (50 Hz)', name => "v$f", x => $xS{$f}, y => 700, dir => 'down', flip => 'on', show => 'on', lab => 'west',
          p => { V => 'Vg_pk', w => '2*pi*f_g', phi => "phi_$f" }),
    cab("v$f", 1, "i$f", 1, [$xS{$f}, $yF{$f}]);
}
push @top,
  conn('Wire', 'Tierra SE', 1, { pts => [[60, 760]], br => [ { dst => ['va', 2] },
    { pts => [[100, 760]], br => [ { dst => ['vb', 2] },
      { pts => [[140, 760]], br => [ { dst => ['vc', 2] },
        { pts => [[180, 760], [180, $yN]], dst => ['in', 2] } ] } ] } ] });

# ---- Cabecera: amperimetros ----
for my $f (@F) {
  push @top,
    nuevo('Am_ac', name => "i$f", x => 240, y => $yF{$f}, dir => 'left', show => 'on', lab => 'south'),
    goto_("G_i$f", "i$f", 290, $yF{$f} - 25),
    sig("i$f", 3, "G_i$f", 1, [240, $yF{$f} - 25]);
}
push @top,
  nuevo('Am_ac', name => 'in', x => 240, y => $yN, dir => 'right', show => 'on', lab => 'north'),
  goto_('G_in', 'in', 290, $yN + 25),
  sig('in', 3, 'G_in', 1, [240, $yN + 25]);

# ---- Alimentador: tramo 1 (S/E - cerca) y tramo 2 (cerca - final), R-L en cada conductor ----
for my $k (qw(a b c n)) {
  my $y = $Y{$k}; my $am = "i$k";
  my ($R, $L) = $k eq 'n' ? ('R_neu', 'L_neu') : ('R_lin', 'L_lin');
  push @top,
    nuevo('R_f', name => "R1$k", x => 330, y => $y, dir => 'left', show => 'on', lab => 'north', p => { R => "${R}1" }),
    nuevo('L_f', name => "L1$k", x => 410, y => $y, dir => 'left', show => 'on', lab => 'north', p => { L => "${L}1" }),
    nuevo('R_f', name => "R2$k", x => 600, y => $y, dir => 'left', show => 'on', lab => 'north', p => { R => "${R}2" }),
    nuevo('L_f', name => "L2$k", x => 680, y => $y, dir => 'left', show => 'on', lab => 'north', p => { L => "${L}2" }),
    cab($am, $k eq 'n' ? 1 : 2, "R1$k", 1), cab("R1$k", 2, "L1$k", 1),
    cab("L1$k", 2, "R2$k", 1), cab("R2$k", 2, "L2$k", 1);
}

# ---- Unidad IC 1 + MR 1 (se copia y se pega para agregar otro IC) ----
my ($xU, $yU) = (930, 270);                    # terminales: P_IC* (-35,-45) | L (-45,45) | N (-25,45) | med (70,30)
my $UNI = 'IC 1 + MR 1';
{
  my $ic = ic_con_bornes();
  set_attr($ic, 'Position', '[400, 420]');
  mascara($ic, $ICONO_IC);  ocultar_puertos($ic);  localizar_tags($ic);
  my $pr = clonar($TPL{'Primario IC (g-f)'});
  set_attr($pr, 'Position', '[400, 180]');
  mascara($pr, $ICONO_PR);  ocultar_puertos($pr);  localizar_tags($pr);

  my @mr_in = (
    nuevo('DC+', name => 'DC+', x => 420, y => 120, dir => 'left', show => 'off', p => { Index => 1 }),
    nuevo('DC+', name => 'DC-', x => 420, y => 260, dir => 'left', show => 'off', p => { Index => 2 }),
    nuevo('constant', name => 'V_th', x => 90, y => 190, show => 'on', lab => 'south', p => { Value => 'V_th' }),
    nuevo('Fuente promedio v_inv', name => 'Fuente Vth', x => 160, y => 190, dir => 'down', flip => 'on', show => 'on', lab => 'west'),
    nuevo('R_f', name => 'Rth', x => 240, y => 120, dir => 'left', show => 'on', lab => 'north', p => { R => 'R_th' }),
    nuevo('C_bus', name => 'C_bus', x => 330, y => 190, dir => 'down', flip => 'on', show => 'on', lab => 'east', p => { v_init => 'V_th' }),
    sig('V_th', 1, 'Fuente Vth', 3),
    cab('Fuente Vth', 1, 'Rth', 1, [160, 120]),
    conn('Wire', 'Rth', 2, { pts => [[330, 120]], br => [ { dst => ['C_bus', 1] }, { dst => ['DC+', 1] } ] }),
    conn('Wire', 'Fuente Vth', 2, { pts => [[160, 260]], br => [
          { pts => [[330, 260]], br => [ { dst => ['C_bus', 2] }, { dst => ['DC-', 1] } ] } ] }),
    nota(250, 40, titulo('Micro-red DC vista desde el IC', $COL{sec}), linea('V_dc = V_th &minus; R_th i_dc &middot; R_th = droop de la BESS')),
  );
  my $MR = subsistema('Micro-red', 180, 440, '[-60, -50; 60, 50]',
                      [ ['Port', [60, -20], 'right'], ['Port', [60, 20], 'right'] ], \@mr_in);
  mascara($MR, $ICONO_MR);

  my @u = (
    $ic, $pr, $MR,
    nuevo('v_inv* (del primario IC)', name => 'P_IC*', x => 60, y => 80, dir => 'right', show => 'off', p => { Index => 1 }),
    nuevo('DC+', name => 'L', x => 640, y => 380, dir => 'left', show => 'off', p => { Index => 2 }),
    nuevo('DC+', name => 'N', x => 640, y => 410, dir => 'left', show => 'off', p => { Index => 3 }),
    nuevo('P_IC (a la fase)', name => 'med', x => 480, y => 640, show => 'off', p => { Index => 4 }),
    fcn_('P* = -P_IC', '-u[1]', 190, 80, 40),
    goto_l('G_u_Pref', 'u_Pref', 160, 40),
    conn('Signal', 'P_IC*', 1, { pts => [[100, 80]], br => [ { dst => ['P* = -P_IC', 1] },
                                                             { pts => [[100, 40]], dst => ['G_u_Pref', 1] } ] }),
    sig('P* = -P_IC', 2, 'Primario IC (g-f)', 1, [385, 80]),
    sig('Primario IC (g-f)', 3, 'IC', 3, [355, 300], [340, 300]),
    sig('IC', 4, 'Primario IC (g-f)', 2, [400, 320], [415, 320]),
    cab('Micro-red', 1, 'IC', 1), cab('Micro-red', 2, 'IC', 2),
    cab('IC', 6, 'L', 1), cab('IC', 7, 'N', 1),
    goto_l('G_ic_Pdc', 'ic_Pdc', 560, 440), sig('IC', 5, 'G_ic_Pdc', 1),
    goto_l('G_ic_med', 'ic_med', 560, 470), sig('IC', 8, 'G_ic_med', 1),
  );
  # salida med = [P_IC, Q_ac, V_dc, P_DC]  (potencias > 0: la MR entrega a la red)
  my @fil = (['P_IC = -P_ac', '-u[1]'], ['Q_ac', 'u[2]'], ['V_dc', 'u[3]'], ['P_DC = -P_dc', '-u[4]']);
  push @u, mux_('Mux_u', 4, 380, 640), sig('Mux_u', 1, 'med', 1);
  for my $i (0 .. 3) {
    my $yf = 580 + 40 * $i; my $xj = 320 + 10 * $i;
    push @u, from_l("F_u_$i", 'ic_med', 120, $yf), fcn_($fil[$i][0], $fil[$i][1], 240, $yf, 55),
      sig("F_u_$i", 1, $fil[$i][0], 1), sig($fil[$i][0], 2, 'Mux_u', $i + 2, [$xj, $yf], [$xj, 640 + muxin(4, $i)]);
  }
  # scope propio de la unidad (se copia con ella)
  push @u,
    from_l('F_s_ref', 'u_Pref', 600, 570), from_l('F_s_med', 'ic_med', 560, 600),
    fcn_('P_IC medida', '-u[1]', 650, 600, 40), sig('F_s_med', 1, 'P_IC medida', 1),
    mux_('Mux_sP', 2, 720, 580), sig('F_s_ref', 1, 'Mux_sP', 2), sig('P_IC medida', 2, 'Mux_sP', 3, [700, 600], [700, 590]),
    goto_l('G_sP', 'u_scP', 770, 580), sig('Mux_sP', 1, 'G_sP', 1),
    from_l('F_s_V', 'ic_med', 560, 650), fcn_('V_dc medida', 'u[3]', 650, 650, 40),
    goto_l('G_sV', 'u_scV', 770, 650), sig('F_s_V', 1, 'V_dc medida', 1), sig('V_dc medida', 2, 'G_sV', 1);
  { local $SCOPE_LOCAL = 1;
    push @u, scope_('Scope IC + MR', 1000, 615,
      ['P_IC [W] (> 0 entrega)', [['consigna', 'u_Pref'], ['medida', 'u_Pref']], 'u_scP'],
      ['V_dc [V]', [['V_dc', 'u_scV']], 'u_scV']);
  }
  push @u,
    nota(330, -10, titulo('Unidad IC + Micro-red (se puede copiar)', $COL{prim}),
         linea('Para otro IC: copiar este bloque y su consigna, y conectar L a la fase y N al neutro.'),
         linea('Las etiquetas internas son locales: las copias no chocan entre s&iacute;.')),
    nota(300, 730, linea('salida med = [P_IC, Q_ac, V_dc, P_DC] &middot; potencias &gt; 0: la Micro-red entrega a la red')),
    nota(830, 520, linea('i_ac e i_ac*: doble clic en el IC (Scope1, Scope2)', $COL{gris}));
  my $U = subsistema($UNI, $xU, $yU, '[-70, -45; 70, 45]',
                     [ ['Input', [-35, -45], 'up'], ['Port', [-45, 45], 'down'], ['Port', [-25, 45], 'down'], ['Output', [70, 30], 'right'] ], \@u);
  mascara($U, $ICONO_UNI);
  push @top, $U;
}

# ---- Consigna de P_IC del IC 1 (en la tesis la entregan el terciario y el lazo rapido) ----
{
  my @cons = (
    nuevo('Clock_plan', name => 'Reloj', x => 60, y => 100, show => 'off'),
    nuevo('Consigna P* (IC)', name => 'Perfil P_IC(t)', x => 140, y => 100, show => 'on', p => { x => 't_ic1', 'f(x)' => 'P_IC1' }),
    nuevo('P_IC (a la fase)', name => 'P_IC*', x => 260, y => 100, show => 'off', p => { Index => 1 }),
    sig('Reloj', 1, 'Perfil P_IC(t)', 1), sig('Perfil P_IC(t)', 2, 'P_IC*', 1),
    nota(160, 30, titulo('Consigna P_IC* (nivel superior)', $COL{terc}),
         linea('perfil de ensayo t_ic1, P_IC1 (Initialization) &middot; P_IC &gt; 0: el IC entrega a la red'),
         linea('en una copia, cambiar P_IC1 por P_IC2 (o por otro perfil)')),
  );
  my $cons = subsistema('Consigna P_IC 1', $xU - 35, 140, '[-50, -25; 50, 25]', [ ['Output', [0, 25], 'down'] ], \@cons);
  mascara($cons, $ICONO_CONS);
  push @top, $cons,
    goto_('G_Pref', 'Pref', $xU + 30, 195),
    conn('Signal', 'Consigna P_IC 1', 1, { pts => [[$xU - 35, 195]], br => [ { dst => [$UNI, 1] },
                                                                             { pts => [[$xU + 10, 195]], dst => ['G_Pref', 1] } ] }),
    goto_('G_IC1_med', 'IC1_med', $xU + 110, $yU + 30), sig($UNI, 4, 'G_IC1_med', 1);
}

# ---- Final del alimentador: cargas no gestionadas, voltimetros fase-neutro y V_n ----
my @neutro = ([$xU - 25, $UNI, 3]);
for my $f (@F) {
  my $x = $xL{$f}; my $yc = ($yF{$f} + $yN) / 2;
  push @top,
    nuevo('R_f', name => "Carga $f", x => $x, y => $yc, dir => 'up', show => 'on', lab => 'west', p => { R => "R_nog_$f" }),
    nuevo('Vm_g', name => "v${f}n", x => $x + 40, y => $yc, dir => 'up', show => 'on', lab => 'east'),
    goto_("G_v${f}n", "v${f}n", $x + 85, $yc),
    sig("v${f}n", 3, "G_v${f}n", 1);
  my @nodos = ([$x, "Carga $f", 1], [$x + 40, "v${f}n", 1]);
  push @nodos, [$xU - 45, $UNI, 2] if $f eq 'a';
  push @top, barra("L2$f", 2, $yF{$f}, @nodos);
  push @neutro, [$x, "Carga $f", 2], [$x + 40, "v${f}n", 2];
}
push @top,
  nuevo('Vm_g', name => 'vn', x => 1460, y => 650, dir => 'up', show => 'on', lab => 'east'),
  nuevo('Neutro', name => 'Tierra referencia', x => 1460, y => 710, dir => 'up', show => 'off'),
  cab('vn', 2, 'Tierra referencia', 1),
  goto_('G_vn', 'vn', 1505, 650), sig('vn', 3, 'G_vn', 1),
  barra('L2n', 2, $yN, @neutro, [1460, 'vn', 1]);

# ---- Mediciones de un ciclo y calculo fasorial (subsistema) ----
my @med;
{
  my $y = 60;
  push @med, nuevo('Clock_plan', name => 'Reloj', x => 60, y => 20, show => 'off'), goto_('G_t', 't', 120, 20), sig('Reloj', 1, 'G_t', 1);
  for my $f (@F) {        # tension de la S/E en cada fase (fuente ideal: se conoce)
    push @med, from_("F_t_$f", 't', 60, $y),
      fcn_("v$f en cabecera", "Vg_pk*sin(2*pi*f_g*u[1] + phi_$f)", 190, $y, 85),
      goto_("G_v${f}h", "v${f}h", 330, $y),
      sig("F_t_$f", 1, "v$f en cabecera", 1), sig("v$f en cabecera", 2, "G_v${f}h", 1);
    $y += 45;
  }
  $y += 20;
  my @prom = (   # [bloque, x, y, raiz, salida]
    (map { ["P$_ = prom(v$_ i$_)", "v${_}h", "i$_", 0, "P$_"] } @F),
    (map { ["V${_}n rms", "v${_}n", "v${_}n", 1, "V${_}n"] } @F),
    (map { ["I$_ rms", "i$_", "i$_", 1, "I$_"] } @F),
    ['In rms', 'in', 'in', 1, 'In'],
    ['Vn rms', 'vn', 'vn', 1, 'Vn']);
  for my $m (@prom) {
    my ($nm, $tx, $ty, $raiz, $tout) = @$m;
    push @med,
      from_("F_${tout}_x", $tx, 60, $y - 10), from_("F_${tout}_y", $ty, 60, $y + 10),
      mux_("Mux_$tout", 2, 120, $y),
      cscript(name => $nm, x => 230, y => $y, nin => 2, nout => 1, nd => 402, df => 0, ts => 'Ts_m',
              par => "[f_g, Ts_m, $raiz]", decl => $CS_M, start => $CS_M_INI, out => $CS_M_OUT, upd => $CS_M_UPD),
      goto_("G_$tout", $tout, 340, $y),
      sig("F_${tout}_x", 1, "Mux_$tout", 2), sig("F_${tout}_y", 1, "Mux_$tout", 3),
      sig("Mux_$tout", 1, $nm, 1), sig($nm, 2, "G_$tout", 1);
    $y += 60;
  }
  # mediciones de la unidad IC 1 + MR 1 (vector med = [P_IC, Q_ac, V_dc, P_DC])
  for my $e (['P_IC (IC 1)', 'u[1]', 'Pic'], ['Q_ac (IC 1)', 'u[2]', 'Qac1'], ['V_dc (IC 1)', 'u[3]', 'Vdc1'], ['P_DC (IC 1)', 'u[4]', 'PDC1']) {
    push @med, from_("F_$e->[2]", 'IC1_med', 60, $y), fcn_($e->[0], $e->[1], 200, $y, 60),
      goto_("G_$e->[2]", $e->[2], 340, $y), sig("F_$e->[2]", 1, $e->[0], 1), sig($e->[0], 2, "G_$e->[2]", 1);
    $y += 40;
  }
  # valores del calculo fasorial (seccion 7 de Initialization), como escalones en el tiempo
  my $yt = 60;
  for my $t (qw(Pa Pb Pc Van Vbn Vcn In Vn Vdc)) {
    push @med,
      from_("F_teo_$t", 't', 520, $yt),
      nuevo('Consigna P* (IC)', name => "$t calculada", x => 620, y => $yt, show => 'on', p => { x => 't_ic1', 'f(x)' => "teo_$t" }),
      goto_("G_teo_$t", "${t}_teo", 720, $yt),
      sig("F_teo_$t", 1, "$t calculada", 1), sig("$t calculada", 2, "G_teo_$t", 1);
    $yt += 55;
  }
  unshift @med,
    nota(230, -20, titulo('Medici&oacute;n (promedio de un ciclo de 50 Hz)', $COL{gris})),
    nota(230, $y + 20, linea('P = promedio de v&middot;i &middot; V, I = valor RMS')),
    nota(620, 20, titulo('C&aacute;lculo fasorial (r&eacute;gimen permanente)', $COL{terc})),
    nota(620, $yt + 10, linea('valores de Initialization, secci&oacute;n 7: IC 1 solo, al final del alimentador')),
    nota(620, $yt + 30, linea('si se agregan copias del IC, estos valores ya no aplican'));
}
{ my $m = subsistema('Mediciones', 1650, 110, '[-50, -25; 50, 25]', [], \@med); mascara($m, $ICONO_MED); push @top, $m; }

# ---- Scopes ----
my @sc_cab = (
  ['Potencia por fase en cabecera [W]', [['P_a', 'Pa'], ['P_b', 'Pb'], ['P_c', 'Pc']], 'sc_P'],
  ['P_IC [W] (> 0 entrega a la red)',    [['consigna', 'Pref'], ['medida', 'Pic']], 'sc_Pic']);
my @sc_pcc = (
  ['Tension fase-neutro al final [V rms]', [['V_an', 'Van'], ['V_bn', 'Vbn'], ['V_cn', 'Vcn']], 'sc_V'],
  ['Tension del neutro [V rms]',           [['V_n', 'Vn'], ['V_n calculada', 'Vn_teo']], 'sc_Vn']);
my @sc_i = (
  ['Corriente de fase [A rms]',    [['I_a', 'Ia'], ['I_b', 'Ib'], ['I_c', 'Ic']], 'sc_I'],
  ['Corriente de neutro [A rms]',  [['I_n', 'In']], 'sc_In']);
my @sc_teo = (
  ['P_a [W]',      [['simulada', 'Pa'],  ['calculada', 'Pa_teo']],  'tc_Pa'],
  ['V_an [V rms]', [['simulada', 'Van'], ['calculada', 'Van_teo']], 'tc_Van'],
  ['V_bn [V rms]', [['simulada', 'Vbn'], ['calculada', 'Vbn_teo']], 'tc_Vbn'],
  ['I_n [A rms]',  [['simulada', 'In'],  ['calculada', 'In_teo']],  'tc_In'],
  ['V_dc [V]',     [['simulada', 'Vdc1'], ['calculada', 'Vdc_teo']], 'tc_Vdc']);
my @sc_ic = (
  ['v_an [V]',                           [['v_an', 'van']], 'ic_v'],
  ['P_IC y P_DC [W] (> 0 entrega)',      [['consigna', 'Pref'], ['P_IC', 'Pic'], ['P_DC', 'PDC1']], 'ic_P'],
  ['V_dc [V]',                           [['simulada', 'Vdc1'], ['calculada', 'Vdc_teo']], 'ic_Vdc'],
  ['Q_ac [var]',                         [['Q_ac', 'Qac1']], 'ic_Q']);
{
  my @items; my $y = 60;
  for my $e (@sc_cab, @sc_pcc, @sc_i, @sc_teo, @sc_ic) {
    my ($tv, $s) = ($e->[2], $e->[1]); my $m = @$s;
    my $yc = $y + 10 * $m;
    if ($m == 1) {         # PLECS no acepta un Mux de una entrada: From directo al Goto
      push @items, from_("F_${tv}_0", $s->[0][1], 130, $yc), goto_("G_$tv", $tv, 280, $yc), sig("F_${tv}_0", 1, "G_$tv", 1);
      $y += 60;
      next;
    }
    push @items, mux_("Mux_$tv", $m, 200, $yc), goto_("G_$tv", $tv, 280, $yc), sig("Mux_$tv", 1, "G_$tv", 1);
    for my $i (0 .. $m - 1) {
      push @items, from_("F_${tv}_$i", $s->[$i][1], 130, $yc + muxin($m, $i)), sig("F_${tv}_$i", 1, "Mux_$tv", $i + 2);
    }
    $y += 20 * $m + 40;
  }
  unshift @items, nota(230, 20, titulo('Se&ntilde;ales que leen los scopes', $COL{gris}));
  my $s = subsistema('Senales scopes', 1650, 180, '[-50, -20; 50, 20]', [], \@items);
  mascara($s, $ICONO_SEN); push @top, $s;
}
push @top,
  scope_('Cabecera', 1850, 300, @sc_cab),
  scope_('Tensiones al final', 1850, 400, @sc_pcc),
  scope_('Corrientes', 1850, 500, @sc_i),
  scope_('Simulado vs calculado', 1850, 640, @sc_teo),
  scope_('IC 1 (fase a)', 1850, 790, @sc_ic);

# ---- Textos ----
push @top,
  nota(330, 40, titulo('Alimentador BT trif&aacute;sico de 4 hilos con un IC en la fase a', '#263238', 14),
       linea('Tesis de Mag&iacute;ster &middot; USACH &middot; validaci&oacute;n del IC conectado fase-neutro')),
  nota(100, 850, titulo('Subestaci&oacute;n', $COL{red}), linea('400/230 V, estrella a tierra')),
  nota(240, 340, titulo('Cabecera', $COL{red}), linea('P_a, P_b, P_c')),
  nota(370, 340, titulo('Tramo 1', $COL{red}), linea('largo_1')),
  nota(505, 340, titulo('cerca', $COL{red}), linea('punto para otro IC')),
  nota(640, 340, titulo('Tramo 2', $COL{red}), linea('largo_2')),
  nota(1220, 340, titulo('Final del alimentador', $COL{red}), linea('cargas monof&aacute;sicas no gestionadas')),
  (map { nota(200, $Y{$_} - 12, linea("<b>$_</b>", $COL{red})) } qw(a b c n)),
  nota(1460, 760, linea('V_n: neutro lejano respecto de la tierra de la S/E', $COL{red})),
  nota(1060, 200, linea('doble clic: interior de la unidad', $COL{gris})),
  nota(700, 900, titulo('C&oacute;mo leer la simulaci&oacute;n', $COL{gris}),
       linea('1. Scope <b>Cabecera</b>: con P_IC = 1850 W la fase a queda en el promedio de las tres.'),
       linea('2. Scope <b>Corrientes</b>: I_n baja de 8,4 A a 2,6 A; con P_IC = &minus;3000 W sube a 21 A.'),
       linea('3. Scope <b>Tensiones al final</b>: V_bn y V_cn cambian aunque el IC est&aacute; en la fase a (acople por el neutro).'),
       linea('4. Scope <b>Simulado vs calculado</b>: cada curva debe caer sobre su escal&oacute;n fasorial.'),
       linea('5. Scope <b>IC 1</b>: P_IC sigue a la consigna, P_DC &asymp; P_IC + p&eacute;rdidas en R_f, Q_ac &asymp; 0, rizado de 100 Hz en V_dc.')),
  nota(1650, 45, titulo('Resultados', $COL{gris})),
  nota(700, 1010, linea('Convenci&oacute;n: P_IC &gt; 0 el IC entrega a la red &middot; P_&phi; &gt; 0 la S/E entrega a la fase &phi; &middot; '
       . 'i_n &gt; 0 retorna a la S/E (i_n = i_a + i_b + i_c)'));

# =============================================================================
#  Initialization
# =============================================================================
my @base = split /\\n/, attr($PLECS, 'InitializationCommands');
my ($i9) = grep { $base[$_] =~ /^%% -+ 9\. IC MONOFASICO/ } 0 .. $#base;
die "No encontre la seccion 9 (IC) en la inicializacion base\n" unless defined $i9;
my @sec_ic = @base[$i9 .. $#base];
$sec_ic[0] = '%% ---------- 3. IC MONOFASICO: LADO AC -------------------------------';

my @ini = (
  '%% =====================================================================',
  '%%  ALIMENTADOR BT 3F-4H CON UN IC CONECTADO ENTRE LA FASE a Y EL NEUTRO',
  '%%  Tesis Magister USACH - F. Gajardo A. - modelo promedio (no conmutado)',
  '%%  Convencion: P_IC > 0 el IC entrega a la red | P_phi > 0 la S/E entrega a la fase.',
  '%%  El bloque IC usa P* > 0 = importa (igual que MicroRed_ACDC_IC): P* = -P_IC.',
  '%% =====================================================================',
  '',
  '%% ---------- 1. MUESTREO Y BUS DC ---------------------------------------',
  'Ts   = 1/15000;   % muestreo del control del IC [s]',
  'Ts_m = 1e-4;      % muestreo de las mediciones (200 muestras por ciclo) [s]',
  'V0   = 400;       % tension nominal del bus DC [V]',
  'C_bus = 4.7e-3;   % capacidad del bus DC [F]',
  '',
  '%% ---------- 2. MICRO-RED VISTA DESDE EL IC (Thevenin) -----------------',
  '%% Sin secundario, la BESS en droop fija V_dc = V0 - Rd_b i_dc.',
  'Pb_max = 5000;  Ib_max = Pb_max/V0;  dV_max = 10;',
  'V_th = V0;               % [V]',
  'R_th = dV_max/Ib_max;    % resistencia de droop de la BESS [Ohm]',
  '',
  @sec_ic,
  '',
  '%% ---------- 4. SUBESTACION Y ALIMENTADOR DE 4 HILOS -------------------',
  'phi_a = 0;  phi_b = -2*pi/3;  phi_c = 2*pi/3;   % secuencia positiva [rad]',
  'r_km = 0.320;  x_km = 0.0785;   % Al 95 mm2 [Ohm/km]',
  'largo_1 = 0.1;                  % tramo 1: S/E - punto cerca [km]',
  'largo_2 = 0.1;                  % tramo 2: cerca - final del alimentador [km] (probar 0.4)',
  'largo   = largo_1 + largo_2;    % S/E - final [km]',
  'R_lin1 = r_km*largo_1;  L_lin1 = x_km*largo_1/(2*pi*f_g);   % tramo 1, cada fase',
  'R_lin2 = r_km*largo_2;  L_lin2 = x_km*largo_2/(2*pi*f_g);   % tramo 2, cada fase',
  'R_neu1 = R_lin1;  L_neu1 = L_lin1;  R_neu2 = R_lin2;  L_neu2 = L_lin2;   % neutro, misma seccion',
  '',
  '%% ---------- 5. CARGAS MONOFASICAS NO GESTIONADAS (desbalance base) ----',
  'P_nog_a = 3000;  P_nog_b = 1500;  P_nog_c = 800;      % a tension nominal [W]',
  'R_nog_a = Vg_rms^2/P_nog_a;  R_nog_b = Vg_rms^2/P_nog_b;  R_nog_c = Vg_rms^2/P_nog_c;',
  '',
  '%% ---------- 6. ENSAYO: CONSIGNA DEL IC 1 (FASE a) ----------------',
  '%%  0   - 0.4 s : P_IC = 0       (desbalance base; el PLL engancha)',
  '%%  0.4 - 0.9 s : P_IC = 1850 W  (P_a queda igual al promedio de las tres fases)',
  '%%  0.9 - 1.4 s : P_IC = -3000 W (el IC importa: el desbalance empeora)',
  '%%  1.4 - 2.0 s : P_IC = 5000 W  (potencia nominal)',
  'Tsim  = 2.0;',
  't_ic1 = [0 0.4 0.4001 0.9 0.9001 1.4 1.4001 1e6];',
  'P_IC1 = [0 0 1850 1850 -3000 -3000 5000 5000];   % [W]',
  'P_IC2 = 0*P_IC1;                % consigna libre para una copia del IC (cambiar P_IC1 por P_IC2 en su consigna)',
  '',
  '%% ---------- 7. CALCULO FASORIAL EN REGIMEN PERMANENTE ----------------',
  '%% Rama de cada fase: E_k -> Z_l -> PCC_k -> carga G_k -> neutro lejano N -> Z_n -> tierra S/E.',
  '%% El IC (fp = 1) se suma a la carga de la fase a: G_a = 1/R_nog_a - P_IC/|V_an|^2.',
  '%% Admitancia de la rama: Y_k = G_k/(1 + Z_l G_k).  Neutro lejano (Millman):',
  '%%   V_N = sum(Y_k E_k) / (sum(Y_k) + 1/Z_n),   I_k = Y_k (E_k - V_N),   V_kn = E_k - V_N - Z_l I_k',
  '%% G_a depende de |V_an|: se itera hasta converger.',
  '%% PLECS no admite numeros complejos aqui: cada fasor se lleva como parte real (r) e imaginaria (i).',
  'Er = Vg_rms*cos([phi_a phi_b phi_c]);  Ei = Vg_rms*sin([phi_a phi_b phi_c]);   % S/E [V rms]',
  '%% IC 1 y cargas al final: Z_l = Z_tramo1 + Z_tramo2 (en el punto cerca no hay nada conectado).',
  'Rl = r_km*largo;  Xl = x_km*largo;  Rn = Rl;  Xn = Xl;',
  'Bn_r = Rn/(Rn^2 + Xn^2);  Bn_i = -Xn/(Rn^2 + Xn^2);       % 1/Z_n',
  'nP = length(P_IC1);',
  'teo_Pa = zeros(1,nP); teo_Pb = teo_Pa; teo_Pc = teo_Pa; teo_Van = teo_Pa; teo_Vbn = teo_Pa;',
  'teo_Vcn = teo_Pa; teo_In = teo_Pa; teo_Vn = teo_Pa;',
  'for m = 1:nP',
  '  Van_it = Vg_rms;',
  '  for it = 1:50',
  '    G = [1/R_nog_a - P_IC1(m)/Van_it^2, 1/R_nog_b, 1/R_nog_c];',
  '    d  = (1 + Rl*G).^2 + (Xl*G).^2;                       % Y_k = G/(1 + Z_l G)',
  '    Yr = G.*(1 + Rl*G)./d;   Yi = -Xl*G.^2./d;',
  '    Nr = sum(Yr.*Er - Yi.*Ei);   Ni = sum(Yr.*Ei + Yi.*Er);   % sum(Y_k E_k)',
  '    Dr = sum(Yr) + Bn_r;         Di = sum(Yi) + Bn_i;         % sum(Y_k) + 1/Z_n',
  '    VNr = (Nr*Dr + Ni*Di)/(Dr^2 + Di^2);  VNi = (Ni*Dr - Nr*Di)/(Dr^2 + Di^2);   % V_N',
  '    Ar = Er - VNr;  Ai = Ei - VNi;                          % E_k - V_N',
  '    Ir = Yr.*Ar - Yi.*Ai;  Ii = Yr.*Ai + Yi.*Ar;            % I_k',
  '    Vr = Ar - (Rl*Ir - Xl*Ii);  Vi = Ai - (Rl*Ii + Xl*Ir);  % V_kn = E_k - V_N - Z_l I_k',
  '    Van_it = sqrt(Vr(1)^2 + Vi(1)^2);',
  '  end',
  '  Vmod = sqrt(Vr.^2 + Vi.^2);  P_k = Er.*Ir + Ei.*Ii;      % P_k = Re(E_k conj(I_k))',
  '  teo_Van(m) = Vmod(1);  teo_Vbn(m) = Vmod(2);  teo_Vcn(m) = Vmod(3);',
  '  teo_Pa(m) = P_k(1);  teo_Pb(m) = P_k(2);  teo_Pc(m) = P_k(3);',
  '  teo_In(m) = sqrt(sum(Ir)^2 + sum(Ii)^2);  teo_Vn(m) = sqrt(VNr^2 + VNi^2);',
  'end',
  'teo_Pdc = P_IC1 + R_f*(P_IC1./teo_Van).^2;               % sale del bus DC (incluye perdidas en R_f) [W]',
  'teo_Vdc = (V_th + sqrt(V_th^2 - 4*R_th*teo_Pdc))/2;      % de V_dc = V_th - R_th P_dc/V_dc [V]',
);
die "Comillas dobles en la inicializacion\n" if grep { /"/ } @ini;
set_attr($PLECS, 'InitializationCommands', join('\n', @ini) . '\n', 1);
my $nombre_mod = $OUT; $nombre_mod =~ s{^.*[\x2F\x5C]}{}; $nombre_mod =~ s{\.plecs$}{};
set_attr($PLECS, 'Name', $nombre_mod, 1);

my @cab = grep { !($_->{c} && $_->{k} =~ /^(Component|Connection|Annotation|RectangleAnnotation)$/) } @{ $TOP->{c} };
$TOP->{c} = [ @cab, @top ];
ordenar($_) for @$ARB;
escribir($ARB, $OUT);
print "Escrito $OUT\n";
