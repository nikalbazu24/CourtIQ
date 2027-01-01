#!/usr/bin/env bash
# Deja los registros y capturas de la revision en una rama aparte.
set -e
d=$(mktemp -d); cp -r salida/. "$d"/; cd "$d"
git init -q; git checkout -q -b "$1"; git add -A
git -c user.name=courtiq-ci -c user.email=ci@users.noreply.github.com commit -q -m "Salida de $GITHUB_SHA"
git push -q -f "https://x-access-token:${GITHUB_TOKEN:-$TOKEN}@github.com/$GITHUB_REPOSITORY" "$1"
