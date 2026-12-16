#!/usr/bin/perl
# ordenar_unidades_IC.pl — 15-dic-2026
# Sobre Alimentador_BT4H_IC_fase_a.plecs (editado a mano en PLECS):
#  1. Repone las cargas no gestionadas "Carga a/b/c" (R_nog_a/b/c) entre el final
#     de cada fase y el neutro.
#  2. Ordena la copia del IC: "IC 1 + MR 2" -> "IC 2 + MR 2"; etiquetas Pref2 e IC2_med.
#  3. Quita el scope vacío "IC 2 (fase a)" (leía etiquetas que no existían).
#  4. Agrega scopes "IC 2" ... "IC 7": cada uno lee las etiquetas Pref<k> e IC<k>_med,
#     sirve para un IC en cualquier fase, y no reclama si el IC aún no existe.
#  5. Define P_IC2 (perfil de prueba) y P_IC3 ... P_IC7 (en cero) en Initialization.
use strict; use warnings;
my $f = shift or die "uso: perl ordenar_unidades_IC.pl archivo.plecs\n";
open my $in, '<:raw', $f or die; local $/; my $t = <$in>; close $in;
my $crlf = ($t =~ /\r\n/) ? 1 : 0; $t =~ s/\r\n/\n/g;

# ---------- utilidades para bloques de nivel superior (indentación 4) ----------
sub bloques { my ($txt, $kind) = @_; my @r;
  while ($txt =~ /^(    $kind \{\n(?:.*?\n)*?    \}\n)/mg) { push @r, $1 } @r }
sub quitar { my ($ref, $blk) = @_; my $i = index($$ref, $blk); die "no encontrado\n$blk" if $i < 0; substr($$ref, $i, length $blk) = ''; }
sub cambiar { my ($ref, $old, $new) = @_; my $i = index($$ref, $old); die "no encontrado:\n$old" if $i < 0; substr($$ref, $i, length $old) = $new; }

# ---------- 2. renombrar la copia del IC ----------
$t =~ s/"IC 1 \+ MR 2"/"IC 2 + MR 2"/g;
$t =~ s/"G_Pref1"/"G_Pref2"/g;      $t =~ s/"G_IC1_med1"/"G_IC2_med"/g;
$t =~ s/(Name\s+"G_Pref2"(?:.*?\n)*?\s+Value\s+)"Pref1"/$1"Pref2"/;
$t =~ s/(Name\s+"G_IC2_med"(?:.*?\n)*?\s+Value\s+)"IC1_med1"/$1"IC2_med"/;

# ---------- 3. quitar el scope vacío y sus From ----------
my @quitar = ('IC 2 (fase a)', map { "F_IC 1 (fase a)_$_" } 4..7);
for my $c (bloques($t, 'Component')) { for my $n (@quitar) { quitar(\$t, $c) if $c =~ /^      Name\s+"\Q$n\E"$/m } }
for my $c (bloques($t, 'Connection')) { quitar(\$t, $c) if $c =~ /"IC 2 \(fase a\)"/ }

# ---------- 1. cargas ----------
my $comp = '';
for (['a', 1320, 500], ['b', 1200, 530], ['c', 1080, 560]) { my ($p, $x, $y) = @$_;
  $comp .= "    Component {\n      Type          Resistor\n      Name          \"Carga $p\"\n      Show          on\n"
         . "      Position      [$x, $y]\n      Direction     up\n      Flipped       off\n      LabelPosition west\n"
         . "      Parameter {\n        Variable      \"R\"\n        Value         \"R_nog_$p\"\n        Show          off\n      }\n    }\n"; }
