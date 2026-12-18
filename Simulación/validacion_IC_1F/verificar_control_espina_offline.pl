# Simulacion fuera de PLECS del control nuevo del IC (bloques nativos: Discrete PID con Euler hacia adelante,
# anti-windup por recalculo, integrador de theta sin envolver) frente a una red ideal de 220 V.
# Uso: perl verificar_control_espina_offline.pl
use strict; use warnings; my $pi = 4*atan2(1,1);
my $Ts=1/15000; my $f_g=50; my $Vg_rms=220; my $Vg_pk=sqrt(2)*$Vg_rms; my $w_g=2*$pi*$f_g; my $w_e=$w_g;
my ($L_f,$R_f,$Vdc)=(4e-3,0.1,400);
# PR
my ($f_bw,$Kr,$wc)=(800,200,5); my $Kp_pr=$L_f*2*$pi*$f_bw; my $kw=$w_g/(sin($w_g*$Ts/2)/cos($w_g*$Ts/2));
my ($b1,$a1,$a0)=(2*$Kr*$wc,2*$wc,$w_g**2); my $d0=$kw**2+$a1*$kw+$a0; my $d1=2*$a0-2*$kw**2; my $d2=$kw**2-$a1*$kw+$a0;
my @den_PR=map{$_/$d0}($d0,$d1,$d2); my @num_PR=map{$Kp_pr*$den_PR[$_]} 0..2; $num_PR[0]+=$b1*$kw/$d0; $num_PR[2]-=$b1*$kw/$d0;
# APF
my $k_apf=$w_e/(sin($w_e*$Ts/2)/cos($w_e*$Ts/2)); my $a_apf=($w_e-$k_apf)/($w_e+$k_apf);
# PLL
my $wn=2*$pi*20; my $Kp_pll=2*0.707*$wn; my $Ki_pll=$wn**2;
# LPF, Notch
my $w_c=2*$pi*5; my $a_lp=$w_c*$Ts/(2+$w_c*$Ts); my $b_lp=(2-$w_c*$Ts)/(2+$w_c*$Ts);
my $w_N=2*$w_e; my $N1=2*0.5*$w_N; my $k_n=$w_N/(sin($w_N*$Ts/2)/cos($w_N*$Ts/2));
my $n0=$k_n**2+$w_N**2; my $n1=2*$w_N**2-2*$k_n**2; my $d0n=$k_n**2+$N1*$k_n+$w_N**2; my $d2n=$k_n**2-$N1*$k_n+$w_N**2;
my @num_N=map{$_/$d0n}($n0,$n1,$n0); my @den_N=map{$_/$d0n}($d0n,$n1,$d2n);
my $S_IC=6000; my $I_max=sqrt(2)*$S_IC/$Vg_rms; my $Kp_P=2/$Vg_pk; my $Ki_P=$Kp_P*$w_c; my $Kaw=$w_c;
sub tf { my ($n,$d)=@_; my @n=@$n; my @d=@$d; unshift @n,0 while @n<@d; return {n=>\@n,d=>\@d,z=>[(0)x(@d)]} }
sub step { my ($f,$u)=@_; my ($n,$d,$z)=@$f{qw(n d z)}; my $y=$n->[0]*$u+$z->[0]; my $N=@$d;
  for my $i(1..$N-1){ $z->[$i-1]=$n->[$i]*$u-$d->[$i]*$y+($i<$N-1?$z->[$i]:0) } return $y }
