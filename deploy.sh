#!/usr/bin/env bash
# Публикация личной панели курсов (репозиторий sn208824-maker/kursy-panel) на GitHub Pages.
# Использование: bash /workspace/kursy-panel/deploy.sh ["сообщение коммита"]
# Требуется переменная окружения GITHUB_TOKEN (classic PAT с правом repo). Значение токена не выводится и не пишется на диск.
set -euo pipefail

SITE_DIR="/workspace/kursy-panel"
OWNER="sn208824-maker"
REPO="kursy-panel"
BRANCH="main"
MSG="${1:-Обновление панели курсов $(date '+%Y-%m-%d %H:%M')}"

if [ -z "${GITHUB_TOKEN:-}" ]; then
  echo "Ошибка: переменная GITHUB_TOKEN не задана." >&2
  exit 1
fi
cd "$SITE_DIR"
touch .nojekyll

[ -d .git ] || git init -q -b "$BRANCH"
git symbolic-ref -q HEAD "refs/heads/$BRANCH" >/dev/null || git checkout -q -B "$BRANCH"
git config user.name  "${GIT_AUTHOR_NAME:-kursy-panel bot}"
git config user.email "${GIT_AUTHOR_EMAIL:-${OWNER}@users.noreply.github.com}"

git add -A
if git diff --cached --quiet; then
  echo "Изменений нет — публиковать нечего."
else
  git commit -q -m "$MSG"
fi

git -c credential.helper= \
    -c credential.helper='!f() { echo username=x-access-token; echo "password=${GITHUB_TOKEN}"; }; f' \
    push -q "https://github.com/${OWNER}/${REPO}.git" "HEAD:${BRANCH}"
echo "Отправлено в https://github.com/${OWNER}/${REPO} (ветка ${BRANCH})."

for i in $(seq 1 30); do
  st=$(curl -s -H "Authorization: Bearer ${GITHUB_TOKEN}" \
       "https://api.github.com/repos/${OWNER}/${REPO}/pages/builds/latest" \
       | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("status","?"))' 2>/dev/null || echo "?")
  echo "Сборка Pages: $st"
  [ "$st" = "built" ] && break
  [ "$st" = "errored" ] && { echo "Ошибка сборки Pages" >&2; exit 1; }
  sleep 10
done
echo "Сайт: https://${OWNER}.github.io/${REPO}/"
