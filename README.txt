[ https://github.com/enmartin/BSC526_Fpap_Assemblies ]

================================================
Description of the scripts and file structure
================================================

The repository contains the scripts necessary for constructing the Fpap 24-49 genome (assemed from DNA HiFi long reads) and the Fpap 24-53 transcriptome (assembled from cDNA Iso-Seq long reads)

================================================
Folders
================================================

------------------------------------------------
lib
------------------------------------------------

# project.conf

Source file containing project variables, information about the dataset, and biological information about F. papilliferus

# asm_stats.py

Borrowed from BSC 526 Fall 2026 Module 1, for checking assembly stats (modified to use information about F. papilliferus instead of A. thaliana)

------------------------------------------------
environments
------------------------------------------------

Contains .yml records of the conda environments used.

------------------------------------------------
transcriptome_assembly
------------------------------------------------

Contains the scripts for creating the Fpap 24-53 transcriptome assembly.

# 00_isoseq_reads_file_conversion

Converts raw .bam file containing Iso-Seq reads to .fastq format so statistics can be checked

# 10_primers_demultiplex

Primer removal, demultiplexing, and 5'->3' orientation

# 20_refine

Removal of poly-A tails, rapid concatemer identification and removal

# 30_clustering

Group similar reads together to create consensus isoforms

# 40_transcript_pbmm2

Mapping to scaffolded Fpap 24-49 genome

# 41_file_conversion

Converts .bam file containing mapped transcripts to .fastq format so statistics can be checked

# 50_collapse_isoforms

Collapses redundant isoforms

------------------------------------------------
genome_assembly
------------------------------------------------
Contains the scripts for creating the Fpap 24-49 genome assembly.

# 00_HiFi_BAM_fq_conversion

Converts raw .bam file containing HiFi reads to .fastq format for QC and assembly

# 10_project_read_qc

Generates read statistics and QC plots

# 20_initial_assembly

Contig assembly with hifiasm

# 25_blat and 30_L_RNA_scaffolder

Maps transcriptome to contigs and attempts transcript-guided scaffolding (not used in final assembly)

# 40_chromosemble

Synteny-based scaffolding using A. spelaea reference genome

# 50_assembly_eval

Checks BUSCO completeness

# 55_merqury

Checks k-mer completeness and assembly QV score

# reference_asm_buscos

Checks BUSCO completeness for short-read Fpap-CLK1 shotgun assembly and the high quality Aspe reference genome

================================================
Folder uploaded 12-09-2026 by EN Martin
Last updated 12-09-2026 by EN Martin
================================================