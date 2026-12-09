#!/bin/bash
#SBATCH --job-name=clustering
#SBATCH --time=3:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=80G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

# isoseq docs recommend you ask for as many cores as possible, so that's what
# i'm doing on the first attempt (32).
# WOW okay the job got OOM killed near instantly, so increasing request
# from 30 G to 80 G and trying again.
# job finished with dumb syntax error. dropping time request from 12 hrs
# to 3 hrs, keeping mem and cores.
set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate isoseq_4.3.0
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
CLDIR="$WORK/clustering"; mkdir -p "$CLDIR"
cd "$CLDIR"

# Transcriptome step 30 - Clustering
# Group similar reads together to create consensus isoforms.

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "isoseq  : $(isoseq --version 2>&1 | head -1)"
echo "threads  : $THREADS"
echo "reads    : $ISOSEQ_RAW"
echo "workdir  : $CLDIR"
echo "-----------------------------------------------------------"

isoseq cluster "$PROJ_RESULTS/transcriptome/20_refinement/IsoSeq_Fpap24_53_H.flnc.bam" \
"IsoSeq_Fpap24_53_H.clustered.bam"

# --- keep the results --------------------------------------------------
mkdir -p "$PROJ_RESULTS/transcriptome/30_clustering"
cp -f "IsoSeq_Fpap24_53_H.clustered.bam" "$PROJ_RESULTS/transcriptome/30_clustering/"
rm -r "$CLDIR"
echo "-----------------------------------------------------------"
echo "results  : $PROJ_RESULTS/transcriptome/30_clustering"
echo "finished : $(date)"