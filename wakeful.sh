#!/bin/bash
# How it works:
#   When any app records audio, macOS's audio daemon (coreaudiod) creates a
#   power assertion tagged "audio-in" on behalf of that app's process. We poll
#   `pmset -g assertions`, find those audio-in assertions, and check whether the
#   owning process matches WAKEFUL_APP. If it does, we run `caffeinate -d` to
#   hold the display awake; when the mic is released, we stop caffeinate.
#
# Settings (environment variables, all optional):
#   WAKEFUL_APP       Process name to match, case-sensitive substring (default: "Grok Bot")
#   WAKEFUL_INTERVAL  Seconds between checks (default: 10)

set -u

APP_MATCH="${WAKEFUL_APP:-Grok Bot}"
INTERVAL="${WAKEFUL_INTERVAL:-10}"
LOG="$HOME/Library/Logs/wakeful.log"
LOG_MAX=51200     # about 50KB

caffeinate_pid=""

# Launchd appends stdout to $LOG and holds that file open, so trim in place.
log() {
  if [ -f "$LOG" ]; then
    local bytes
    bytes=$(stat -f %z "$LOG")
    if [ "$bytes" -gt "$LOG_MAX" ]; then
      tail -n 200 "$LOG" > "$LOG.tail" && cat "$LOG.tail" > "$LOG"
      rm -f "$LOG.tail"
    fi
  fi
  echo "$(date '+%Y-%m-%d %H:%M:%S') $*"
}

# Print the PID of every process that currently has the mic open (one per line).
# In `pmset -g assertions` output, each coreaudiod assertion looks like:
#     ... named: "com.apple.audio.BuiltInMicrophoneDevice.context.preventuseridlesleep"
#         Created for PID: 58224.
#         Resources: audio-in BuiltInMicrophoneDevice
mic_user_pids() {
  pmset -g assertions | awk '
    /Created for PID:/   { pid = $4; sub(/\./, "", pid) }
    /Resources:.*(audio-in|MicrophoneDevice)/ { print pid }
  '
}

# Succeeds if a process matching APP_MATCH is using the mic.
app_is_using_mic() {
  local pid
  for pid in $(mic_user_pids); do
    if ps -p "$pid" -o comm= 2>/dev/null | grep -qF "$APP_MATCH"; then
      return 0
    fi
  done
  return 1
}

keeping_awake() {
  [ -n "$caffeinate_pid" ] && kill -0 "$caffeinate_pid" 2>/dev/null
}

start_keeping_awake() {
  caffeinate -d &          # -d: prevent the display from sleeping
  caffeinate_pid=$!
  log "mic in use by \"$APP_MATCH\": keeping display awake"
}

stop_keeping_awake() {
  kill "$caffeinate_pid" 2>/dev/null
  caffeinate_pid=""
  log "mic released: normal display sleep restored"
}

# Never leave a stray caffeinate running when we're stopped.
cleanup() {
  keeping_awake && stop_keeping_awake
  exit 0
}
trap cleanup TERM INT HUP

log "wakeful started (watching \"$APP_MATCH\", every ${INTERVAL}s)"

while true; do
  if app_is_using_mic; then
    keeping_awake || start_keeping_awake
  elif keeping_awake; then
    stop_keeping_awake
  fi
  sleep "$INTERVAL"
done
