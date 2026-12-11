#!/usr/bin/perl
# =============================================================================
#  generar_IC_1F.pl  -  Validacion del IC monofasico conectado fase-neutro
#
#  Acuerdo 2 de la reunion del 9-dic-2026 con el profesor Espina:
#    "validar la simulacion del alimentador con 1 IC conectado entre fase y
#     neutro, incorporando un control de corriente o su equivalente de
#     Thevenin, que permita validar las variables del circuito equivalente".
#
#  Arma un modelo chico y verificable a mano:
#    S/E ideal 230 V -> alimentador R-L (fase y neutro) -> PCC con carga
#    no gestionada + IC (control de corriente PR + SOGI-PLL, copiado tal cual de
#    MicroRed_ACDC_IC.plecs) -> lado DC: la MR reemplazada por su equivalente de
#    Thevenin (V_th = V0 detras de R_th = resistencia de droop de la BESS).
#  La inicializacion calcula con fasores los valores teoricos de regimen
#  permanente; los scopes los muestran junto a los simulados.
#
#  Uso (Git Bash, en esta carpeta):   perl generar_IC_1F.pl
#  Salida: ../Validacion_IC_1F.plecs
#  Verificar: perl ../red_3F/verificar.pl ../Validacion_IC_1F.plecs
# =============================================================================
use strict; use warnings;
use FindBin; use lib "$FindBin::Bin/../red_3F";
use plecs_io;

