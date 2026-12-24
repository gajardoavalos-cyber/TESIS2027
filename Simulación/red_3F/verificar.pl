#!/usr/bin/perl
# verificar.pl - revision estructural de un .plecs (no reemplaza abrirlo en PLECS)
#   perl verificar.pl ../Red_3F_MR_por_fase.plecs
use strict; use warnings;
use FindBin; use lib $FindBin::Bin;
use plecs_io;

my $f = shift or die "uso: perl verificar.pl archivo.plecs\n";
my $arb = leer($f);
my $P = $arb->[0];
my (@err, @avi);
my (%goto, %from);

# terminales por tipo: [numero de terminales, terminales de entrada de senal]
# numero de entradas de bloques con salida en el terminal 1 (Sum, Product, MinMax, Math)
sub nin {
  my ($c) = @_;
  my $t = attr($c, 'Type');
  if ($t =~ /^(Sum|Product)$/) { my $i = param($c, 'Inputs'); return $i =~ /^\d+$/ ? $i : scalar(() = $i =~ /[-+*\/]/g) }
  return param($c, 'Inputs') if $t eq 'MinMax';
  return (param($c, 'Operator') >= 5 ? 2 : 1) if $t eq 'Math';
  return undef;
}
sub ancho { my $w = param($_[0], "Width") // 1; return $w =~ /\[/ ? scalar(() = $w =~ /\d+/g) : $w }   # Width puede ser vector: [2 2]
sub nterm {
  my ($c) = @_;
  my $t = attr($c, 'Type');
  my $nin = nin($c);
  return $nin + 1 if defined $nin;
  return 2 if $t =~ /^(Abs|Trigonometry|DiscreteIntegrator)$/;
  return scalar grep { $_->{c} && $_->{k} eq 'Terminal' } @{ $c->{c} } if $t eq 'Reference';
  my %fijo = (Resistor => 2, Inductor => 2, Capacitor => 2, Ammeter => 3, Voltmeter => 3, VoltageSource => 3,
              CurrentSource => 3, ACVoltageSource => 2, Ground => 1, Goto => 1, From => 1, Port => 1, Input => 1,
              Output => 1, Clock => 1, Function => 2, PeriodicAverage => 2, Lookup1D => 2, Sum => 3, Saturation => 2,
              DiscreteTransferFunction => 2, TransferFunction => 2, Integrator => 2, Delay => 2, ZeroOrderHold => 2, DiscreteMean => 2, Step => 1, Switch => 3, SineGenerator => 1, CScript => 2, Gain => 2, Constant => 1);
  return $fijo{$t} if $fijo{$t};
  return ancho($c) + 1 if $t eq 'SignalMux' || $t eq 'SignalDemux';
  return attr($c, 'Axes') if $t eq 'Scope';
  return scalar grep { $_->{c} && $_->{k} eq 'Terminal' } @{ $c->{c} } if $t eq 'Subsystem';
  return undef;
}
sub entradas {             # terminales que reciben senal (no pueden tener dos fuentes)
  my ($c) = @_;
  my $t = attr($c, 'Type');
  my $nin = nin($c);
  return 2 .. $nin + 1 if defined $nin;
  return 1 if $t =~ /^(Abs|Trigonometry|DiscreteIntegrator|Gain)$/;
  if ($t eq 'Reference') { my @T = grep { $_->{c} && $_->{k} eq 'Terminal' } @{ $c->{c} }; return grep { attr($T[$_ - 1], 'Type') eq 'Input' } 1 .. @T }
  my %e = (Goto => [1], Output => [1], Function => [1], PeriodicAverage => [2], Lookup1D => [1], Sum => [2, 3],
           Saturation => [1], DiscreteTransferFunction => [1], TransferFunction => [1], Delay => [1], ZeroOrderHold => [1], DiscreteMean => [1], CScript => [1], Switch => [3], VoltageSource => [3], CurrentSource => [3]);
  return @{ $e{$t} } if $e{$t};
  return 2 .. ancho($c) + 1 if $t eq 'SignalMux';
  return 1 if $t eq 'SignalDemux';
  return 1 .. attr($c, 'Axes') if $t eq 'Scope';
  if ($t eq 'Subsystem') {
    my @T = grep { $_->{c} && $_->{k} eq 'Terminal' } @{ $c->{c} };
    return grep { attr($T[$_ - 1], 'Type') eq 'Input' } 1 .. @T;
  }
  return ();
}

sub destinos {             # lista de [componente, terminal] de una conexion (con ramas)
  my ($x) = @_;
  my @d;
  my $dc = attr($x, 'DstComponent');
  push @d, [$dc, attr($x, 'DstTerminal')] if defined $dc;
  push @d, destinos($_) for grep { $_->{c} && $_->{k} eq 'Branch' } @{ $x->{c} };
  return @d;
}

sub revisar {
  my ($sch, $ruta) = @_;
  my %c; my %usado;
  for my $comp (comps($sch)) {
    my $n = attr($comp, 'Name');
    push @avi, "$ruta: nombre con barra '$n'" if $n =~ m{/};
    push @err, "$ruta: nombre repetido '$n'" if $c{$n};
    if (attr($comp, 'Type') =~ /^Signal(De)?mux$/i) {     # PLECS exige al menos 2 entradas (o salidas)
      my $w = param($comp, 'Width') // '';
      push @err, "$ruta/$n: Mux/Demux de una sola senal (Width = $w)" if $w =~ /^\s*\[?\s*1\s*\]?\s*$/;
    }
    if (attr($comp, 'Type') eq 'Scope') {                  # PLECS descarta el scope si Axes va sin comillas
      push @err, "$ruta/$n: Axes debe ir entre comillas" if grep { !$_->{c} && $_->{k} eq 'Axes' && !defined $_->{s} } @{ $comp->{c} };
    }
    push @err, "$ruta/$n: Demux en espejo (usar Flipped on)"
      if attr($comp, 'Type') eq 'SignalDemux' && attr($comp, 'Direction') eq 'right' && (attr($comp, 'Flipped') // '') ne 'on';
    $c{$n} = $comp;
    my $t = attr($comp, 'Type');
    if ($t eq 'Goto') { push @{ $goto{ param($comp, 'Tag') . ((param($comp, 'Visibility') // '') eq '2' ? '@' . $ruta : '') } }, "$ruta/$n" }
    if ($t eq 'From') { push @{ $from{ param($comp, 'Tag') . ((param($comp, 'Visibility') // '') eq '2' ? '@' . $ruta : '') } }, "$ruta/$n" }
    if ($t eq 'Subsystem') {
      my $s = schematic($comp);
      my @T = grep { $_->{c} && $_->{k} eq 'Terminal' } @{ $comp->{c} };
      my %idx;
      for my $p (comps($s)) {
        my $pt = attr($p, 'Type');
        next unless $pt =~ /^(Port|Input|Output)$/;
        my $i = param($p, 'Index');
        push @err, "$ruta/$n: indice $i repetido" if $idx{$i}++;
        my $tt = $T[$i - 1] ? attr($T[$i - 1], 'Type') : 'nada';
        push @err, "$ruta/$n: el puerto '" . attr($p, 'Name') . "' (indice $i, $pt) no calza con el terminal ($tt)" if $tt ne $pt;
      }
      push @err, "$ruta/$n: " . scalar(@T) . " terminales y " . scalar(keys %idx) . " puertos" if @T != keys %idx;
      revisar($s, "$ruta/$n");
    }
  }
  my %salida;   # PLECS no acepta dos conexiones de senal que parten del mismo terminal (deben ser ramas)
  for my $x (grep { $_->{c} && $_->{k} eq 'Connection' } @{ $sch->{c} }) {
    my $tipo = attr($x, 'Type');
    if (($tipo // '') eq 'Signal') {
      my $k = attr($x, 'SrcComponent') . '#' . attr($x, 'SrcTerminal');
      push @err, "$ruta: dos conexiones salen de '" . attr($x, 'SrcComponent') . "' terminal " . attr($x, 'SrcTerminal') . " (usar ramas)" if $salida{$k}++;
    }
    my @ext = ([attr($x, 'SrcComponent'), attr($x, 'SrcTerminal')], destinos($x));
    for my $e (@ext) {
      my ($nm, $tr) = @$e;
      my $comp = $c{$nm};
      unless ($comp) { push @err, "$ruta: conexion a bloque inexistente '$nm'"; next }
      my $nt = nterm($comp);
      push @avi, "$ruta: no conozco los terminales de " . attr($comp, 'Type') unless defined $nt;
      push @err, "$ruta: '$nm' no tiene terminal $tr (tiene $nt)" if defined $nt && ($tr < 1 || $tr > $nt);
      $usado{"$nm#$tr"}++;
    }
    if ($tipo eq 'Signal') {
      for my $d (destinos($x)) {
        my $comp = $c{ $d->[0] } or next;
        my %ent = map { $_ => 1 } entradas($comp);
        push @err, "$ruta: la senal llega a '$d->[0]' por el terminal $d->[1], que no es entrada" if %ent && !$ent{ $d->[1] };
      }
    }
  }
  for my $comp (values %c) {
    my $n = attr($comp, 'Name');
    for my $i (entradas($comp)) {
      my $k = $usado{"$n#$i"} // 0;
      # en bloques de libreria (Reference) las entradas opcionales quedan ocultas por la mascara
      push @err, "$ruta: entrada $i de '$n' sin conectar" if $k == 0 && !(attr($comp, 'Type') eq 'Reference' && $i > 1);
      push @err, "$ruta: entrada $i de '$n' con $k fuentes" if $k > 1;
    }
  }
}

revisar(schematic($P), '');

for my $t (sort keys %from) {
  my $g = $goto{$t} ? scalar @{ $goto{$t} } : 0;
  push @err, "tag '$t': $g Goto para " . join(', ', @{ $from{$t} }) if $g != 1;
}
for my $t (sort keys %goto) {
  push @err, "tag '$t' con " . @{ $goto{$t} } . " Goto: @{ $goto{$t} }" if @{ $goto{$t} } > 1;
  push @avi, "tag '$t' sin From (solo se escribe)" unless $from{$t};
}

# variables usadas en parametros vs definidas. Un subsistema con mascara y parametros tiene su propio espacio:
# adentro solo se ven sus parametros y lo que define su MaskInit (no las variables globales).
my @base = qw(pi inf u sin cos sqrt abs exp min max round tan ones zeros i j);
sub definidas { my ($c) = @_; $c //= ''; $c =~ s/\\n/\n/g; my %d = map { $_ => 1 } @base;
  for my $l (split /\n/, $c) { $l =~ s/%.*//; $d{$1} = 1 while $l =~ /\b([A-Za-z_]\w*)\s*=(?!=)/g } return \%d }
my %faltan;
sub usa { my ($v, $d) = @_; return if $v =~ /^\|/; while ($v =~ /(?<![\w.])([A-Za-z_]\w*)/g) { $faltan{$1}++ unless $d->{$1} } }
sub valores {
  my ($x, $d) = @_;
  my $es = $x->{k} eq 'Component' && (attr($x, 'Type') // '') eq 'Subsystem';
  my @p = grep { $_->{c} && $_->{k} eq 'Parameter' } @{ $x->{c} };
  my $dd = $d;
  if ($es && @p) { $dd = definidas(attr($x, 'MaskInit')); my $ini = $dd; $ini->{ attr($_, 'Variable') } = 1 for @p; $dd = $ini;
    my $m = attr($x, 'MaskInit') // ''; $m =~ s/\\n/\n/g; $m =~ s/%.*//mg; usa($m, $dd) }
  for my $it (@{ $x->{c} }) {
    next unless $it->{c};
    if ($it->{k} eq 'Parameter') {
      next if (attr($it, 'Variable') // '') =~ /^(Tag|Declarations|StartFcn|OutputFcn|UpdateFcn|DerivativeFcn|TerminateFcn|CustomMessage|DialogGeometry|.*Fcn)$/;
      usa(attr($it, 'Value') // '', $d);
    } else { valores($it, $dd) }
  }
}
valores(schematic($P), definidas(attr($P, 'InitializationCommands')));

print "== $f\n";
print "ERRORES (" . scalar(@err) . "):\n", map { "  - $_\n" } @err;
my %u; @avi = grep { !$u{$_}++ } @avi;
print "AVISOS (" . scalar(@avi) . "):\n", map { "  - $_\n" } @avi;
print "VARIABLES SIN DEFINIR: ", (join(', ', sort keys %faltan) || 'ninguna'), "\n";