my $APF=tf([$a_apf,1],[1,$a_apf]); my $xpll=0; my $Kbc=$Ki_P/$Kp_P;
my %F=map{$_=>tf([$a_lp,$a_lp],[1,-$b_lp])} qw(P Q Pr Qr); my %N=map{$_=>tf(\@num_N,\@den_N)} qw(P Q);
my $PR=tf(\@num_PR,\@den_PR);
my ($th,$xP,$xQ,$io,$vinv)=(0,0,0,0,0); my ($Pm,$Qm,$Id,$Iq,$w,$Vh,$xi)=(0)x7;
my $sub=20; my $dt=$Ts/$sub; my $N=int(2.0/$Ts);
my @chk=(0.10,0.39,0.42,0.45,0.55,0.89,0.95,1.39,1.45,1.69,1.75,1.99); my %out; my @buf; my ($sp,$sq)=(0,0);
my $NB=int(1/($f_g*$Ts)+0.5); my $err2=0;
for my $k(0..$N){ my $t=$k*$Ts;
  my $Ps = $t<0.4?0:($t<0.9?1850:($t<1.4?-3000:5000)); my $Qs=$t<1.7?0:2000;
  my $vg=$Vg_pk*sin($w_g*$t);
  # control
  my $vb=step($APF,$vg); my $u=sqrt($vg**2+$vb**2); $Vh=$u<0.5*$Vg_pk?0.5*$Vg_pk:$u;
  $xi=($vb*cos($th)-$vg*sin($th))/$Vh; my $dw=$Kp_pll*$xi+$xpll; $xpll+=$Ts*$Ki_pll*$xi; $w=$w_e+$dw; my $thc=$th;
  $Pm=step($N{P},step($F{P},$vg*$io)); $Qm=step($N{Q},step($F{Q},$vb*$io));
  my $Pr=step($F{Pr},$Ps); my $Qr=step($F{Qr},$Qs); my $eP=$Pr-$Pm; my $eQ=$Qr-$Qm;
  my $ffd=2*$Ps/$Vh; my $uP=$Kp_P*$eP+$xP; my $Idu=$ffd+$uP; $Id=$Idu>$I_max?$I_max:($Idu<-$I_max?-$I_max:$Idu);
  my $ffq=2*$Qs/$Vh; my $uQ=$Kp_P*$eQ+$xQ; my $Iqu=$ffq+$uQ; my $L=sqrt(abs($I_max**2-$Id**2)); $Iq=$Iqu<$L?$Iqu:$L; $Iq=$Iq>-$L?$Iq:-$L;
  $xP+=$Ts*($Ki_P*$eP+$Kbc*(($Id-$ffd)-$uP)); $xQ+=$Ts*($Ki_P*$eQ+$Kbc*(($Iq-$ffq)-$uQ));
  my $iref=$Id*cos($thc)+$Iq*sin($thc); my $vL=step($PR,$iref-$io); $vinv=$vg+$vL; $vinv=(abs($vinv+$Vdc)-abs($vinv-$Vdc))/2;
  $th+=$Ts*$w; $err2+=($iref-$io)**2 if $t>1.0 && $t<1.39;
  # potencia real (promedio de un ciclo) como referencia de verdad
  push @buf,[$vg*$io,0]; $sp+=$vg*$io; my $vq=$Vg_pk*sin($w_g*$t-$pi/2); $sq+=$vq*$io; push @{$buf[-1]},$vq*$io;
  if(@buf>$NB){ my $o=shift @buf; $sp-=$o->[0]; $sq-=$o->[2] }
  # planta
  for(1..$sub){ my $tt=$t+($_-1)*$dt; my $v=$Vg_pk*sin($w_g*$tt); $io+=$dt*($vinv-$R_f*$io-$v)/$L_f }
  for my $c(@chk){ if(abs($t-$c)<$Ts/2){ printf "t=%.2f P*=%6d P_f=%8.1f P_real=%8.1f | Q*=%5d Q_f=%7.1f Q_real=%7.1f | Id=%6.2f Iq=%6.2f w=%7.2f V^=%6.1f xi=%8.5f\n",$t,$Ps,$Pm,$sp/@buf,$Qs,$Qm,$sq/@buf,$Id,$Iq,$w,$Vh,$xi } }
}
printf "error rms de corriente (1.0-1.39 s): %.4f A\n", sqrt($err2/int(0.39/$Ts));
