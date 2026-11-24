#!/bin/bash
# System Health Monitor: проверка CPU, памяти, диска, процессов и сайтов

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

echo "System Health Monitor ($OS)"
