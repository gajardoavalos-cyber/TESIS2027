#!/usr/bin/perl
# corregir_scope.pl — Pone Scope = Schematic (valor "2") en los Goto y From
# que tenían Scope = Global (valor "1") dentro de las unidades "IC + MR".
# En PLECS 5 el parámetro "Visibility" de Goto/From es el Scope:
#   1 = Global, 2 = Schematic, 3 = Masked Subsystem.
# Con Global, al copiar una unidad IC + MR se repiten etiquetas y PLECS no
# deja simular ("The following Goto blocks have the same tag ... scope 'Global'").
# Uso:  perl corregir_scope.pl Alimentador_BT4H_IC_fase_a.plecs
use strict; use warnings;
my $f = shift or die "uso: perl corregir_scope.pl archivo.plecs\n";
open my $in, '<:raw', $f or die "no puedo abrir $f\n"; my @l = <$in>; close $in;
my @st; my $d = 0; my $var = ''; my $n = 0;
for my $i (0 .. $#l) {
  local $_ = $l[$i];
  push @st, { d => $d, t => '' } if /^\s*Component \{/;
  $st[-1]{t} = $1 if @st && $st[-1]{d} + 1 == $d && /^\s*Type\s+(\S+)/ && !$st[-1]{t};
  $var = $1 if /Variable\s+"(\w+)"/;
  if (@st && $st[-1]{t} =~ /^(Goto|From)$/ && $var eq 'Visibility' && /^(\s*Value\s+)"1"/) {
    $l[$i] =~ s/"1"/"2"/; $n++; $var = '';
  }
  my $o = () = /\{/g; my $c = () = /\}/g; $d += $o - $c;
  pop @st while @st && $d <= $st[-1]{d};
}
open my $out, '>:raw', $f or die; print $out @l; close $out;
print "$f: $n Goto/From pasados de Global a Schematic\n";
