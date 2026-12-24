#!/bin/bash
# Holt die Zwischenstände der Aufnahmen von GitHub und zeigt das Ende der Protokolle: roh_holen.sh <Ordner> [Zeilen]
cd "$1" || exit 1
git fetch -q --prune https://github.com/Wiztyps/Restzeit '+refs/heads/roh*:refs/roh/*' || exit 1
for R in $(git for-each-ref --format='%(refname:short)' refs/roh); do
  echo "##### $R: $(git log -1 --format='%s' "$R") ($(git ls-tree -r --name-only "$R" | grep -c png) Bilder)"
  git show "$R:protokoll.txt" 2>/dev/null | tail -"${2:-12}" | cut -c1-600
done
