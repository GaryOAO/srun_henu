#!/bin/sh
# srun-henu connectivity check and auto-login wrapper
# Use this in cron or init script for automatic campus network login.
#
# Design:
#   1. Test real connectivity via direct IP (bypasses any DNS/proxy issues)
#   2. Only attempt login when connectivity actually fails
#   3. Retry up to MAX_RETRIES times

BIN="${BIN:-/usr/bin/srun}"
CONFIG="${CONFIG:-/etc/srun-henu.json}"
LOG="${LOG:-/tmp/srun-henu.log}"
TEST_IP="${TEST_IP:-110.242.74.102}"
TEST_IP_BACKUP="${TEST_IP_BACKUP:-223.5.5.5}"
MAX_RETRIES="${MAX_RETRIES:-3}"
RETRY_DELAY="${RETRY_DELAY:-3}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"; }

test_connectivity() {
    for ip in "$TEST_IP" "$TEST_IP_BACKUP"; do
        if curl -o /dev/null -sS --connect-timeout 5 --max-time 10 "http://$ip" 2>/dev/null; then
            return 0
        fi
    done
    return 1
}

log '--- check start ---'

if test_connectivity; then
    log 'connectivity OK, skip login'
    exit 0
fi

log 'connectivity FAIL, attempting login...'

for i in $(seq 1 "$MAX_RETRIES"); do
    log "login attempt $i/$MAX_RETRIES"
    if "$BIN" login -c "$CONFIG" >> "$LOG" 2>&1; then
        sleep 3
        if test_connectivity; then
            log "login succeeded, connectivity restored"
            exit 0
        fi
        log "login reported success but connectivity still fails"
    else
        log "login attempt $i failed"
    fi
    sleep "$RETRY_DELAY"
done

log 'all login attempts exhausted'
exit 1
