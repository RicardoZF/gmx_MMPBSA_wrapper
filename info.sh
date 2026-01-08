#!/bin/bash
pdb=$1
out=$2

mkdir -pv $out
ndxf=$out/index.ndx
for i in "splitch1" "q";do echo $i; done | gmx make_ndx -f $pdb -o $ndxf
#grep  "\[" $ndxf  | nl | awk '{print $1-1,$3}' | grep -E "1 Protein| L|chain" > $out/group
grep  "\[" $ndxf  | nl | awk '{print $1-1,$3}' | grep -E "1 Protein|chain" > $out/group
if [[ -n $3 ]];then
  echo "13 L01" >> $out/group
fi
