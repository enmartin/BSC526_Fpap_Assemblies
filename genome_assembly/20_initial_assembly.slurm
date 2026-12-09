#!/bin/bash
#SBATCH --job-name=proj_hifiasm
#SBATCH --time=15:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=80G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

# 1st attempt - OOM failure (64 G requested), would have been a timeout anyways
# (8 hrs requested, 7:40 hrs used)
# 2nd attempt - timeout failure (10 hrs requested), peak memory 66 G
# (96 G requested)
# 3rd attempt - python failure (no asm_stats.py in my lib directory). 23:55 hrs
# and 84 G requested, 11:22:30 hrs and 59 GB used. hopefully hifiasm will run
# fast now with BIN files created though.

set -euo pipefail

source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
bsc426-env 01
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

#creating a temporary directory for the jobs to run in

THREADS="${SLURM_CPUS_PER_TASK:-4}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
ASMDIR="$WORK/assembly"; mkdir -p "$ASMDIR"
cd "$ASMDIR"

# --- purge level------------------------------------------------
# this makes purge level easy to manipulate if needed. i am using 
# purge lvl 3 (most aggressive) because i am not triobinning or 
# doing a phased genome, but i can rerun with a different purge lvl
# if desired: 
# 	sbatch --export=ALL,PURGE_LEVEL=X ...
PURGE_LEVEL="${PURGE_LEVEL=3}"
OUT="${ASM}_l${PURGE_LEVEL}"

echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "hifiasm  : $(hifiasm --version 2>&1 | head -1)"
echo "threads  : $THREADS   purge level: -l${PURGE_LEVEL}"
echo "reads    : $HIFI_FQ"
echo "workdir  : $ASMDIR"
echo "-----------------------------------------------------------"

# --- initial assembly ------------------------------------------
hifiasm -o "$OUT" -t "$THREADS" "-l${PURGE_LEVEL}" "$HIFI_FQ" \
  2> "$ASMDIR/${OUT}.hifiasm.log"
tail -20 "$ASMDIR/${OUT}.hifiasm.log"

# --- GFA to FASTA ----------------------------------------------
# this part may need troubleshooting since purging creates
# <prefix>.bp.p_ctg.gfa
GFA=""
for cand in "${OUT}.p_ctg.gfa" "${OUT}.bp.p_ctg.gfa" "${OUT}.bp.hap1.p_ctg.gfa"; do
  [ -s "$cand" ] && { GFA="$cand"; break; }
done
[ -n "$GFA" ] || { echo "ERROR: no primary contig GFA found. Look at ${OUT}.hifiasm.log" >&2; exit 1; }
echo
echo "primary graph: $GFA"

awk '/^S/{print ">"$2; print $3}' "$GFA" > "${OUT}.p_ctg.fa"
samtools faidx "${OUT}.p_ctg.fa"

# Contig depth, straight out of the GFA. A contig at 3x the modal depth is a
# collapsed repeat; one at half is a haplotig that escaped. Both are worth a
# look before you scaffold.
awk '/^S/{d="NA"; for(i=4;i<=NF;i++) if($i ~ /^(rd|dp):i:/) {split($i,a,":"); d=a[3]}
        print $2"\t"length($3)"\t"d}' "$GFA" > "${OUT}.contig_depth.tsv"
		
# --- what did we get? -------------------------------------------------------
echo
echo "== contig statistics"
seqkit stats -a -T "${OUT}.p_ctg.fa" | tee "$ASMDIR/${OUT}.contig_stats.tsv"
echo
python3 "$BSC426_ME/project/scripts/lib/asm_stats.py" \
  --fasta "${OUT}.p_ctg.fa" --genome-size "$GENOME_SIZE_BP" \
  --label "contigs (hifiasm -l${PURGE_LEVEL})" \
  --tsv "$PROJ_RESULTS/assembly_progress.tsv" | tee "$ASMDIR/${OUT}.contig_report.txt"

# --- keep the small things --------------------------------------------------
mkdir -p "$PROJ_RESULTS/20_initial_assembly"
cp -f "$ASMDIR/${OUT}.contig_stats.tsv" "$ASMDIR/${OUT}.contig_report.txt" \
      "$ASMDIR/${OUT}.contig_depth.tsv" "$ASMDIR/${OUT}.hifiasm.log" "$PROJ_RESULTS/20_initial_assembly/"

echo "-----------------------------------------------------------"
echo "contigs  : $ASMDIR/${OUT}.p_ctg.fa"
echo "results  : $PROJ_RESULTS/initial_assembly"
echo "finished : $(date)"