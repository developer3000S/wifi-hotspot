#!/bin/bash

# Скрипт для автоматического обновления репозитория на GitHub
# Использование: ./update.sh "Ваш комментарий к коммиту"

# Load configuration from .env file if it exists
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/.env" ]; then
    source "$SCRIPT_DIR/.env"
fi

# Проверка на наличие комментария
if [ -z "$1" ]; then
    echo "Ошибка: Пожалуйста, укажите комментарий к коммиту."
    echo "Пример: ./update.sh \"Исправлена ошибка в обработке логов\""
    exit 1
fi

COMMIT_MSG="$1"

echo "--- Начинаю обновление GitHub ---"

# 1. Добавление всех изменений
echo "[1/3] Добавление файлов..."
git add .

# Проверка лимита GitHub (100 МБ) среди отслеживаемых файлов
MAX_SIZE=$((100 * 1024 * 1024))
LARGE_FILES="$(git ls-files -z | while IFS= read -r -d '' file; do
    [ -f "$file" ] || continue
    size=$(stat -c%s "$file" 2>/dev/null || echo 0)
    if [ "$size" -ge "$MAX_SIZE" ]; then
        printf '%s MB\t%s\n' "$((size / 1024 / 1024))" "$file"
    fi
done)"
if [ -n "$LARGE_FILES" ]; then
    echo "Ошибка: следующие файлы превышают лимит GitHub 100 МБ:"
    echo "$LARGE_FILES"
    echo "Удалите их из индекса: git rm --cached \"<файл>\""
    exit 1
fi

# 2. Создание коммита
echo "[2/3] Создание коммита: '$COMMIT_MSG'..."
if ! git commit -m "$COMMIT_MSG"; then
    echo "Нет изменений для коммита — продолжаю отправку."
fi

# 3. Пуш в основную ветку (main)
echo "[3/3] Отправка данных на GitHub (ветка main)..."
# Добавляем флаг --no-thin и предварительную очистку для стабильности на внешних дисках
git gc --auto > /dev/null 2>&1
git push origin main --no-thin

if [ $? -eq 0 ]; then
    echo "--- Успех: Репозиторий обновлен! ---"
else
    echo "--- Ошибка: Не удалось обновить репозиторий. ---"
    exit 1
fi
