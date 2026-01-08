source activate
conda create -n gmxmmpbsa python=3.10 -y -q
conda activate gmxmmpbsa
conda install -c conda-forge "mpi4py<=3.1.5" "ambertools<=23.3" "openssh" -y -q
python -m pip install "pyqt6<=6.6.1" 
python -m pip install gmx_MMPBSA
# Optional
conda install -c conda-forge "gromacs<=2023.4" pocl -y -q  
