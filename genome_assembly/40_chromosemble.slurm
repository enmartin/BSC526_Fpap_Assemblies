#!/bin/bash
#SBATCH --job-name=40_chromosemble
#SBATCH --time=03:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=50G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate synteny_mapping
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"
export SATSUMA2_PATH=/scratch/aemartin11/BSC426_526_Fall2026/.conda/envs/synteny_mapping/bin

#creating a temporary directory for the jobs to run in
THREADS="${SLURM_CPUS_PER_TASK:-16}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
SYNDIR="$WORK/synteny"; mkdir -p "$SYNDIR"
cd "$SYNDIR"

# Genome assembly step 40 - synteny-aware scaffolding
# This job does the synteny mapping for the new assembly.
# The job for step 45 will do the same thing for the 
# 2025 shotgun assembly.

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "threads  : $THREADS"
echo "assembly: $INIT_ASSEMBLY"
echo "reference aspe genome	: $ASPE_ASSEMBLY"
echo "workdir  : $SYNDIR"
echo "-----------------------------------------------------------"

Chromosemble -t "$ASPE_ASSEMBLY" -q "$INIT_ASSEMBLY" -o "$SYNDIR"

#rename to something recognizable

mv superscaffolds.fasta fpap_l3.p_ctg.superscaffolds.fasta

export SUPERSCAFFOLDS="${SYNDIR}/fpap_l3.p_ctg.superscaffolds.fasta"

# --- what did we get? -------------------------------------------------------
echo
echo "== superscaffold contig statistics"
seqkit stats -a -T "$SUPERSCAFFOLDS" \
| tee "${SYNDIR}/fpap_l3.p_ctg.superscaffolds.fasta.contig_stats.tsv"
echo
python3 "$BSC426_ME/project/scripts/lib/asm_stats.py" \
  --fasta "${SUPERSCAFFOLDS}" --genome-size "$GENOME_SIZE_BP" \
  --label "contigs (Fpap Long Read Assembly)" \
  --tsv "$PROJ_RESULTS/fpap_l3.superscaffold_progress.tsv" \
  | tee "$SYNDIR/fpap_l3.p_ctg.superscaffolds.fasta.contig_report.txt"
 
# --- keep the small things --------------------------------------------------
mkdir -p "$PROJ_RESULTS/genome/40_chromosemble"
cp -fr . "$PROJ_RESULTS/genome/40_chromosemble/"

echo "-----------------------------------------------------------"
echo "superscaffolds  : $PROJ_RESULTS/genome/40_chromosemble/fpap_l3.p_ctg.superscaffolds.fasta"
echo "results  : $PROJ_RESULTS/genome/40_chromosemble"
echo "finished : $(date)"