my $BASE = "$FindBin::Bin/../MicroRed_ACDC_IC.plecs";
my $CSCR = "$FindBin::Bin/../Parte 2.plecs";      # plantillas C-Script y Constant
my $OUT  = "$FindBin::Bin/../Validacion_IC_1F.plecs";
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
           'Fuente promedio v_inv', 'Secundario MR a1', 'MR a1 vista desde la fase', 'IC', 'Primario IC (g-f)') {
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
    push @items, from_($fn, $ejes[$k][2], $xs - 110, $yc);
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
  my @c = @{ $ic->{c} };
  my ($ult) = grep { $c[$_]{c} && $c[$_]{k} eq 'Terminal' } reverse 0 .. $#c;
  splice @c, $ult + 1, 0,
    { k => 'Terminal', c => [ { k => 'Type', v => 'Port' }, { k => 'Position', v => '[100, -40]' }, { k => 'Direction', v => 'right' } ] },
    { k => 'Terminal', c => [ { k => 'Type', v => 'Port' }, { k => 'Position', v => '[100, -10]' }, { k => 'Direction', v => 'right' } ] };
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

# =============================================================================
#  Nivel superior
# =============================================================================
my ($yF, $yN) = (420, 660);          # barra de fase y de neutro
my @top;

# ---- S/E ideal y medicion en cabecera ----
push @top,
  nuevo('Red fase a (50 Hz)', name => 'v_s (SE)', x => 90, y => 540, dir => 'up', show => 'on', lab => 'west',
        p => { V => 'Vg_pk', w => '2*pi*f_g', phi => '0' }),
  nuevo('Neutro', name => 'Tierra SE', x => 90, y => 720, dir => 'up', show => 'off'),
  nuevo('Vm_g', name => 'v_h', x => 160, y => 540, dir => 'up', show => 'on', lab => 'east'),
  nuevo('Am_ac', name => 'i_h', x => 240, y => $yF, dir => 'left', show => 'on', lab => 'north'),
  nuevo('Am_ac', name => 'i_n', x => 240, y => $yN, dir => 'left', show => 'on', lab => 'south'),
  goto_('G_v_h', 'cab_v', 210, 540),
  goto_('G_i_h', 'cab_i', 290, $yF - 40),
  goto_('G_i_n', 'neu_i', 290, $yN + 40),
  sig('v_h', 3, 'G_v_h', 1),
  sig('i_h', 3, 'G_i_h', 1, [240, $yF - 40]),
  sig('i_n', 3, 'G_i_n', 1, [240, $yN + 40]),
  # fase: S/E -> i_h ; neutro: tierra -> i_n
  conn('Wire', 'v_s (SE)', 1, { pts => [[90, $yF]], br => [ { pts => [[160, $yF]], br => [ { dst => ['v_h', 1] }, { dst => ['i_h', 1] } ] } ] }),
  conn('Wire', 'Tierra SE', 1, { pts => [[90, $yN]], br => [ { dst => ['v_s (SE)', 2] },
        { pts => [[160, $yN]], br => [ { dst => ['v_h', 2] }, { dst => ['i_n', 1] } ] } ] });

# ---- Alimentador: R-L en fase y en neutro ----
push @top,
  nuevo('R_f', name => 'R_lin', x => 330, y => $yF, dir => 'right', show => 'on', lab => 'north', p => { R => 'R_lin' }),
  nuevo('L_f', name => 'L_lin', x => 410, y => $yF, dir => 'right', show => 'on', lab => 'north', p => { L => 'L_lin' }),
  nuevo('R_f', name => 'R_neu', x => 330, y => $yN, dir => 'right', show => 'on', lab => 'south', p => { R => 'R_neu' }),
  nuevo('L_f', name => 'L_neu', x => 410, y => $yN, dir => 'right', show => 'on', lab => 'south', p => { L => 'L_neu' }),
  cab('i_h', 2, 'R_lin', 2), cab('R_lin', 1, 'L_lin', 2),
  cab('i_n', 2, 'R_neu', 2), cab('R_neu', 1, 'L_neu', 2);

# ---- PCC: voltimetro, carga no gestionada e IC ----
my ($xIC, $yIC) = (1180, 540);       # IC: L en (xIC+100, yIC-40), N en (xIC+100, yIC-10)
push @top,
  nuevo('Vm_g', name => 'v_pcc', x => 530, y => 540, dir => 'up', show => 'on', lab => 'east'),
  goto_('G_v_pcc', 'pcc_v', 580, 540),
  sig('v_pcc', 3, 'G_v_pcc', 1),
  nuevo('R_f', name => 'Carga no gestionada', x => 640, y => 540, dir => 'up', show => 'on', lab => 'east', p => { R => 'R_nog' }),
  conn('Wire', 'L_lin', 1, { pts => [[530, $yF]], br => [ { dst => ['v_pcc', 1] },
        { pts => [[640, $yF]], br => [ { dst => ['Carga no gestionada', 1] },
          { pts => [[$xIC + 150, $yF], [$xIC + 150, $yIC - 40]], dst => ['IC', 6] } ] } ] }),
  conn('Wire', 'L_neu', 1, { pts => [[530, $yN]], br => [ { dst => ['v_pcc', 2] },
        { pts => [[640, $yN]], br => [ { dst => ['Carga no gestionada', 2] },
          { pts => [[$xIC + 170, $yN], [$xIC + 170, $yIC - 10]], dst => ['IC', 7] } ] } ] });

# ---- IC (potencia) y su primario (PLL + PR), copiados de MicroRed_ACDC_IC ----
my $ic = ic_con_bornes();
set_attr($ic, 'Position', "[$xIC, $yIC]");
my $pr = clonar($TPL{'Primario IC (g-f)'});
my ($xPR, $yPR) = ($xIC + 15, 250);
set_attr($pr, 'Position', "[$xPR, $yPR]");
push @top, $ic, $pr,
  # consigna en la notacion nueva (P_IC > 0 entrega) y paso al signo interno del IC (P* > 0 importa)
  nuevo('Clock_plan', name => 'Reloj', x => 640, y => 130, show => 'off'),
  nuevo('Consigna P* (IC)', name => 'P_IC ref (t)', x => 720, y => 130, show => 'on',
        p => { x => 't_ic1', 'f(x)' => 'P_IC1' }),
  fcn_('P* = -P_IC ref', '-u[1]', 860, 130, 50),
  goto_('G_ref_Pic', 'ref_Pic', 790, 175),
  sig('Reloj', 1, 'P_IC ref (t)', 1),
  conn('Signal', 'P_IC ref (t)', 2, { pts => [[790, 130]], br => [ { dst => ['P* = -P_IC ref', 1] }, { dst => ['G_ref_Pic', 1] } ] }),
  sig('P* = -P_IC ref', 2, 'Primario IC (g-f)', 1, [$xPR - 15, 130]),
  sig('Primario IC (g-f)', 3, 'IC', 3, [$xPR - 45, $yPR + 100], [$xIC - 60, $yPR + 100]),
  sig('IC', 4, 'Primario IC (g-f)', 2, [$xIC, $yPR + 120], [$xPR + 15, $yPR + 120]),
  goto_('G_ic_P5', 'ic_Pdc_out', $xIC + 160, $yIC + 20),
  sig('IC', 5, 'G_ic_P5', 1);

# ---- Lado DC: equivalente de Thevenin de la MR ----
my ($xC, $xR, $xV) = ($xIC - 160, $xIC - 230, $xIC - 300);
my ($yDp, $yDn) = ($yIC - 40, $yIC + 80);
push @top,
  nuevo('constant', name => 'V_th', x => $xV - 60, y => $yIC + 20, show => 'on', lab => 'south', p => { Value => 'V_th' }),
  nuevo('Fuente promedio v_inv', name => 'V_th (MR)', x => $xV, y => $yIC + 20, dir => 'up', show => 'on', lab => 'west'),
  nuevo('R_f', name => 'R_th', x => $xR, y => $yDp, dir => 'right', show => 'on', lab => 'north', p => { R => 'R_th' }),
  nuevo('C_bus', name => 'C_bus', x => $xC, y => $yIC + 20, dir => 'up', show => 'on', lab => 'east', p => { v_init => 'V_th' }),
  sig('V_th', 1, 'V_th (MR)', 3),
  cab('V_th (MR)', 1, 'R_th', 2, [$xV, $yDp]),
  conn('Wire', 'R_th', 1, { pts => [[$xC, $yDp]], br => [ { dst => ['C_bus', 1] },
        { pts => [[$xIC - 130, $yDp], [$xIC - 130, $yIC]], dst => ['IC', 1] } ] }),
  conn('Wire', 'V_th (MR)', 2, { pts => [[$xV, $yDn]], br => [
        { pts => [[$xC, $yDn]], br => [ { dst => ['C_bus', 2] },
          { pts => [[$xIC - 130, $yDn], [$xIC - 130, $yIC + 40]], dst => ['IC', 2] } ] } ] });

# ---- Mediciones de un ciclo y valores teoricos (subsistema) ----
my @med;
{
  my $y = 80;
  my @prom = (   # [nombre, tag x, tag y, raiz, tag de salida]
    ['P_h = prom(v_h i_h)',  'cab_v', 'cab_i', 0, 'm_Ph'],
    ['V_h rms',              'cab_v', 'cab_v', 1, 'm_Vh'],
    ['V_PCC rms',            'pcc_v', 'pcc_v', 1, 'm_Vpcc'],
    ['I_h rms',              'cab_i', 'cab_i', 1, 'm_Ih'],
    ['I_n rms',              'neu_i', 'neu_i', 1, 'm_In'],
  );
  for my $m (@prom) {
    my ($nm, $tx, $ty, $raiz, $tout) = @$m;
    push @med,
      from_("F_${tout}_x", $tx, 90, $y - 10), from_("F_${tout}_y", $ty, 90, $y + 10),
      mux_("Mux_$tout", 2, 160, $y),
      cscript(name => $nm, x => 270, y => $y, nin => 2, nout => 1, nd => 402, df => 0, ts => 'Ts_m',
              par => "[f_g, Ts_m, $raiz]", decl => $CS_M, start => $CS_M_INI, out => $CS_M_OUT, upd => $CS_M_UPD),
      goto_("G_$tout", $tout, 380, $y),
      sig("F_${tout}_x", 1, "Mux_$tout", 2), sig("F_${tout}_y", 1, "Mux_$tout", 3),
      sig("Mux_$tout", 1, $nm, 1), sig($nm, 2, "G_$tout", 1);
    $y += 70;
  }
  # derivadas: P_IC en la notacion nueva, carga, perdidas y caida de tension
  my @der = (   # [nombre, expresion, [tags de entrada], tag de salida]
    ['P_IC = -P_ac (entrega > 0)',  '-u[1]',                ['icp_Pac'],                   'm_Pic'],
    ['P_carga = V_PCC^2 div R_nog',   'u[1]^2/R_nog',         ['m_Vpcc'],                    'm_Pcarga'],
    ['P_perd = P_h + P_IC - P_carga', 'u[1] + u[2] - u[3]', ['m_Ph', 'm_Pic', 'm_Pcarga'], 'm_Pperd'],
    ['dV = V_h - V_PCC',            'u[1] - u[2]',          ['m_Vh', 'm_Vpcc'],            'm_dV'],
  );
  for my $d (@der) {
    my ($nm, $ex, $ent, $tout) = @$d; my $n = @$ent;
    if ($n == 1) {
      push @med, from_("F_$tout", $ent->[0], 90, $y), fcn_($nm, $ex, 270, $y, 85), goto_("G_$tout", $tout, 400, $y),
        sig("F_$tout", 1, $nm, 1), sig($nm, 2, "G_$tout", 1);
    } else {
      push @med, mux_("Mux_$tout", $n, 160, $y), fcn_($nm, $ex, 270, $y, 85), goto_("G_$tout", $tout, 400, $y),
        sig("Mux_$tout", 1, $nm, 1), sig($nm, 2, "G_$tout", 1);
      for my $i (0 .. $n - 1) {
        push @med, from_("F_${tout}_$i", $ent->[$i], 90, $y + muxin($n, $i)), sig("F_${tout}_$i", 1, "Mux_$tout", $i + 2);
      }
    }
    $y += 70;
  }
  # valores teoricos: escalones calculados con fasores en la inicializacion (seccion 7)
  my $yt = 80;
  push @med, nuevo('Clock_plan', name => 'Reloj teo', x => 560, y => 40, show => 'off'), goto_('G_t', 'm_t', 620, 40),
    sig('Reloj teo', 1, 'G_t', 1);
  for my $t (qw(Ph Vpcc In Pperd dV Vdc)) {
    push @med,
      from_("F_t_$t", 'm_t', 580, $yt + 40),
      nuevo('Consigna P* (IC)', name => "teo_$t", x => 680, y => $yt + 40, show => 'on', p => { x => 't_ic1', 'f(x)' => "teo_$t" }),
      goto_("G_teo_$t", "teo_$t", 780, $yt + 40),
      sig("F_t_$t", 1, "teo_$t", 1), sig("teo_$t", 2, "G_teo_$t", 1);
    $yt += 60;
  }
  unshift @med,
    nota(250, 30, titulo('Mediciones de un ciclo (simulado)', $COL{gris})),
    nota(690, 30, titulo('Valores te&oacute;ricos (fasores)', $COL{terc})),
    nota(690, $yt + 50, linea('calculados en Initialization, secci&oacute;n 7')),
    nota(250, $y + 10, linea('P_IC &gt; 0: el IC entrega a la red (notaci&oacute;n del 16-dic)'));
}
push @top, subsistema('Mediciones y teoria', 1590, 140, '[-55, -25; 55, 25]', [], \@med);

# ---- Vectores para los scopes y scopes ----
my @ej_val = (
  ['P_IC [W] (>0 entrega)',      [['ref', 'ref_Pic'], ['medida', 'm_Pic']], 'vec_Pic'],
  ['P_h cabecera [W]',           [['sim', 'm_Ph'],    ['teo', 'teo_Ph']],    'vec_Ph'],
  ['V_PCC [V rms]',              [['sim', 'm_Vpcc'],  ['teo', 'teo_Vpcc']],  'vec_Vpcc'],
  ['dV = V_h - V_PCC [V]',       [['sim', 'm_dV'],    ['teo', 'teo_dV']],    'vec_dV'],
  ['I_n neutro [A rms]',         [['I_n sim', 'm_In'], ['I_h sim', 'm_Ih'], ['teo', 'teo_In']],    'vec_In'],
  ['Perdidas fase + neutro [W]', [['sim', 'm_Pperd'], ['teo', 'teo_Pperd']], 'vec_Pperd']);
my @ej_dc = (
  ['V_dc [V]',                        [['sim', 'icp_Vdc'], ['teo', 'teo_Vdc']], 'vec_Vdc'],
  ['P_dc y P_ac [W] (>0 importa)',    [['P_dc', 'icp_Pdc'], ['P_ac', 'icp_Pac']], 'vec_Pdcac'],
  ['Q_ac [var]',                      [['Q_ac', 'icp_Qac']], 'vec_Q']);
my @ej_ond = (
  ['v_PCC [V]',                       [['v_PCC', 'pcc_v']], 'vec_v'],
  ['i_ac e i_ac* [A] (>0 importa)',   [['i_ac', 'icp_iac'], ['i_ac*', 'pi_iref']], 'vec_iac'],
  ['i_h e i_n [A]',                   [['i_h', 'cab_i'], ['i_n', 'neu_i']], 'vec_ihn']);
{
  my @items; my $y = 80;
  for my $e (@ej_val, @ej_dc, @ej_ond) {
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
  unshift @items, nota(250, 40, titulo('Vectores para los scopes', $COL{gris}));
  push @top, subsistema('Vectores scopes', 1590, 230, '[-55, -20; 55, 20]', [], \@items);
}
push @top,
  scope_('Validacion (sim vs teo)', 1840, 200, @ej_val),
  scope_('Lado DC (Thevenin MR)', 1840, 420, @ej_dc),
  scope_('Formas de onda', 1840, 580, @ej_ond);

# ---- Recuadros y textos ----
push @top,
  zona(40, 360, 470, 760, $COL{red}), zona(490, 360, 700, 760, $COL{red}),
  zona($xV - 100, 445, $xIC - 115, 640, $COL{sec}), zona($xIC - 110, 445, $xIC + 190, 640, $COL{prim}),
  zona(620, 70, $xIC + 190, 360, $COL{prim}), zona(1500, 90, 1960, 680, $COL{gris}),
  nota(700, 20, titulo('Validaci&oacute;n del IC conectado fase-neutro en un alimentador BT', '#263238', 14),
       linea('acuerdo 2, reuni&oacute;n 9-dic-2026 &middot; generado con validacion_IC_1F/generar_IC_1F.pl')),
  nota(255, 345, titulo('S/E 230 V y alimentador', $COL{red}), linea('R_lin, L_lin en fase &middot; R_neu, L_neu en neutro')),
  nota(595, 345, titulo('PCC', $COL{red}), linea('carga no gestionada P_nog')),
  nota(($xV + $xIC) / 2 - 120, 700, titulo('MR como equivalente de Th&eacute;venin', $COL{sec}),
       linea('V_dc = V_th &minus; R_th i_dc &middot; R_th = droop de la BESS')),
  nota($xIC + 40, 700, titulo('IC monof&aacute;sico (modelo promedio)', $COL{prim}), linea('v_inv &minus; R_f &minus; L_f &minus; PCC')),
  nota(770, 55, titulo('Control de corriente del IC', $COL{prim}),
       linea('SOGI-PLL &middot; i_ac* = 2 P* sin&theta; / V^ &middot; PR 50 Hz + feedforward de v_PCC')),
  nota(1730, 70, titulo('Resultados', $COL{gris})),
  nota(600, 790, linea('Signos: P_IC &gt; 0 el IC entrega a la red &middot; P_h &gt; 0 la S/E entrega &middot; '
       . 'dentro del bloque IC se conserva P* &gt; 0 = importa (P* = &minus;P_IC)'));

# =============================================================================
#  Inicializacion (se reescribe completa; la seccion del IC se copia de la base)
# =============================================================================
my $ini_base = attr($PLECS, 'InitializationCommands');
my @base = split /\\n/, $ini_base;
my ($i9) = grep { $base[$_] =~ /^%% -+ 9\. IC MONOFASICO/ } 0 .. $#base;
die "No encontre la seccion 9 (IC) en la inicializacion base\n" unless defined $i9;
my @sec_ic = @base[$i9 .. $#base];
$sec_ic[0] = '%% ---------- 3. IC MONOFASICO: LADO AC (copiado de MicroRed_ACDC_IC, seccion 9) --';

my @ini = (
  '%% =====================================================================',
  '%%  VALIDACION DEL IC MONOFASICO CONECTADO FASE-NEUTRO EN UN ALIMENTADOR BT',
  '%%  Acuerdo 2, reunion 9-dic-2026. Tesis Magister USACH - F. Gajardo A.',
  '%%  Signos (notacion 16-dic): P_IC > 0 el IC ENTREGA a la red; P_h > 0 la S/E entrega.',
  '%%  El bloque IC conserva su convencion interna: P* > 0 importa, por eso P* = -P_IC.',
  '%% =====================================================================',
  '',
  '%% ---------- 1. MUESTREO Y BUS DC ---------------------------------------',
  'Ts   = 1/15000;   % muestreo del control del IC [s]',
  'Ts_m = 1e-4;      % muestreo de las mediciones de un ciclo [s] (200 muestras a 50 Hz)',
  'V0   = 400;       % tension nominal del bus DC [V]',
  'C_bus = 4.7e-3;   % capacidad del bus DC de la MR [F]',
  '',
  '%% ---------- 2. EQUIVALENTE DE THEVENIN DE LA MR (lado DC) -------------',
  '%% Con el secundario apagado, la MR vista desde el IC es la BESS en droop:',
  '%% V_dc = V0 - Rd_b i_dc. FV, EV y carga DC quedan fijos durante el ensayo.',
  'Pb_max = 5000;  Ib_max = Pb_max/V0;  dV_max = 10;',
  'V_th = V0;               % [V]',
  'R_th = dV_max/Ib_max;    % = Rd_b de la MR [Ohm] (0.8 Ohm)',
  '',
  @sec_ic,
  '',
  '%% ---------- 4. ALIMENTADOR BT: FASE Y NEUTRO --------------------------',
  'r_km = 0.320;  x_km = 0.0785;   % Al 95 mm2 [Ohm/km], los mismos del modelo 3F',
  'largo = 0.2;                    % S/E - PCC [km]. Probar 0.2 (cerca) y 0.5 (MR al final)',
  'R_lin = r_km*largo;  L_lin = x_km*largo/(2*pi*f_g);',
  'R_neu = R_lin;       L_neu = L_lin;   % neutro de la misma seccion',
  '',
  '%% ---------- 5. CARGA NO GESTIONADA EN EL PCC --------------------------',
  'P_nog = 1500;                 % a tension nominal [W]',
  'R_nog = Vg_rms^2/P_nog;       % [Ohm]',
  '',
  '%% ---------- 6. ENSAYO: ESCALONES DE LA CONSIGNA DEL IC ----------------',
  '%% 0-0.4 s: PLL engancha con P_IC = 0 | 0.4 s: entrega 3 kW | 0.9 s: toma 3 kW | 1.4 s: entrega 5 kW (nominal)',
  'Tsim  = 2.0;',
  't_ic1 = [0 0.4 0.4001 0.9 0.9001 1.4 1.4001 1e6];',
  'P_IC1 = [0 0 3000 3000 -3000 -3000 5000 5000];   % [W], > 0 entrega a la red',
  '',
  '%% ---------- 7. VALORES TEORICOS EN REGIMEN PERMANENTE (fasores) -------',
  '%% IC con factor de potencia 1 en el PCC (Q* = 0): inyecta I_IC = (P_IC/V^2) V.',
  '%% Corriente de la S/E: I = V/R_nog - I_IC = g V, con g = 1/R_nog - P_IC/V^2.',
  '%% Lazo fase + neutro: Z = R + jX.  V = E - Z g V  =>  V = E/(1 + Z g).',
  '%% |V| depende de g y g de |V|: punto fijo (converge en pocas iteraciones).',
  'R_lz = R_lin + R_neu;  X_lz = 2*pi*f_g*(L_lin + L_neu);  E_s = Vg_rms;',
  'teo_V = E_s*ones(size(P_IC1));',
  'for it = 1:50',
  '  g_lz = 1/R_nog - P_IC1./teo_V.^2;',
  '  D_lz = (1 + R_lz*g_lz).^2 + (X_lz*g_lz).^2;',
  '  teo_V = E_s./sqrt(D_lz);',
  'end',
  'Vr_lz = E_s*(1 + R_lz*g_lz)./D_lz;  Vi_lz = -E_s*X_lz*g_lz./D_lz;',
  'teo_Vpcc  = teo_V;                       % tension en el PCC [V rms]',
  'teo_dV    = E_s - teo_V;                 % caida (o subida, si < 0) [V]',
  'teo_In    = abs(g_lz).*teo_V;            % = |I_h|: en 1F el neutro lleva toda la corriente [A rms]',
  'teo_Ph    = E_s*g_lz.*Vr_lz;             % potencia en cabecera [W]',
  'teo_Qh    = -E_s*g_lz.*Vi_lz;            % reactiva en cabecera [var]',
  'teo_Pperd = R_lz*teo_In.^2;              % perdidas en fase + neutro [W]',
  'teo_Pdc   = P_IC1 + R_f*(P_IC1./teo_V).^2;   % potencia que sale del bus DC [W]',
  'teo_Vdc   = (V_th + sqrt(V_th^2 - 4*R_th*teo_Pdc))/2;   % V_dc = V_th - R_th P_dc/V_dc',
);
die "Comillas dobles en la inicializacion: usa comillas simples\n" if grep { /"/ } @ini;
set_attr($PLECS, 'InitializationCommands', join('\n', @ini) . '\n', 1);
my $nombre_mod = $OUT; $nombre_mod =~ s{^.*[\x2F\x5C]}{}; $nombre_mod =~ s{\.plecs$}{};
set_attr($PLECS, 'Name', $nombre_mod, 1);

my @cab = grep { !($_->{c} && $_->{k} =~ /^(Component|Connection|Annotation|RectangleAnnotation)$/) } @{ $TOP->{c} };
$TOP->{c} = [ @cab, @top ];
ordenar($_) for @$ARB;
escribir($ARB, $OUT);
print "Escrito $OUT\n";
