#!/bin/bash
# -- 删除mpirun -np参数交给slurm管理 -- #

module load openmpi/4.1.2

PKG_DPATH=`realpath $(dirname $0)`

ENV="/sugon_store/zhoufan/.miniconda3/envs/gmxmmpbsa"
export PATH=$ENV/bin:$PATH
source $ENV/amber.sh
#export LIBRARY_PATH=$ENV/lib:$LIBRARY_PATH
#export LD_LIBRARY_PATH=$ENV/lib:$LD_LIBRARY_PATH
export LIBRARY_PATH=/lib64:$LIBRARY_PATH
export LD_LIBRARY_PATH=/lib64:$LD_LIBRARY_PATH

# update gromacs TOP
export GMXLIB=/sugon_store/zhoufan/apps/autoMD/autoMD/utils/top

gbsa=1
gpb=0
out="mmpbsa_out"
start=1
end="-1"
stride=1
decomp=0
ncpus=16
receptor=1
ligand=13


Usage(){
	echo "Usage: "
	echo "      sh mmpbsa.sh [-p/--pdb inp.pdb ] [-t/--trajf inp.xtc ] [-o/--output out ] [--start 1] [--end -1] [--stride 1] \
  [-r/--receptor  1] [-l/--ligand  13] [--mdinp inp.mdinp] [--pbsa] [--decomp 0] [--ncpus ncpus 16 ] [--gpb]"
	exit 1
}

if [[ $# -eq 0 ]];then
  Usage
fi

POSITIONAL=()  
while [[ $# -gt 0 ]]; do  
 key="$1"  
 case $key in  
   -p|--pdb) 
     pdb="$2"  
     shift # past argument  
     shift # past value  
     ;;  
   -t|--trajf)  
     trajf="$2"  
     shift # past argument  
     shift # past value  
     ;;  
   -o|--output)  
     out="$2"  
     shift # past argument  
     shift # past value  
     ;;  
   --start)  
     start="$2"  
     shift # past argument  
     shift # past value  
     ;;  
   --end)  
     end="$2"  
     shift # past argument  
     shift # past value  
     ;;  
   --stride)  
     stride="$2"  
     shift # past argument  
     shift # past value  
     ;;
   -r|--receptor)  
     receptor="$2"  
     shift # past argument  
     shift # past value  
     ;;
   -l|--ligand) 
     ligand="$2"  
     shift # past argument  
     shift # past value  
     ;;
   --mdinp) 
     mdinp="$2"  
     shift # past argument  
     shift # past value  
     ;; 
   --pbsa)  
     gbsa=0
     shift # past argument  
     ;;
   --gpb)  
     gpb=1
     shift # past argument  
     ;;
   --decomp)
     decomp=1
     shift # past argument  
     ;;
   --ncpus)
     ncpus=$2
     shift # past argument
     shift # past argument  
     ;;
     *)
    Usage
    # POSITIONAL+=("$1") # save it in an array for later  
    # shift # past argument  
    ;;  
 esac  
done 

mdinp=`realpath $mdinp`
pdb=`realpath $pdb`
trajf=`realpath $trajf`


if [[ $end == "-1" ]];then
  end=9999999
fi

mkdir -pv $out
out=`realpath $out`
# cd $out

mmpbsaout="$out/mmpbsa_out"
mkdir -pv $mmpbsaout
cd $mmpbsaout

format=`basename $trajf | awk -F. '{print $NF}'`
if [[ $format != "xtc" ]];then
   conver_trajf="$mmpbsaout/out.xtc"
   python -c "import mdtraj as md; traj=md.load('$trajf', top='$pdb'); traj.save('$conver_trajf');"
   trajf=$conver_trajf
fi

# make mmf
if [[ $gpb -eq 1 ]];then
  gtype="gpb"
else
  if [[ $gbsa -eq 1 ]]; then
    gtype="gb"
  else
    gtype="pb"
  fi
fi

PBIN=$PKG_DPATH/configs/$gtype.in
mmf="$mmpbsaout/mmpbsa.in"

cp $PBIN $mmf

sed -i "4c startframe=$start" $mmf
sed -i "5c endframe=$end" $mmf
sed -i "6c interval=$stride" $mmf

if [[ $decomp -eq 0 ]];then
  sed -i "10,14d" $mmf
fi
# tagpdb="top.pdb"
# cp $pdb $tagpdb

mdinp2=$mmpbsaout/mdinp
cp -r $mdinp $mdinp2
topf="$mdinp2/topol.top"

ndxf=$mmpbsaout/index.ndx
for i in "splitch1" "q";do echo $i; done | gmx make_ndx -f $pdb -o $ndxf 

#rndx=`grep  "\[" $ndxf |  nl | awk -v r=$receptor '$3==r{print $1-1}'`
#lndx=`grep  "\[" $ndxf |  nl | awk -v l=$ligand   '$3==l{print $1-1}'`


# for i in "$group1" "$group2" "q";do echo $i; done | gmx make_ndx -f $pdb -o index.ndx
# nl=`grep '\[' index.ndx  | nl | tail -n 1 | awk '{print $1-1}'`
# mpirun -np $ncpus gmx_MMPBSA -O -i $mmf  -cs $pdb -ct $trajf -ci index.ndx -cg $receptor $ligand -cp $topf -o FINAL_RESULTS_MMPBSA.dat -eo FINAL_RESULTS_MMPBSA.csv

cmd="mpirun -n $ncpus gmx_MMPBSA -O -i $mmf  -cs $pdb -ct $trajf -ci index.ndx -cg $receptor $ligand -cp $topf -o FINAL_RESULTS_MMPBSA.dat -eo FINAL_RESULTS_MMPBSA.csv -nogui"
#cmd="mpirun --map-by gmx_MMPBSA -O -i $mmf  -cs $pdb -ct $trajf -ci index.ndx -cg $receptor $ligand -cp $topf -o FINAL_RESULTS_MMPBSA.dat -eo FINAL_RESULTS_MMPBSA.csv -nogui"
echo "CMD: $cmd"
$cmd

cd $out
# anaout="$out/anaout"
cmd="python $PKG_DPATH/mmpbsa_ana.py -i $mmpbsaout -o $out -m $gtype"
if [[ $decomp -eq 1 ]];then
  cmd="$cmd --decomp"
fi
echo "CMD: $cmd"
$cmd

# osp.join(output, "ddg.csv")
# osp.join(output, "decomp_mmpbsa.png")
# osp.join(output, 'decomp.csv')
zipf="$out/ddg.csv"
if [[ $decomp -eq 1 ]];then
  zipf="$zipf,$out/decomp_mmpbsa.png,$out/decomp.csv"
fi
#python $PKG_DPATH/bfzip.py "$out" "$zipf"

if [[ -f $zipf ]];then
  rm -rf $mmpbsaout/mdinp $mmpbsaout/out.xtc
fi

#if [[ $format != "xtc" ]];then
#  rm -f $mmpbsaout/out.xtc
#fi
