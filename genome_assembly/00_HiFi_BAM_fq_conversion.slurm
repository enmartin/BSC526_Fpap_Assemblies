#!/bin/bash
#SBATCH --job-name=HiFi_BAM_fq_conversion
#SBATCH --time=08:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=64G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------
set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
bsc426-env 01
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

samtools fastq "$HIFI_RAW" > "$HIFI_FQ"