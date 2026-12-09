#!/bin/bash
#SBATCH --job-name=50_assembly_eval
#SBATCH --time=23:59:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=84G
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

AQC="$WORK/assembly_qc"; mkdir -p "$AQC"
cd "$AQC"

export ASSEMBLY="${PROJ_RESULTS}/genome/40_chromosemble/fpap_l3.p_ctg.superscaffolds.fasta"
export SG_ASSEMBLY="${PROJ_DATA}/Fpap_CLK1_2025Assembly/ncbi_dataset/data/GCA_025399855.1/GCA_025399855.1_ASM2539985v1_genomic.fna"
export PREFIX="fpap_l3.p_ctg.superscaffolds"

SUMMARY="${AQC}/qc_summary.txt"
: > "$SUMMARY"
note() { printf '%s\n' "$*" | tee -a "$SUMMARY"; }

note "Fpap  assembly QC"
note "assembly : $ASSEMBLY"
note "date     : $(date)"
note ""

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "assessing: $ASSEMBLY"
echo "threads  : $THREADS"
echo "workdir	: $AQC"
echo "-----------------------------------------------------------"

# ===========================================================================
# 1. COMPLETENESS — conserved single-copy genes
# ===========================================================================
echo
echo "=== 1. gene-space completeness ==="
echo "BUSCO lineage = Actinopterygii_odb12.2"

mkdir -p "$AQC/compleasm"
mkdir -p "$AQC/compleasm/downloaded_lineages"
mkdir -p "$AQC/compleasm/assembly"
mkdir -p "$AQC/compleasm/shotgun"

compleasm download actinopterygii -L "${AQC}/compleasm/downloaded_lineages" --odb odb12.2

echo " lineage Actinopterygii_odb12.2 successfully downloaded to ${AQC}/compleasm/downloaded_lineages"
echo " checking BUSCOs for long read scaffolded assembly ..."

compleasm run -a "${ASSEMBLY}" -o "${AQC}/compleasm/assembly" \
-l actinopterygii --odb odb12.2 -t "${THREADS}" -L "${AQC}/compleasm/downloaded_lineages"

if [ -f "$AQC/compleasm/assembly/summary.txt" ]; then
    LINEAGE="$(sed -n 's/^## lineage:[[:space:]]*//p' \
                  "$AQC/compleasm/assembly/summary.txt" | head -1)"
    note "-- completeness (compleasm, ${LINEAGE:-$BUSCO_LINEAGE}) --"
    tee -a "$SUMMARY" < "$AQC/compleasm/assembly/summary.txt"
	echo " BUSCOs for long read scaffolded assembly complete"
    note ""
	else
  note "-- completeness: SKIPPED, compleasm not on path --"
  fi

echo " checking BUSCOs for short read shotgun assembly ..."
compleasm run -a "${SG_ASSEMBLY}" -o "${AQC}/compleasm/shotgun" \
-l actinopterygii --odb 12.2 -t "${THREADS}" -L "${AQC}/compleasm/lineages"

if [ -f "$AQC/compleasm/shotgun/summary.txt" ]; then
    LINEAGE="$(sed -n 's/^## lineage:[[:space:]]*//p' \
                  "$AQC/compleasm/shotgun/summary.txt" | head -1)"
    note "-- completeness (compleasm, ${LINEAGE:-$BUSCO_LINEAGE}) --"
    tee -a "$SUMMARY" < "$AQC/compleasm/shotgun/summary.txt"
	echo " BUSCOs for short read shotgun assembly complete"
    note ""
	else
  note "-- completeness: SKIPPED, compleasm not on path --"
  fi


# --- keep -------------------------------------------------------------------
mkdir -p "$PROJ_RESULTS/50_assembly_eval"
cp -f "$SUMMARY" "$PROJ_RESULTS/50_assembly_eval/" 2>/dev/null || true
cp -f "$AQC/compleasm/assembly/summary.txt" "$PROJ_RESULTS/50_assembly_eval/Fpap_24_49_compleasm_summary.txt"

echo "-----------------------------------------------------------"
echo "results : $PROJ_RESULTS/50_assembly_eval"
echo "finished : $(date)"
echo