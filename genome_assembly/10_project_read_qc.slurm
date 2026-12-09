#!/bin/bash
#SBATCH --job-name=10_project_read_qc
#SBATCH --time=03:30:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=18G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------
# Fpap Assembly Step 1.1 — look at the HiFi reads before assembly with hifiasm.
# Working with much larger dataset than module 1, so request significantly more 
# time and some more memory.
# ----------------------------------------------------------------------------

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
bsc426-env 01
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
QC="$WORK/qc"; mkdir -p "$QC" "$RESULTS"
cd "$QC"

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "threads  : $THREADS"
echo "-----------------------------------------------------------"

# --- 1. basic statistics ----------------------------------------------------
# -a gives you N50, L50, Q20/Q30 percentages and GC. Everything you need for
# the QC log lives in these two tables.
# QC for the IsoSeq data is a different step.
echo "== read statistics"
seqkit stats -a -T -j "$THREADS" "$HIFI_FQ" \
  | tee "$QC/read_stats.tsv"
  
# --- 2. coverage arithmetic -------------------------------------------------
echo
echo "== coverage"
awk -v g="$GENOME_SIZE_BP" -v hifi="$(basename "$HIFI_FQ")" '
  NR==1 {for(i=1;i<=NF;i++) c[$i]=i; next}
  {
    n = $(c["num_seqs"]); s = $(c["sum_len"]); f = $(c["file"])
    sub(/.*\//, "", f)
    printf "  %-40s %12d reads %15d bp %8.1fx\n", f, n, s, s/g
  }' "$QC/read_stats.tsv" | tee "$QC/coverage.txt"
echo "  (genome size assumed: $GENOME_SIZE_BP bp)"

# --- 3. HiFi read-length distribution ---------------------------------------
# HiFi length is set by the size-selection step in the library prep, so this
# histogram is a direct readout of how well that worked. A shoulder below
# ~5 kb usually means degraded DNA.
# Note: PacBio already gave us read-length distribution charts.
echo
echo "== HiFi read lengths"
seqkit fx2tab -nl -j "$THREADS" "$HIFI_FQ" | cut -f2 > "$QC/hifi_lengths.txt"
NanoPlot --fastq "$HIFI_FQ" -t "$THREADS" -o "$QC/nanoplot_hifi" \
         --title "HiFi ${TARGET_COVERAGE}x, F. papilliferus" \
         --N50 --loglength 2>&1 | tail -5 || \
  echo "  (NanoPlot failed; the seqkit table above still has what you need)"

# --- 4. SMRTbell adapter contamination --------------------------------------
# A few reads in every HiFi run still carry the SMRTbell adapter. hifiasm will
# happily assemble them into a small, high-coverage, nonsense contig. Counting
# them takes a minute; explaining that contig in week 6 takes an afternoon.
echo
echo "== SMRTbell adapter check (on a 370,000-read sample)"
SMRTBELL="ATCTCTCTCAACAACAACAACGGAGGAGGAGGAAAAGAGAGAGAT"
SAMPLE_N=3713214
seqkit head -n "$SAMPLE_N" "$HIFI_FQ" > "$TMPDIR/hifi_sample.fq"
adapter_hits=$(seqkit locate -j "$THREADS" -i -m 3 -p "$SMRTBELL" "$TMPDIR/hifi_sample.fq" \
                 | tail -n +2 | cut -f1 | sort -u | wc -l)
{
  printf "  sample size                       : %s reads\n" "$SAMPLE_N"
  printf "  reads containing an adapter match : %s\n" "$adapter_hits"
  awk -v h="$adapter_hits" -v n="$SAMPLE_N" 'BEGIN{printf "  rate                              : %.4f%%\n", 100*h/n}'
  echo "  (a handful is normal. Above ~0.1% means run HiFiAdapterFilt before"
  echo "   assembling, or expect a short high-coverage contig made of adapter.)"
} | tee "$QC/adapter_check.txt"
rm -f "$TMPDIR/hifi_sample.fq"

# --- 6. fastQC report -------------------------------------------------------
fastqc -t "$THREADS" -o "$PROJ_RESULTS/10_read_qc/" "$HIFI_FQ" 

# --- 6. keep the small outputs ----------------------------------------------
mkdir -p "$RESULTS/01_read_qc"
cp -f "$QC/read_stats.tsv" "$QC/coverage.txt" "$QC/adapter_check.txt" "$RESULTS/01_read_qc/"
cp -f "$QC/nanoplot_hifi/NanoPlot-report.html" "$RESULTS/01_read_qc/" 2>/dev/null || true
cp -f "$QC/*.html" "$RESULTS/01_read_qc/" 2>/dev/null || true

echo "-----------------------------------------------------------"
echo "results  : $RESULTS/01_read_qc"
echo "finished : $(date)"
echo
echo "Before you go on, write these four numbers into notes/qc_log.md:"
echo "  1. HiFi coverage         (from coverage.txt)"
echo "  2. HiFi read N50         (from read_stats.tsv)"
echo "  3. adapter-carrying reads (from adapter_check.txt)"