for my $c (bloques($t, 'Connection')) {
  if ($c =~ /SrcComponent\s+"L2a"\n\s+SrcTerminal\s+2\n/) { cambiar(\$t, $c, <<'X'); }
    Connection {
      Type          Wire
      SrcComponent  "L2a"
      SrcTerminal   2
      Points        [885, 400]
      Branch {
        DstComponent  "IC 1 + MR 1"
        DstTerminal   2
      }
      Branch {
        Points        [1320, 400]
        Branch {
          DstComponent  "Carga a"
          DstTerminal   1
        }
        Branch {
          Points        [1380, 400]
          DstComponent  "van"
          DstTerminal   1
        }
      }
    }
X
  elsif ($c =~ /SrcComponent\s+"L2b"\n\s+SrcTerminal\s+2\n/) { cambiar(\$t, $c, <<'X'); }
    Connection {
      Type          Wire
      SrcComponent  "L2b"
      SrcTerminal   2
      Points        [1200, 460]
      Branch {
        DstComponent  "Carga b"
        DstTerminal   1
      }
      Branch {
        Points        [1260, 460]
        DstComponent  "vbn"
        DstTerminal   1
      }
    }
X
  elsif ($c =~ /SrcComponent\s+"L2c"\n\s+SrcTerminal\s+2\n/) { cambiar(\$t, $c, <<'X'); }
    Connection {
      Type          Wire
      SrcComponent  "L2c"
      SrcTerminal   2
      Points        [700, 515; 1080, 515]
      Branch {
        DstComponent  "Carga c"
        DstTerminal   1
      }
      Branch {
        Points        [1140, 515]
        DstComponent  "vcn"
        DstTerminal   1
      }
    }
X
  elsif ($c =~ /SrcComponent\s+"L2n"\n\s+SrcTerminal\s+2\n/) { cambiar(\$t, $c, <<'X'); }
    Connection {
      Type          Wire
      SrcComponent  "L2n"
      SrcTerminal   2
      Points        [905, 600]
      Branch {
        DstComponent  "IC 1 + MR 1"
        DstTerminal   3
      }
      Branch {
        Points        [1080, 600]
        Branch {
          DstComponent  "Carga c"
          DstTerminal   2
        }
        Branch {
          Points        [1140, 600]
          Branch {
            DstComponent  "vcn"
            DstTerminal   2
          }
          Branch {
            Points        [1200, 600]
            Branch {
              DstComponent  "Carga b"
              DstTerminal   2
            }
            Branch {
              Points        [1260, 600]
              Branch {
                DstComponent  "vbn"
                DstTerminal   2
              }
              Branch {
                Points        [1320, 600]
                Branch {
                  DstComponent  "Carga a"
                  DstTerminal   2
                }
                Branch {
                  Points        [1380, 600]
                  Branch {
                    DstComponent  "van"
                    DstTerminal   2
                  }
                  Branch {
                    Points        [1460, 600]
                    DstComponent  "vn"
                    DstTerminal   1
                  }
                }
              }
            }
          }
        }
      }
    }
X
}

# ---------- 4. scopes IC 2 ... IC 7 ----------
sub from_c { my ($n, $tag, $x, $y) = @_;
  "    Component {\n      Type          From\n      Name          \"$n\"\n      Show          off\n      Position      [$x, $y]\n"
. "      Direction     right\n      Flipped       off\n      LabelPosition west\n"
. "      Parameter {\n        Variable      \"Tag\"\n        Value         \"$tag\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"Visibility\"\n        Value         \"3\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"NoMatchingCounterpartAction\"\n        Value         \"3\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"CustomMessage\"\n        Value         \"\"\n        Show          off\n      }\n    }\n" }
sub fcn_c { my ($n, $e, $x, $y) = @_;
  "    Component {\n      Type          Function\n      Name          \"$n\"\n      Show          off\n      Position      [$x, $y]\n"
. "      Direction     right\n      Flipped       off\n      LabelPosition north\n      Frame         [-30, -10; 30, 10]\n"
. "      Parameter {\n        Variable      \"f(u)\"\n        Value         \"$e\"\n        Show          off\n      }\n    }\n" }
sub mux_c { my ($n, $x, $y) = @_;
  "    Component {\n      Type          SignalMux\n      Name          \"$n\"\n      Show          off\n      Position      [$x, $y]\n"
. "      Direction     right\n      Flipped       off\n      LabelPosition south\n      Frame         [-2, -20; 7, 20]\n"
. "      Parameter {\n        Variable      \"Width\"\n        Value         \"2\"\n        Show          off\n      }\n    }\n" }
sub axis { my ($nm, @s) = @_; my $sig = join(', ', map { "\"$_\"" } @s);
  ("      Axis {\n        Name          \"$nm\"\n        AutoScale     1\n        MinValue      0\n        MaxValue      1\n"
 . "        Signals       {$sig}\n        SignalTypes   [ ]\n        Untangle      0\n        KeepBaseline  off\n        BaselineValue 0\n      }\n",
   "        Axis {\n          Name          \"\"\n          AutoScale     1\n          MinValue      0\n          MaxValue      1\n"
 . "          Signals       {$sig}\n          Untangle      0\n          KeepBaseline  off\n          BaselineValue 0\n        }\n") }
