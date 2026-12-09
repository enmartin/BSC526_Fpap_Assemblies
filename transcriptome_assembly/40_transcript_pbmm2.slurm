#!/bin/bash
#SBATCH --job-name=40_transcript_pbmm2_denovo
#SBATCH --time=01:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=30G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

# requested 12 hrs, 80 G, 32 cpus, took 1 min, 14 G

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate isoseq_4.3.0
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
PBDIR="$WORK/clustering"; mkdir -p "$PBDIR"
cd "$PBDIR"

# Transcriptome step 40 - aligning reads to the initial assembly

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "isoseq  : $(isoseq --version 2>&1 | head -1)"
echo "pbmm2  : $(pbmm2 --version 2>&1 | head -1)"
echo "threads  : $THREADS"
echo "reads    : $ISOSEQ_RAW"
echo "contigs    : $INIT_ASSEMBLY"
echo "workdir  : $PBDIR"
echo "-----------------------------------------------------------"

ASSEMBLY="${PROJ_RESULTS}/genome/40_chromosemble/fpap_l3.p_ctg.superscaffolds.fasta"
pbmm2 align --preset ISOSEQ --sort "$PROJ_RESULTS/transcriptome/30_clustering/IsoSeq_Fpap24_53_H.clustered.bam" \
"$ASSEMBLY" "IsoSeq_Fpap24_53_H.mapped.bam"

# --- keep the results --------------------------------------------------
mkdir -p "$PROJ_RESULTS/transcriptome/40_transcript_pbmm2"
cp -f "IsoSeq_Fpap24_53_H.mapped.bam" "$PROJ_RESULTS/transcriptome/40_transcript_pbmm2/"
rm -r "$PBDIR"
echo "-----------------------------------------------------------"
echo "results  : $PROJ_RESULTS/transcriptome/40_transcript_pbmm2"
echo "finished : $(date)"