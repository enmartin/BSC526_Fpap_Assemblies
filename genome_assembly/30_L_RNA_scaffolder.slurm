#!/bin/bash
#SBATCH --job-name=L_RNA_scaffolder
#SBATCH --time=12:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=80G
#SBATCH --output=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.out
#SBATCH --error=/home/aemartin11/BSC426_526_Fall2026/project/logs/%x_%j.err
# ---------------------------------------------------------------------------

set -euo pipefail



source /scratch/BSC426_526_Fall2026/etc/bsc426.sh
# shellcheck source=lib/project.conf
. "$BSC426_ME/project/scripts/lib/project.conf"

conda activate perl_5.22_bioperl_1.6

#creating a temporary directory for the jobs to run in
THREADS="${SLURM_CPUS_PER_TASK:-16}"
export TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
SCADIR="$WORK/scaffolding"; mkdir -p "$SCADIR"
cd "$SCADIR"

# Genome assembly step 30 - transcript-guided assembly
echo "job      : ${SLURM_JOB_ID:-interactive}   node: $(hostname -s)"
echo "started  : $(date)"
echo "env      : ${CONDA_PREFIX:-none}"
echo "threads  : $THREADS"
echo "reads    : $HIFI_FQ"
echo "initial assembly: $INIT_ASSEMBLY"
echo "transcriptome	: $TRANSCRIPTOME"
echo "workdir  : $SCADIR"
echo "-----------------------------------------------------------"

chmod -R u+rwx "${L_RNA_SCAFFOLDER}"

sh "${L_RNA_SCAFFOLDER}/L_RNA_scaffolder.sh" -d "${L_RNA_SCAFFOLDER}" -i \
"${PROJ_RESULTS}/genome/25_blat/IsoSeq_Fpap24_53_H.collapse.blat.psl" \
-j "${INIT_ASSEMBLY}" -o "${SCADIR}"

# rename the file to something recognizable

mv "L_RNA_scaffolder.fasta" "fpap_l3.p_ctg.scaffolded.fasta"

conda deactivate

# --- what did we get? -------------------------------------------------------
conda activate synteny_mapping
echo
echo "====== contig statistics======"
seqkit stats -a -T "fpap_l3.p_ctg.scaffolded.fasta" \
| tee "${SCADIR}/fpap_l3.p_ctg.scaffolded.seqkit_contig_stats.tsv"
echo
echo
python3 "$BSC426_ME/project/scripts/lib/asm_stats.py" \
  --fasta "fpap_l3.p_ctg.scaffolded.fasta" --genome-size "$GENOME_SIZE_BP" \
  --label "contigs (hifiasm -l3, L_RNA_scaffolder)" \
  --tsv "$PROJ_RESULTS/scaffold_progress.tsv" \
  | tee "$SCADIR/L_RNA_scaffolder.contig_report.txt"
echo
echo
assembly_stats fpap_l3.p_ctg.scaffolded.fasta \
| tee "$SCADIR/fpap_l3.p_ctg.scaffolded.assembly_stats.tsv"
conda deactivate
  
  # --- keep the small things --------------------------------------------------
mkdir -p "$PROJ_RESULTS/genome/30_L_RNA_scaffolder"
cp -f "$SCADIR/fpap_l3.p_ctg.scaffolded.fasta" "$SCADIR/L_RNA_scaffolder.contig_stats.tsv" \
"$SCADIR/L_RNA_scaffolder.contig_report.txt" "$SCADIR/L_RNA_scaffolder.contig_depth.tsv" \
"$SCADIR/fpap_l3.p_ctg.scaffolded.assembly_stats.tsv" "$PROJ_RESULTS/genome/30_L_RNA_scaffolder/"

echo "-----------------------------------------------------------"
echo "scaffolds  : $PROJ_RESULTS/genome/30_L_RNA_scaffolder/fpap_l3.p_ctg.scaffolded.fasta"
echo "results  : $PROJ_RESULTS/genome/30_L_RNA_scaffolder"
echo "finished : $(date)"