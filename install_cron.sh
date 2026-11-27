#!/bin/bash
# Добавляет monitor.sh в cron (каждые 10 минут)
# Удаление: ./install_cron.sh --remove

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
MONITOR="$SCRIPT_DIR/monitor.sh"
CRON_LINE="*/10 * * * * \"$MONITOR\" > /dev/null 2>&1"

# Текущий crontab без нашей строки
current=$(crontab -l 2>/dev/null | grep -v -F "$MONITOR")

if [ "$1" = "--remove" ]; then
    if [ -z "$current" ]; then
        crontab -r 2>/dev/null
    else
        echo "$current" | crontab -
    fi
    echo "Cron job removed"
    exit 0
fi

if [ -n "$1" ]; then
    echo "Usage: $0 [--remove]"
    exit 1
fi

if [ -z "$current" ]; then
    echo "$CRON_LINE" | crontab -
else
    printf '%s\n%s\n' "$current" "$CRON_LINE" | crontab -
fi

echo "Cron job added:"
echo "$CRON_LINE"