sub scope_c { my ($n, $x, $y) = @_;
  my @a = (axis("P_IC [W] (> 0 entrega)", 'consigna', 'P_IC'), axis('V_dc [V]', 'V_dc'), axis('Q_ac [var]', 'Q_ac'));
  "    Component {\n      Type          Scope\n      Name          \"$n\"\n      Show          on\n      Position      [$x, $y]\n"
. "      Direction     up\n      Flipped       off\n      LabelPosition south\n      Frame         [-15, -20; 15, 20]\n"
. "      Location      [0, 71; 1710, 1036]\n      Axes          \"3\"\n      TimeRange     \"0\"\n      ScrollingMode \"1\"\n"
. "      SingleTimeAxis \"1\"\n      Open          \"0\"\n      Ts            \"-1\"\n      SampleLimit   \"0\"\n"
. "      XAxisLabel    \"Tiempo / s\"\n      ShowLegend    \"2\"\n" . $a[0] . $a[2] . $a[4]
. "      Fourier {\n        SingleXAxis       on\n        AxisLabel         \"Frequency / Hz\"\n        Scaling           0\n"
. "        PhaseDisplay      0\n        ShowFourierLegend off\n" . $a[1] . $a[3] . $a[5] . "      }\n    }\n" }
sub sig { my ($s, $st, $d, $dt) = @_;
  "    Connection {\n      Type          Signal\n      SrcComponent  \"$s\"\n      SrcTerminal   $st\n      DstComponent  \"$d\"\n      DstTerminal   $dt\n    }\n" }
# Conexión punto a punto con quiebres explícitos (sin ramas: una rama sin
# coordenadas la dibuja PLECS desde el origen del esquema).
sub sigp { my ($s, $st, $d, $dt, @pts) = @_;
  my $p = @pts ? "      Points        [" . join('; ', map { "$_->[0], $_->[1]" } @pts) . "]\n" : '';
  "    Connection {\n      Type          Signal\n      SrcComponent  \"$s\"\n      SrcTerminal   $st\n$p      DstComponent  \"$d\"\n      DstTerminal   $dt\n    }\n" }
