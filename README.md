# System Health Monitor

![Check](https://github.com/ParasatAshk/System-Health-Monitor/actions/workflows/check.yml/badge.svg)

A simple Bash script that checks the health of your computer or server.
It works on macOS and Linux.

By default it also watches my project Finance Tracker:
https://finance-tracker-m8nr.onrender.com/

## What it does

One run of `monitor.sh` checks the system and prints the results.
Each result has a status:

- `OK` - everything is fine
- `WARN` - something is too high or too slow
- `FAIL` - something does not work

All results go to the console and to the file `logs/monitor.log`.
At the end the script shows a short summary.

## Checks

- **CPU** - how much of the CPU is busy, in percent
- **Memory** - how much memory is used, in percent
- **Disk** - how much disk space is used, in percent
- **Processes** - if the processes from the list are running
- **Websites** - if the site answers, the HTTP code and the response time

For CPU, memory and disk the script writes `WARN` if the value is higher than the limit.

For websites:

- code 2xx or 3xx - `OK`
- answer is slower than 5 seconds - `WARN` (slow response)
- no answer or another code - `FAIL`

The timeout is 60 seconds. The free Render server goes to sleep,
so the first answer can take up to 50 seconds.

## Install and run

You only need Bash and standard tools (`df`, `ps`, `top`, `curl` and so on).

```bash
git clone https://github.com/ParasatAshk/System-Health-Monitor.git
cd System-Health-Monitor
chmod +x monitor.sh install_cron.sh
./monitor.sh
```

You can also use another config file:

```bash
./monitor.sh my_config.conf
```

The script exits with code `1` if there is at least one `FAIL`.

## Settings (config.conf)

| Setting | What it means | Default |
|---|---|---|
| `CPU_LIMIT` | CPU limit in percent | `80` |
| `MEM_LIMIT` | Memory limit in percent | `80` |
| `DISK_LIMIT` | Disk limit in percent | `80` |
| `DISK_PATH` | Which disk to check | `/` |
| `PROCESSES` | Processes to check, separated by spaces | `launchd syslogd` |
| `SITES` | Websites to check, separated by spaces | Finance Tracker |
| `TIMEOUT` | How long to wait for a website, in seconds | `60` |
| `SLOW_LIMIT` | Slower than this is `WARN`, in seconds | `5` |
| `LOG_FILE` | Path to the log file | `logs/monitor.log` |

On Linux you can use processes like `cron sshd` instead of `launchd syslogd`.

## Run with cron

To run the script every 10 minutes:

```bash
./install_cron.sh
```

To remove it from cron:

```bash
./install_cron.sh --remove
```

You can see your cron jobs with `crontab -l`.
On macOS the system may ask you to allow access for cron.

## Example output

From `examples/sample.log`:

```
[2026-11-28 20:10:01] OK    CPU: 23%
[2026-11-28 20:10:01] OK    Memory: 64%
[2026-11-28 20:10:01] WARN  Disk: 85% (limit 80%)
[2026-11-28 20:10:02] OK    Process launchd: running
[2026-11-28 20:10:02] OK    Process syslogd: running
[2026-11-28 20:10:35] WARN  finance-tracker-m8nr.onrender.com: 302, 32.8s (slow response)
[2026-11-28 20:10:35] Summary: 4 OK, 2 WARN, 0 FAIL
```

## GitHub Actions

On every push GitHub Actions checks the scripts with `shellcheck`
and runs `monitor.sh` on Ubuntu.
