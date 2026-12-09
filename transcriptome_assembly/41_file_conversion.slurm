#!/bin/bash
#SBATCH --job-name=IsoSeq_BAM_file_conversion
#SBATCH --time=03:30:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=18G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# --------------------------------------------------------------------------
set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
bsc426-env 01
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
TQC="$WORK/tqc"; mkdir -p "$TQC"
cd "$TQC"

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "threads  : $THREADS"
echo "samtools  : $(samtools --version 2>&1 | head -1)"
echo "seqkit  : $(seqkit --version 2>&1 | head -1)"
echo "threads  : $THREADS"
echo "reads    : $MAPPED"
echo "workdir  : $TQC"
echo "-----------------------------------------------------------"

samtools fasta "$MAPPED" > "$MAPPED_FA"

echo "==transcriptome statistics=="
seqkit stats -a -T -j "$THREADS" "MAPPED_FA" | tee "$TQC/read_stats.tsv"

cp -f "$MAPPED_FA" "$TQC/read_stats.tsv" "$PROJ_RESULTS/transcriptome/40_transcript_pbmm2/"
echo "results  : $PROJ_RESULTS/transcriptome/40_transcript_pbmm2/"
echo "finished : $(date)"