#!/usr/bin/env bash
# Build reports/IBYR_outcome_report.pdf from reports/outcome_report.md with
# pandoc and pdflatex, in the arXiv preprint style of reports/latex/arxiv.tex.
# Run from the repository root. PDFs are gitignored; the Markdown is the source.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=reports/outcome_report.md
out=reports/IBYR_outcome_report.pdf
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Drop the template's H1 (the title comes from the metadata below); turn the
# template's check boxes into LaTeX symbols that pdflatex can typeset; set
# negative numbers with a true minus sign (U+2212, declared in arxiv.tex) and " x " (multiplication in the
# Markdown) as a times sign. Versions, dates and e-notation ("1.1-38",
# "2026-11-02", "1.1e-05") are not preceded by a space or bracket, so they are
# left alone.
sed -E -e '1{/^# /d}' -e 's/☒/$\\boxtimes$/g' -e 's/☐/$\\square$/g' \
  -e 's/(^|[ (\[])-([0-9.])/\1−\2/g' -e 's/ x / $\\times$ /g' "$src" > "$work/report.md"

pandoc "$work/report.md" \
  --from markdown-auto_identifiers --to latex \
  --template reports/latex/arxiv.tex \
  --shift-heading-level-by=-1 \
  --metadata title="Robustness Study IBYR: Outcome Report" \
  --metadata subtitle="Prati (2023), Table 1: anti-democratic attitudes × level of democracy, life satisfaction" \
  --metadata author="Aleksandar Tomašević" \
  --metadata affiliation="University of Belgrade, Institute of Physics Belgrade" \
  --metadata date="25 November 2026 (section 4 revised 1 December 2026)" \
  --metadata runninghead="COS RP:HB robustness study IBYR, outcome report" \
  --output "$work/report.tex"

latexmk -pdf -interaction=nonstopmode -halt-on-error -quiet -outdir="$work" "$work/report.tex" >/dev/null
cp "$work/report.pdf" "$out"
echo "Wrote $out"