# Goto y Constant para el "enchufe" provisorio de las ranuras sin IC (3 ... 7).
sub goto_c { my ($n, $tag, $x, $y) = @_;
  "    Component {\n      Type          Goto\n      Name          \"$n\"\n      Show          off\n      Position      [$x, $y]\n"
. "      Direction     right\n      Flipped       off\n      LabelPosition east\n"
. "      Parameter {\n        Variable      \"Tag\"\n        Value         \"$tag\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"Visibility\"\n        Value         \"3\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"NoMatchingCounterpartAction\"\n        Value         \"2\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"CustomMessage\"\n        Value         \"\"\n        Show          off\n      }\n    }\n" }
sub const_c { my ($n, $v, $x, $y) = @_;
  "    Component {\n      Type          Constant\n      Name          \"$n\"\n      Show          on\n      Position      [$x, $y]\n"
. "      Direction     right\n      Flipped       off\n      LabelPosition north\n      Frame         [-20, -10; 20, 10]\n"
. "      Parameter {\n        Variable      \"Value\"\n        Value         \"$v\"\n        Show          off\n      }\n"
. "      Parameter {\n        Variable      \"DataType\"\n        Value         \"10\"\n        Show          off\n      }\n    }\n" }
# Ranuras IC 2 ... IC 7. Cada fila es una línea recta:
#   Pref<k>  ----------------------------------> Mux (entrada 2)
#   IC<k>_med -> u[1] (P_IC) ------------------> Mux (entrada 3) -> Scope 1
#   IC<k>_med -> u[3] (V_dc) ------------------------------------> Scope 2
#   IC<k>_med -> u[2] (Q_ac) ------------------------------------> Scope 3
# Mux SignalMux: terminal 1 = salida, 2 y 3 = entradas.
my ($scomp, $sconn) = ('', '');
for my $k (2 .. 7) {
  my $y = 150 + ($k - 2) * 150; my $s = "IC $k";
  my ($yr, $yp, $yv, $yq) = ($y - 30, $y - 10, $y + 20, $y + 50);   # filas
  my $ym = $y - 20;                                                  # centro del Mux (entradas en ym-10 y ym+10)
  $scomp .= from_c("F_Pref$k", "Pref$k", 1990, $yr)
          . from_c("F_IC${k}_P", "IC${k}_med", 1990, $yp)
          . from_c("F_IC${k}_V", "IC${k}_med", 1990, $yv)
          . from_c("F_IC${k}_Q", "IC${k}_med", 1990, $yq)
          . fcn_c("P_IC $k", 'u[1]', 2090, $yp) . fcn_c("V_dc $k", 'u[3]', 2090, $yv) . fcn_c("Q_ac $k", 'u[2]', 2090, $yq)
          . mux_c("Mux IC $k", 2200, $ym) . scope_c($s, 2320, $y + 10);
  if ($k >= 3) {   # enchufe provisorio: se reemplaza al conectar el IC k
    $scomp .= const_c("Sin IC $k (consigna)", "0", 1850, $yr) . goto_c("G_Pref$k", "Pref$k", 1910, $yr)
             . const_c("Sin IC $k (med)", "[0 0 0 0]", 1850, $yv) . goto_c("G_IC${k}_med", "IC${k}_med", 1910, $yv);
    $sconn .= sigp("Sin IC $k (consigna)", 1, "G_Pref$k", 1) . sigp("Sin IC $k (med)", 1, "G_IC${k}_med", 1);
  }
  $sconn .= sigp("F_Pref$k", 1, "Mux IC $k", 2)
          . sigp("F_IC${k}_P", 1, "P_IC $k", 1) . sigp("F_IC${k}_V", 1, "V_dc $k", 1) . sigp("F_IC${k}_Q", 1, "Q_ac $k", 1)
          . sigp("P_IC $k", 2, "Mux IC $k", 3)
          . sigp("Mux IC $k", 1, $s, 1, [2250, $ym], [2250, $y])
          . sigp("V_dc $k", 2, $s, 2, [2260, $yv], [2260, $y + 10])
          . sigp("Q_ac $k", 2, $s, 3, [2270, $yq], [2270, $y + 20]);
}
# insertar componentes antes de la primera conexión del nivel superior, y conexiones al final de ellas
my $i = index($t, "\n    Connection {\n"); die "sin conexiones" if $i < 0;
substr($t, $i + 1, 0) = $comp . $scomp;
my @cn = bloques($t, 'Connection'); my $last = $cn[-1]; my $j = rindex($t, $last) + length $last;
substr($t, $j, 0) = $sconn;

# ---------- 5. consignas en Initialization ----------
cambiar(\$t, 'P_IC2 = 0*P_IC1;', 'P_IC2 = [0 0 0 0 1000 1000 -1000 -1000];  P_IC3 = 0*P_IC1;  P_IC4 = 0*P_IC1;  P_IC5 = 0*P_IC1;  P_IC6 = 0*P_IC1;  P_IC7 = 0*P_IC1;');

open my $out, '>:raw', $f or die; $t =~ s/\n/\r\n/g if $crlf; print $out $t; close $out;
print "listo: cargas, IC 2 + MR 2, scopes IC 2..IC 7 y P_IC2..P_IC7\n";
