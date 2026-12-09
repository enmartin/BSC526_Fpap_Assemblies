#!/bin/bash
#SBATCH --job-name=refine
#SBATCH --time=00:30:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=1G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate isoseq_4.3.0
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

export PREFIX="IsoSeq_Fpap24_53_H.fl"
export PRIMER_SUF="IsoSeq_5p--IsoSeq_3p"
export IN_DIR="$PROJ_RESULTS/transcriptome/10_primers_demultiplex"
THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
RFDIR="$WORK/refine"; mkdir -p "$RFDIR"
cd "$RFDIR"

# Transcriptome step 20 - refinement of full-length non-chimeric reads.
# In this step we trim poly-A tails and do rapid concatemer identification and removal

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "isoseq  : $(isoseq --version 2>&1 | head -1)"
echo "threads  : $THREADS"
echo "reads    : ${IN_DIR}/${PREFIX}.${PRIMER_SUF}.bam"
echo "workdir  : $RFDIR"
echo "-----------------------------------------------------------"

# ---- refinement -----------------------------------------------
# i arbitrarily picked min polyA length = 12 because that's what the starling paper did,
# and i couldn't find out whether my samples were supposed to have a certain number of
# A's in the tail lol. the min polyA length would be 20 if i didn't change it

isoseq refine "$IN_DIR/${PREFIX}.${PRIMER_SUF}.bam" "$PRIMERS" \
IsoSeq_Fpap24_53_H.flnc.bam --require-polya --min-polya-length 12


# --- keep the results --------------------------------------------------
mkdir -p "$PROJ_RESULTS/transcriptome/20_refinement"
cp -f "IsoSeq_Fpap24_53_H.flnc.bam" "$PROJ_RESULTS/transcriptome/20_refinement"
rm -r "$RFDIR"
echo "-----------------------------------------------------------"
echo "results  : $PROJ_RESULTS/transcriptome/20_refinement"
echo "finished : $(date)"