import os
import os.path as osp
import argparse
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from matplotlib.pyplot import MultipleLocator
from GMXMMPBSA.API import MMPBSA_API


def get_energy(mmxsa, gtype="gb"):
    mmpbsa = MMPBSA_API()
    mmpbsa.setting_time()
    mmpbsa.load_file(mmxsa)

    energy = mmpbsa.get_energy()
    decomp_data = mmpbsa.get_decomp_energy()
    delta_data = energy['data']['normal'][gtype]['delta']
    ddg = delta_data.loc['Average',].round(4)
    ddg['SD'] = delta_data['TOTAL']['SD'].round(4)
    ddg['SEM'] = delta_data['TOTAL']['SEM'].round(4)
    return ddg

def get_decomp(decompf, gtype="gb"):
    ndx = 0 if gtype=="gb" else 1
    df = pd.read_table(decompf, names=['g'])
    start_n = df[df['g'].str.contains('DELTAS:')].index.values[ndx]
    tmp = df.iloc[start_n+4:]
    end_n = tmp[tmp['g'].str.contains('Sidechain Energy Decomposition')].index.values[0]
    deltas = df.iloc[start_n+4:end_n].values
    totgs = []
    resns = []
    for i in range(deltas.shape[0]):
        totg = deltas[i,0].split(',')[-3]
        totg = round(eval(totg),4)
        resn = deltas[i,0].split(',')[0]
        totgs.append(totg)
        resns.append(resn)
    return np.array(resns), np.array(totgs)

def ana_decomp(decompf, gtype, output):
    
    resns, totgs = get_decomp(decompf, gtype)
    np.savetxt(osp.join(output, 'decomp.csv'), np.c_[resns, totgs], fmt="%s", delimiter=",")
    
    recg = totgs[np.char.startswith(resns, 'R')]
    ligg = totgs[np.char.startswith(resns, 'L')]
    
    ymin = np.min(totgs)
    ymax = np.max(totgs)
    fig, ax = plt.subplots(2,1,figsize=(10,5))
    for ndx, g in enumerate([recg, ligg]):
        ax[ndx].bar(range(g.size), g)
        xstep = g.size//36 if g.size//36 > 0 else 1
        ax[ndx].xaxis.set_major_locator(MultipleLocator(xstep))
        ax[ndx].set_xlim(0-1, g.size+1)
        ax[ndx].set_ylim(ymin-1, ymax+1)
        ax[ndx].invert_yaxis()
        xlabel = "Receptor" if ndx == 0 else "Ligand"
        ax[ndx].set_xlabel(xlabel)
        ax[ndx].set_ylabel('energy (kJ/mol)')
        ax[ndx].tick_params(axis="x", labelrotation=45)

    # fig.suptitle(f'MMGBSA', fontsize=20)
    plt.tight_layout()
    plt.savefig(osp.join(output, "decomp_mmpbsa.png"))

def analysis(mmpbsaout, output="anaout", gtype="gb", decomp=True):
    
    os.makedirs(output, exist_ok=True)
    # anaysis mmpb/gbsa result
    mmxsa = osp.join(mmpbsaout, "COMPACT_MMXSA_RESULTS.mmxsa")
    ddg = get_energy(mmxsa, gtype)
    print(ddg)
    ddgf = osp.join(output, "ddg.csv")
    ddg.to_csv(ddgf, header=None)

    # decomp 
    if decomp:
        # assert (A_res or B_res) is not None
        decompf = osp.join(mmpbsaout, "FINAL_DECOMP_MMPBSA.dat")
        ana_decomp(decompf, gtype, output)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument('-i', '--input', required=True, type=str, help='Directory of save gmx_MMPBSA output.')
    parser.add_argument("-o","--output", default="ddgout", type=str, help="Output, string. The Output directory path. [default: ddgout]")
    parser.add_argument('-m', '--model', default="gb", choices={"gb", "pb"}, type=str, help='Output model result, gb or pb. [default: gb]')
    parser.add_argument('--decomp', default=False, action='store_true', help='Perform decomposition analysis.')
    args = parser.parse_args()

    analysis(mmpbsaout=args.input, output=args.output, gtype=args.model, decomp=args.decomp)
