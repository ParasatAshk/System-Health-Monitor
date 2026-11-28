#!/bin/bash
# System Health Monitor: проверка CPU, памяти, диска, процессов и сайтов

# В cron PATH короткий, добавляем нужные папки
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
# Чтобы в дробных числах была точка, а не запятая
export LC_ALL=C

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
cd "$SCRIPT_DIR" || exit 1

CONFIG="${1:-config.conf}"
if [ ! -f "$CONFIG" ]; then
    echo "Config file not found: $CONFIG"
    exit 1
fi
# shellcheck source=config.conf
. "$CONFIG"

OS=$(uname)
OK_COUNT=0
WARN_COUNT=0
FAIL_COUNT=0

mkdir -p "$(dirname "$LOG_FILE")"

# Пишет строку результата в консоль и в лог
report() {
    status=$1
    message=$2
    line="[$(date '+%Y-%m-%d %H:%M:%S')] $(printf '%-5s' "$status") $message"
    echo "$line"
    echo "$line" >> "$LOG_FILE"

    if [ "$status" = "OK" ]; then
        OK_COUNT=$((OK_COUNT + 1))
    elif [ "$status" = "WARN" ]; then
        WARN_COUNT=$((WARN_COUNT + 1))
    else
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
}

# Сравнивает значение с порогом: OK или WARN
check_limit() {
    name=$1
    value=$2
    limit=$3
    if [ -z "$value" ]; then
        report "FAIL" "$name: could not get value"
    elif [ "$value" -gt "$limit" ]; then
        report "WARN" "$name: $value% (limit $limit%)"
    else
        report "OK" "$name: $value%"
    fi
}

check_cpu() {
    if [ "$OS" = "Darwin" ]; then
        # Берём второй замер, первый на macOS неточный
        idle=$(top -l 2 -n 0 | grep "CPU usage" | tail -1 | awk '{print $7}' | cut -d'%' -f1)
    else
        idle=$(top -bn2 -d 0.5 | grep "Cpu(s)" | tail -1 | awk -F',' '{for (i = 1; i <= NF; i++) if ($i ~ /id/) print $i + 0}')
    fi
    if [ -z "$idle" ]; then
        cpu=""
    else
        cpu=$(awk -v idle="$idle" 'BEGIN {printf "%d", 100 - idle}')
    fi
    check_limit "CPU" "$cpu" "$CPU_LIMIT"
}

check_memory() {
    if [ "$OS" = "Darwin" ]; then
        page_size=$(vm_stat | head -1 | awk '{print $8}')
        total=$(sysctl -n hw.memsize)
        # Занятая память = active + wired + compressed (в страницах)
        mem=$(vm_stat | awk -v ps="$page_size" -v total="$total" '
            /Pages active/ {a = $3}
            /Pages wired down/ {w = $4}
            /Pages occupied by compressor/ {c = $5}
            END {printf "%d", (a + w + c) * ps / total * 100}')
    else
        mem=$(free | awk '/Mem:/ {printf "%d", $3 / $2 * 100}')
    fi
    check_limit "Memory" "$mem" "$MEM_LIMIT"
}

check_disk() {
    path=$DISK_PATH
    # На macOS "/" это системный том, файлы пользователя лежат на Data
    if [ "$OS" = "Darwin" ] && [ "$path" = "/" ] && [ -d /System/Volumes/Data ]; then
        path="/System/Volumes/Data"
    fi
    disk=$(df -P "$path" | tail -1 | awk '{print $5}' | cut -d'%' -f1)
    check_limit "Disk" "$disk" "$DISK_LIMIT"
}

check_processes() {
    running=$(ps -A -o comm=)
    for name in $PROCESSES; do
        if echo "$running" | grep -q -w "$name"; then
            report "OK" "Process $name: running"
        else
            report "FAIL" "Process $name: not running"
        fi
    done
}

check_sites() {
    for url in $SITES; do
        host=$(echo "$url" | awk -F/ '{print $3}')
        # curl выводит только код ответа и время в секундах
        result=$(curl -s -o /dev/null -w "%{http_code} %{time_total}" --max-time "$TIMEOUT" "$url")
        code=$(echo "$result" | awk '{print $1}')
        seconds=$(echo "$result" | awk '{printf "%.1f", $2}')

        case "$code" in
            2??|3??)
                # Сравниваем дробные числа через awk, bash так не умеет
                slow=$(awk -v t="$seconds" -v limit="$SLOW_LIMIT" 'BEGIN {if (t > limit) print "yes"}')
                if [ "$slow" = "yes" ]; then
                    report "WARN" "$host: $code, ${seconds}s (slow response)"
                else
                    report "OK" "$host: $code, ${seconds}s"
                fi
                ;;
            000)
                report "FAIL" "$host: no response"
                ;;
            *)
                report "FAIL" "$host: $code, ${seconds}s"
                ;;
        esac
    done
}

check_cpu
check_memory
check_disk
check_processes
check_sites

summary="Summary: $OK_COUNT OK, $WARN_COUNT WARN, $FAIL_COUNT FAIL"
echo "$summary"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] $summary" >> "$LOG_FILE"

# Код выхода 1, если что-то упало (удобно для cron и CI)
if [ "$FAIL_COUNT" -gt 0 ]; then
    exit 1
fi
