#!/bin/bash
#SBATCH --job-name=50_collapse_isoforms_denovo
#SBATCH --time=12:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=80G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

# requested 12 hrs, 80 G

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate isoseq_4.3.0
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
COLDIR="$WORK/collapse_isoforms"; mkdir -p "$COLDIR"
cd "$COLDIR"

# Transcriptome step 50 - collapse redundant isoforms

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "isoseq  : $(isoseq --version 2>&1 | head -1)"
echo "threads  : $THREADS"
echo "reads    : $ISOSEQ_RAW"
echo "mapped reads    : $MAPPED"
echo "workdir  : $COLDIR"
echo "-----------------------------------------------------------"

isoseq collapse "$MAPPED" IsoSeq_Fpap24_53_H.collapse.gff

# --- keep the results --------------------------------------------------
mkdir -p "$PROJ_RESULTS/transcriptome/50_collapse"
cp -fr . "$PROJ_RESULTS/transcriptome/50_collapse"
rm -r "$COLDIR"
echo "-----------------------------------------------------------"
echo "results  : $PROJ_RESULTS/transcriptome/50_collapse"
echo "finished : $(date)"