#!/bin/bash
#SBATCH --job-name=isoseq_reads_file_conversion
#SBATCH --time=01:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=1G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------
set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
bsc426-env 01
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

THREADS="${SLURM_CPUS_PER_TASK:-4}"

samtools fastq "$ISOSEQ_RAW" > "$ISOSEQ_FQ"

seqkit stats -a -T -j "${THREADS}" "$ISOSEQ_FQ" > "${PROJ_RESULTS}/transcriptome/isoseq_reads_stats.tsv"

echo "-----------------------------------------------------------"
echo "reads bam	: $ISOSEQ_RAW"
echo "reads fastq  : $ISOSEQ_FQ"
echo "finished : $(date)"