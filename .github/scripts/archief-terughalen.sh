#!/usr/bin/env bash
set -euo pipefail

# Archief terughalen (eenmalig, 1 dec 2026, Vibe Work; akkoord Marlijn in de chat).
# V2: git-identiteit ingesteld voor de commit (runner heeft geen standaardidentiteit).
# Haalt alles wat in DEZE repo (eetboek-dev) gemaakt is (v62/v63, 15-16 nov 2026)
# terug UIT DE GIT-HISTORIE en zet het complete archief op de eigen branch "archief":
#   echt/  = de echte gebruikers-app (io, Gebruikers-branch)
#   werk/  = de werk-app (Test-branch)
# Indeling: weekmapje/dagmapje met daarin de complete eindstand van die dag
# (laatste commit van die dag, Amsterdamse tijd), net als bij app-backup.

export TZ=Europe/Amsterdam

REPO="$GITHUB_WORKSPACE"
UIT="$RUNNER_TEMP/archief-uit"
rm -rf "$UIT"
mkdir -p "$UIT/echt" "$UIT/werk"

haal_dagstand() {
  naam="$1"; branch="$2"; week="$3"; dag="$4"; tot="$5"
  sha=$(git rev-list -1 --before="$tot" "origin/$branch")
  if [ -z "$sha" ]; then echo "FOUT: geen commit op $branch voor $tot"; exit 1; fi
  lokaal=$(git log -1 --date=iso-local --format=%ad "$sha")
  echo "$naam $week/$dag <- commit $sha ($lokaal)"
  doel="$UIT/$naam/$week/$dag"
  mkdir -p "$doel"
  git archive "$sha" | tar -x -C "$doel"
  echo "$week/$dag: commit $sha ($lokaal)" >> "$UIT/$naam/commits.txt"
}

# 15 nov 2026 = zondag = week 46; 16 nov 2026 = maandag = week 47 (Amsterdamse tijd)
haal_dagstand echt Gebruikers week46 15-11 "2026-11-16 00:00 +0100"
haal_dagstand echt Gebruikers week47 16-11 "2026-11-17 00:00 +0100"
haal_dagstand werk Test       week46 15-11 "2026-11-16 00:00 +0100"
haal_dagstand werk Test       week47 16-11 "2026-11-17 00:00 +0100"

cat > "$UIT/README.md" << 'EOF'
# Archief eetboek-dev

Teruggehaald op 1 december 2026, met akkoord van Marlijn, via de eenmalige bot-workflow "Archief terughalen (eenmalig)".

Alles wat in deze repo is gemaakt aan de gebruikers-app, teruggehaald uit de git-historie. De oude versies stonden niet meer in de mappen zelf; per dag is de laatste commit van die dag (Amsterdamse tijd) opgezocht en compleet uitgepakt.

Indeling, net als bij app-backup: eerst de week (week46/week47), daaronder de dag (15-11/16-11), daarin de complete eindstand van die dag.

- echt/ = de echte gebruikers-app (de io, Gebruikers-branch). Week 46 = 15 nov (eindstand ~23u57), week 47 = 16 nov (laatste stand 07u56, v63 Mijn eetmomenten).
- werk/ = de werk-app (Test-branch, incl. app-test-work, gebruikers/ en versies/). Week 47 = 16 nov (laatste stand 07u57).
- commits.txt per mapje: de commit-sha's en tijdstippen van elke teruggehaalde dagstand.

Dit mapje is archief: niets lives, niets hoeft onderhouden te worden.
EOF

cd "$REPO"
git config user.name "kliktest-bot"
git config user.email "actions@github.com"
git switch --orphan archief
git rm -rf --quiet . 2>/dev/null || true
cp -a "$UIT"/. .
git add -A
git commit -m "Archief eetboek-dev: alles teruggehaald uit de git-historie (echt + werk, week46/47, 15-16 nov 2026) [ci skip]"
git push -f origin archief
echo "KLAAR: archief staat op branch archief"
