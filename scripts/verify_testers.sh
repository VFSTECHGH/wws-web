#!/usr/bin/env bash
# Guard anti-regresion de la pagina /testers/ (wws.cl).
# Verifica (a) la pagina live tenga las 11 apps cerradas y los textos/marcas esperados,
# y (b) el commit last-good siga en la historia de origin/main.
set -euo pipefail

REPO="${REPO:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
LAST_GOOD="db7974a"
URL="${TESTERS_URL:-https://wws.cl/testers/}"
EXPECTED_PKGS=(
  com.wws.a4000flashcard
  com.wws.a3500flashcard
  com.wws.a3000flashcard
  com.wws.a2500flashcard
  com.wws.a2000flashcard
  com.wws.a1500flashcard
  com.wws.a1000flashcard
  com.wws.brainignitepro
  com.wws.kollella
  com.wws.a500flashcard
  com.wws.wildcalmchile
)

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

fail() { echo "GUARD=FAIL: $*" >&2; exit 1; }

http="$(curl -sS -o "$TMP" -w '%{http_code}' "$URL")"
[ "$http" = "200" ] || fail "HTTP $http en $URL"

cards="$(grep -oE 'https://play\.google\.com/apps/testing/[a-z0-9.]+' "$TMP" | sort -u | wc -l | tr -d ' ')"
[ "$cards" = "11" ] || fail "se esperaban 11 tarjetas, hay $cards"

for pkg in "${EXPECTED_PKGS[@]}"; do
  grep -q "https://play\.google\.com/apps/testing/${pkg}\"" "$TMP" || fail "falta tarjeta/opt-in de $pkg"
done

grep -q 'Tus 11 apps' "$TMP" || fail "falta heading 'Tus 11 apps'"
grep -q 'tester de 11 apps' "$TMP" || fail "falta hero 'tester de 11 apps'"
[ "$(grep -o 'Invitación tras UMP' "$TMP" | wc -l | tr -d ' ')" -ge 2 ] || fail "faltan las 2 marcas 'Invitación tras UMP' (500 y WildCalm)"
if grep -q 'Tus 8 apps\|Tus 10 apps' "$TMP"; then fail "quedaron textos viejos (Tus 8/10 apps)"; fi

git -C "$REPO" fetch origin --quiet
git -C "$REPO" merge-base --is-ancestor "$LAST_GOOD" origin/main || fail "el commit last-good $LAST_GOOD no es ancestro de origin/main (regresion o push desde clon divergente)"

echo "GUARD=PASS testers=11 apps last_good=$LAST_GOOD en origin/main"
