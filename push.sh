#!/usr/bin/env bash
set -euo pipefail

# Пуш текущей ветки в remote (при первом push — с -u)
if (($# > 0)); then
  git push "$@"
elif git rev-parse --abbrev-ref '@{upstream}' >/dev/null 2>&1; then
  git push
else
  git push -u origin HEAD
fi

# Базовая ветка для новой scr-ветки (по branch-rules — master)
base_branch="master"
if ! git show-ref --verify --quiet "refs/heads/${base_branch}" \
  && ! git show-ref --verify --quiet "refs/remotes/origin/${base_branch}"; then
  base_branch="main"
fi

# Следующий номер ветки scrNNNN по локальным и remote-веткам
max=0
while IFS= read -r name; do
  if [[ "$name" =~ ^scr([0-9]+)$ ]]; then
    num=$((10#${BASH_REMATCH[1]}))
    if (( num > max )); then
      max=$num
    fi
  fi
done < <(
  {
    git for-each-ref --format='%(refname:short)' refs/heads
    git for-each-ref --format='%(refname:short)' refs/remotes/origin
  } | sed 's|^origin/||' | sort -u
)

next=$((max + 1))
new_branch=$(printf 'scr%04d' "$next")

if git show-ref --verify --quiet "refs/heads/${base_branch}"; then
  git checkout -b "$new_branch" "$base_branch"
elif git show-ref --verify --quiet "refs/remotes/origin/${base_branch}"; then
  git checkout -b "$new_branch" "origin/${base_branch}"
else
  echo "Базовая ветка '${base_branch}' не найдена" >&2
  exit 1
fi

echo "Создана и активирована ветка: ${new_branch} (от ${base_branch})"
