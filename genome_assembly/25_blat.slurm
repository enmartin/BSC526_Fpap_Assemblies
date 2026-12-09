#!/bin/bash
#SBATCH --job-name=25_blat
#SBATCH --time=72:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=40G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------
# initially requested 3 hrs, went over time limit. not too memory heavy though.
# resubmitted asking for 12 hrs.
# timed out again. added -ooc=11.ooc parameter which is supposed to speed
# things up?
# can't get that parameter to work. asking for 24 hrs
# timed out again.
# figured out how to make -ooc flag work. using it now but still asking for 24 hrs.
# testing showed that 100 reads could be mapped in 00:01:57 (32 cpus) or 00:02:15 (16 cpus)
# so mapping the full transcriptome will take approx 39 hrs with 32 cpus or 45 hrs with 16 cpus.
# main has a time limit of 1 day, so we have to submit to long, which only has 16 cpus.

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate blat_26.0
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-16}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
BLDIR="$WORK/blat"; mkdir -p "$BLDIR"
cd "$BLDIR"
export L_RNA_SCAFFOLDER="${PROGRAMS}/L_RNA_scaffolder"

# Genome step 25 - producing a .psl file with BLAT
# Mapping our processed transcriptome to our initial genome assembly.

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "threads  : $THREADS"
echo "transcripts    : $ISOSEQ_RAW"
echo "transcriptome assembly    : $TRANSCRIPTOME"
echo "initial genome assembly: $INIT_ASSEMBLY"
echo "workdir  : $BLDIR"
echo "---------------------------------------------------------"
echo "============GENOME ASSEMBLY STEP 25: BLAT================"
echo "-----FIRST: make an overused tile file with makeOoc------"
# first we make an overused tile file

blat "$INIT_ASSEMBLY" /dev/null /dev/null \
-makeOoc="${BLDIR}/fpap_l3.p_ctg.fa.11.ooc" -repMatch=1024

echo "-----overused tile file = fpap_l3.p_ctg.fa.11.ooc-----"
echo "-----SECOND: map the transcriptome to the genome------"

# then we use that to help speed up the mapping

blat "$INIT_ASSEMBLY" "$TRANSCRIPTOME" -ooc="${BLDIR}/fpap_l3.p_ctg.fa.11.ooc" \
-fine -q=rna -noHead IsoSeq_Fpap24_53_H.collapse.blat.psl

# --- keep the results --------------------------------------------------
mkdir -p "$PROJ_RESULTS/genome/25_blat"
cp -fr . "$PROJ_RESULTS/genome/25_blat"
rm -r "$BLDIR"
echo "-----------------------------------------------------------"
echo "results : $PROJ_RESULTS/genome/25_blat"
echo ".psl file: $PROJ_RESULTS/genome/25_blat/IsoSeq_Fpap24_53_H.collapse.blat.psl"
echo "finished : $(date)"
echo "-----------------------------------------------------------"