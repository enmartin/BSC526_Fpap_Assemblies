#!/bin/bash
#SBATCH --job-name=primer_demultiplex
#SBATCH --time=00:30:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=1G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

# initially asked for: 15 hr, 80G (if i had to do ccs calling, that would have taken
# upwards of 8 hrs, so I was expecting this step to be long too...)
# run 1 used: 5 min, 116 MB
# failed due to syntax error, but the actual lima step went thru
# run 2: asked for way less resources (30 min, 1 G); failed due to another
# syntax error. used 7 min, 180 MB. fixed syntax error and resubmitted with
# the same requested resources.

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate isoseq_4.3.0
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
DMDIR="$WORK/demultiplexing"; mkdir -p "$DMDIR"
cd "$DMDIR"

# Transcriptome step 10 - Primer Removal and Demultiplexing
# Turns out we already had HiFi reads (post-ccs), so this is the new first step.

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "isoseq  : $(isoseq --version 2>&1 | head -1)"
echo "lima  : $(lima --version 2>&1 | head -1)"
echo "threads  : $THREADS"
echo "reads    : $ISOSEQ_RAW"
echo "workdir  : $DMDIR"
echo "-----------------------------------------------------------"

lima "$ISOSEQ_RAW" "$PRIMERS" IsoSeq_Fpap24_53_H.fl.bam --isoseq --peek-guess
export DEMULTIPLEXED="$DMDIR/IsoSeq_Fpap24_53_H.fl.IsoSeq_5p--IsoSeq_3p.bam"

# --- keep the results --------------------------------------------------
mkdir -p "$PROJ_RESULTS/transcriptome/10_primers_demultiplex"
cp -f "$DEMULTIPLEXED" "IsoSeq_Fpap24_53_H.fl.lima.summary" "IsoSeq_Fpap24_53_H.fl.lima.report" \
"IsoSeq_Fpap24_53_H.fl.IsoSeq_5p--IsoSeq_3p.consensusreadset.xml" \ "IsoSeq_Fpap24_53_H.fl.consensusreadset.xml" \
"IsoSeq_Fpap24_53_H.fl.json" "$PROJ_RESULTS/transcriptome/10_primers_demultiplex/"
rm -r "$DMDIR"
echo "-----------------------------------------------------------"
echo "results  : $PROJ_RESULTS/transcriptome/10_primers_demultiplex"
echo "finished : $(date)"