#!/bin/bash
#SBATCH --job-name=55_merqury
#SBATCH --time=05:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=32
#SBATCH --mem=84G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------
#i need to be able to check on multiple tasks and failure points at once, so the job is getting split.

set -uo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
conda activate assembly_eval
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-32}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"

AQC="$WORK/assembly_qc"
MQV="$WORK/merqury_qv"; mkdir -p "$MQV"
cd "$MQV"

export ASSEMBLY="${PROJ_RESULTS}/genome/40_chromosemble/fpap_l3.p_ctg.superscaffolds.fasta"
export SG_ASSEMBLY="${PROJ_DATA}/Fpap_CLK1_2025Assembly/ncbi_dataset/data/GCA_025399855.1/GCA_025399855.1_ASM2539985v1_genomic.fna"
export PREFIX="fpap_l3.p_ctg.superscaffolds"

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "assessing: $ASSEMBLY"
echo "threads  : $THREADS"
echo "workdir	: $MQV"
echo "-----------------------------------------------------------"

SUMMARY="$MQV/qv_summary.txt"
: > "$SUMMARY"
note() { printf '%s\n' "$*" | tee -a "$SUMMARY"; }
note "date     : $(date)"
note ""

# ===========================================================================
# 2. CORRECTNESS — consensus quality from the reads themselves
# ===========================================================================
# Merqury counts k-mers in your HiFi reads and in your assembly and compares
# the two sets. A k-mer in the assembly that appears in no read is, almost
# always, an error the assembler introduced. Turn the rate of those into a
# Phred score and you get QV: reference-free, and honest.
#
# QV 40 = one error in 10,000 bases. A good HiFi assembly lands above 50.

echo "=== 2. consensus quality (merqury) ==="

export MERYL_MEM=64

echo "meryl memory budget: ${MERYL_MEM} G"
if [ -f "$AQC/assembly_qc/hifi.meryl" ]; then
cp -fr "$AQC/assembly_qc/hifi.meryl" "$MQV/hifi.meryl"
echo "k-mers from HiFi reads already counted"
else meryl count k="${MERYL_K}" threads="${THREADS}" memory="$MERYL_MEM" \
output "$MQV/hifi.meryl" "$HIFI_FQ"
echo "k-mers from HiFi reads counted anew"
fi


echo "checking correctness for the scaffolded assembly..."
merqury.sh "$MQV/hifi.meryl" "$ASSEMBLY" "${PREFIX}_merqury"

if [ -f "$MQV/${PREFIX}_merqury.qv" ]; then
note "-- consensus quality (merqury) --"
    # merqury writes: assembly, assembly-only k-mers, total k-mers, QV, error rate
    note "$(awk '{printf "  %-28s QV %s   error rate %s\n", $1, $4, $5}' "$MQV/${PREFIX}_merqury.qv")"
    [ -f "$MQV/${PREFIX}_merqury.completeness.stats" ] && \
      note "$(awk '{printf "  k-mer completeness %-14s %s%%\n", $1, $5}' "$MQV/${PREFIX}_merqury.completeness.stats")"
    note ""
	echo "stats checked for scaffolded assembly"
  fi
else
  note "-- consensus quality: SKIPPED, meryl/merqury not on PATH --"
fi

echo "checking correctness for the contigs..."
merqury.sh "$MQV/hifi.meryl" "$INIT_ASSEMBLY" "${PREFIX}_contigs_merqury"

if [ -f "$MQV/${PREFIX}_contigs_merqury.qv" ]; then
note "-- consensus quality (merqury) --"
    # merqury writes: assembly, assembly-only k-mers, total k-mers, QV, error rate
    note "$(awk '{printf "  %-28s QV %s   error rate %s\n", $1, $4, $5}' "$MQV/${PREFIX}_contigs_merqury.qv")"
    [ -f "$MQV/${PREFIX}_contigs_merqury.completeness.stats" ] && \
      note "$(awk '{printf "  k-mer completeness %-14s %s%%\n", $1, $5}' "$MQV/${PREFIX}_contigs_merqury.completeness.stats")"
    note ""
	echo "stats checked for contigs"
  fi
else
  note "-- consensus quality: SKIPPED, meryl/merqury not on PATH --"
fi

cp -f "$MQV/qv_summary.txt" "${PROJ_RESULTS}/genome/50_assembly_eval/"

echo "-----------------------------------------------------------"
echo "results  : $PROJ_RESULTS/50_assembly_eval/qv_summary.txt"
echo "finished : $(date)"
echo