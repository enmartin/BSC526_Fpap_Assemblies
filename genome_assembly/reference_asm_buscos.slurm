#!/bin/bash
#SBATCH --job-name=reference_asm_buscos
#SBATCH --time=12:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=64G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

set -uo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate assembly_eval
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-32}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"

BUSCO="$WORK/reference_buscos"; mkdir -p "$BUSCO"
cd "$BUSCO"

export SG_ASSEMBLY="${PROJ_DATA}/Fpap_CLK1_2025Assembly/ncbi_dataset/data/GCA_025399855.1/GCA_025399855.1_ASM2539985v1_genomic.fna"

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "assessing: $SG_ASSEMBLY and $ASPE_ASSEMBLY"
echo "threads  : $THREADS"
echo "workdir	: $BUSCO"
echo "-----------------------------------------------------------"

# ===========================================================================
# 1. COMPLETENESS — conserved single-copy genes
# ===========================================================================
echo
echo "=== 1. gene-space completeness ==="
echo "BUSCO lineage = Actinopterygii_odb12.2"

mkdir -p "$BUSCO/compleasm"
mkdir -p "$BUSCO/compleasm/downloaded_lineages"
mkdir -p "$BUSCO/compleasm/aspe"
mkdir -p "$BUSCO/compleasm/shotgun"

compleasm download actinopterygii -L "${BUSCO}/compleasm/downloaded_lineages" --odb odb12.2

echo " checking BUSCOs for short read shotgun assembly ..."
compleasm run -a "${SG_ASSEMBLY}" -o "${BUSCO}/compleasm/shotgun" -l actinopterygii --odb odb12.2 -t "${THREADS}" -L "${BUSCO}/compleasm/downloaded_lineages"

echo " lineage Actinopterygii_odb12.2 successfully downloaded to ${BUSCO}/compleasm/downloaded_lineages"
echo " checking BUSCOs for aspe assembly ..."

compleasm run -a "${ASPE_ASSEMBLY}" -o "${BUSCO}/compleasm/aspe" -l actinopterygii --odb odb12.2 -t "${THREADS}" -L "${BUSCO}/compleasm/downloaded_lineages"

cp -fr "$BUSCO/compleasm/aspe" "$BUSCO/compleasm/shotgun" "$PROJ_RESULTS/genome/"