#!/bin/zsh
# Collecte quotidienne depuis le Mac (IP résidentielle : SeLoger/Logic-Immo et PAP passent).
# Lancé par launchd : ~/Library/LaunchAgents/com.thomaslefevre.appart-scrape.plist
set -u
cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/bin:/usr/bin:/bin"
echo "=== $(date '+%F %T') ==="
[ -x .venv/bin/python ] || { /opt/homebrew/bin/python3 -m venv .venv && .venv/bin/pip install -q -r requirements.txt; }
# Un envoi refusé ne doit pas bloquer les suivants : on oublie l'enregistrement local s'il ne contient que des annonces.
annuler() {
  if [ -z "$(git diff --name-only origin/main HEAD -- . ':!data')" ]; then
    git reset -q --soft origin/main && git reset -q -- data && git checkout -q -- data
  fi
}
git fetch -q
[ "$(git rev-list --count origin/main..HEAD)" = 0 ] || annuler
git pull -q --rebase -X theirs || git rebase --abort
.venv/bin/python scripts/scrape.py
# Annonces que le garde-fou bloquerait : retirées de l'envoi, le reste part. Filtre en échec : rien ne part.
if ! "$HOME/.t3/bin/t3-filtre-annonces" data; then git checkout -q -- data; echo "Pas d'envoi cette fois"; exit 1; fi
git add data/
if ! git diff --cached --quiet; then
  git commit -q -m "data: annonces du $(date '+%Y-%m-%d %H:%M') (Mac)"
  git push -q || { git pull -q --rebase -X ours && git push -q; } || { annuler; echo "Envoi refusé : enregistrement annulé, nouvel essai au prochain passage"; exit 1; }
fi
echo "OK"
