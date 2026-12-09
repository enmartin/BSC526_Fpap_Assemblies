#!/usr/bin/env python3
"""
asm_stats.py — contiguity statistics for an assembly, printed the way you
would want to read them at 1 a.m.

    python3 asm_stats.py --fasta fpap_l3.p_ctg.fa --genome-size 709550000 \
                         --label "contigs"

Standard library only, so it runs in any of the course environments and in
none of them equally well.

Why not just `seqkit stats -a`? Because seqkit will not tell you how many
sequences carry a telomere, or plot the cumulative-length curve that makes
"is this chromosome-scale?" a one-second question instead of an argument.
"""

import argparse
import gzip
import sys
from pathlib import Path

TELOMERE = "TTAGGG"
TELOMERE_RC = "CCCTAA"


def read_fasta(path):
    """Yield (name, length, head, tail). Never holds a whole record in memory
    longer than it has to — an assembly FASTA can be larger than your laptop."""
    opener = gzip.open if str(path).endswith(".gz") else open
    name, chunks, total = None, [], 0
    head, tailbuf = "", ""
    with opener(path, "rt") as fh:
        for line in fh:
            if line.startswith(">"):
                if name is not None:
                    yield name, total, head, tailbuf[-2000:]
                name = line[1:].split()[0]
                total, head, tailbuf = 0, "", ""
            else:
                s = line.strip()
                total += len(s)
                if len(head) < 2000:
                    head += s.upper()
                tailbuf = (tailbuf + s.upper())[-4000:]
    if name is not None:
        yield name, total, head, tailbuf[-2000:]


def nx(lengths_desc, total, frac):
    """Nx: the length of the sequence at which the cumulative total first
    reaches `frac` of the assembly. N50 is Nx at 0.5."""
    target, run = total * frac, 0
    for i, L in enumerate(lengths_desc, start=1):
        run += L
        if run >= target:
            return L, i
    return 0, 0


def has_telomere(seq, motif, min_copies=3):
    return (motif * min_copies) in seq


def human(n):
    for unit, div in (("Gb", 1e9), ("Mb", 1e6), ("kb", 1e3)):
        if n >= div:
            return f"{n/div:.2f} {unit}"
    return f"{n} bp"


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fasta", required=True)
    ap.add_argument("--genome-size", type=int, default=0,
                    help="expected genome size in bp, for NG50 and % recovered")
    ap.add_argument("--label", default="assembly")
    ap.add_argument("--tsv", help="also append one machine-readable row here")
    args = ap.parse_args()

    path = Path(args.fasta)
    if not path.exists():
        sys.exit(f"no such file: {path}")

    records = list(read_fasta(path))
    if not records:
        sys.exit(f"{path} contains no sequences")

    lengths = sorted((L for _, L, _, _ in records), reverse=True)
    total = sum(lengths)
    n = len(lengths)

    n50, l50 = nx(lengths, total, 0.50)
    n90, l90 = nx(lengths, total, 0.90)
    ng50 = nx(lengths, args.genome_size, 0.50)[0] if args.genome_size else 0

    gaps = 0
    n_bases = 0
    telo_left = telo_right = telo_both = 0
    for name, L, head, tail in records:
        if has_telomere(head, TELOMERE) or has_telomere(head, TELOMERE_RC):
            telo_left += 1
            left = True
        else:
            left = False
        if has_telomere(tail, TELOMERE) or has_telomere(tail, TELOMERE_RC):
            telo_right += 1
            right = True
        else:
            right = False
        if left and right:
            telo_both += 1

    # N runs = gaps introduced by scaffolding. Contigs should have none.
    opener = gzip.open if str(path).endswith(".gz") else open
    with opener(path, "rt") as fh:
        in_gap = False
        for line in fh:
            if line.startswith(">"):
                in_gap = False
                continue
            for ch in line.strip().upper():
                if ch == "N":
                    n_bases += 1
                    if not in_gap:
                        gaps += 1
                        in_gap = True
                else:
                    in_gap = False

    w = 34
    print()
    print(f"  {args.label}")
    print(f"  {'-' * (len(args.label))}")
    print(f"  {'file':<{w}} {path.name}")
    print(f"  {'sequences':<{w}} {n:,}")
    print(f"  {'total length':<{w}} {total:,} bp  ({human(total)})")
    if args.genome_size:
        print(f"  {'expected genome size':<{w}} {args.genome_size:,} bp")
        print(f"  {'% of expected recovered':<{w}} {100*total/args.genome_size:.1f}%")
    print(f"  {'longest':<{w}} {lengths[0]:,} bp  ({human(lengths[0])})")
    print(f"  {'shortest':<{w}} {lengths[-1]:,} bp")
    print(f"  {'N50':<{w}} {n50:,} bp  ({human(n50)})")
    print(f"  {'L50 (sequences to reach 50%)':<{w}} {l50:,}")
    print(f"  {'N90':<{w}} {n90:,} bp")
    print(f"  {'L90':<{w}} {l90:,}")
    if args.genome_size:
        print(f"  {'NG50':<{w}} {ng50:,} bp  ({human(ng50)})")
    print(f"  {'gaps (runs of N)':<{w}} {gaps:,}")
    print(f"  {'N bases':<{w}} {n_bases:,}")
    print(f"  {'ends with telomere repeat':<{w}} {telo_left + telo_right:,}")
    print(f"  {'sequences telomere-to-telomere':<{w}} {telo_both:,}")

    # Cumulative-length curve, in text. The shape tells you more than N50 does:
    # a chromosome-scale assembly is a staircase with as many steps as the
    # organism has chromosomes, then a flat tail.
    print()
    print("  cumulative length by rank (each bar = 2% of the total)")
    run = 0
    for i, L in enumerate(lengths[:15], start=1):
        run += L
        bars = int(round(50 * run / total))
        print(f"    {i:>3}. {L:>12,} bp  {'#' * bars:<50} {100*run/total:5.1f}%")
    if n > 15:
        print(f"    ... {n-15:,} more sequences totalling {sum(lengths[15:]):,} bp")
    print()

    if args.tsv:
        # One row per LABEL, not one row per run. Re-running a step -- which
        # the assignment explicitly asks students to do in A5 -- used to append
        # a second identical row, and A2 asks them to build the trajectory
        # table straight out of this file. Replace in place, keeping pipeline
        # order; a genuinely different run gets a different --label and its own
        # row.
        header = ("label\tfile\tn_seqs\ttotal_bp\tlongest\tN50\tL50\tN90\t"
                  "NG50\tgaps\tN_bases\ttelomere_ends\tT2T_seqs\n")
        row = (f"{args.label}\t{path.name}\t{n}\t{total}\t{lengths[0]}\t"
               f"{n50}\t{l50}\t{n90}\t{ng50}\t{gaps}\t{n_bases}\t"
               f"{telo_left+telo_right}\t{telo_both}\n")

        rows = []
        if Path(args.tsv).exists():
            with open(args.tsv) as fh:
                rows = [L for L in fh if L.strip()]
            if rows and rows[0].startswith("label\t"):
                rows = rows[1:]

        replaced = False
        for i, L in enumerate(rows):
            if L.split("\t", 1)[0] == args.label:
                rows[i] = row
                replaced = True
                break
        if not replaced:
            rows.append(row)

        with open(args.tsv, "w") as fh:
            fh.write(header)
            fh.writelines(rows)


if __name__ == "__main__":
    main()
