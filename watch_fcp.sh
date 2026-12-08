#!/bin/bash
# Watch this script's directory and its descendants for new MOV/MP4 events.
# Wait for the file to settle, transcode to a temporary MOV, then publish it
# without overwriting an existing file. Originals are never removed.

VERSION="0.1.0"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
WATCH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)" || exit 1
TEMP_DIR=""
TEMP_OUTPUT=""
WATCH_PID=""

log() {
    printf '[%s] %s: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >&2
}

cleanup() {
    if [ -n "$WATCH_PID" ]; then
        kill "$WATCH_PID" 2>/dev/null || true
        wait "$WATCH_PID" 2>/dev/null || true
    fi
    if [ -n "$TEMP_OUTPUT" ] && [ -f "$TEMP_OUTPUT" ]; then
        rm -f "$TEMP_OUTPUT"
    fi
    if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then
        rm -f "$TEMP_DIR/events"
        rmdir "$TEMP_DIR"
    fi
}

file_signature() {
    stat -f '%z:%m' "$1" 2>/dev/null
}

wait_until_stable() {
    local file="$1" previous current stable=0 elapsed=0
    previous="$(file_signature "$file")" || return 1
    while [ "$stable" -lt 5 ] && [ "$elapsed" -lt 300 ]; do
        sleep 1
        current="$(file_signature "$file")" || return 1
        if [ "$current" = "$previous" ]; then
            stable=$((stable + 1))
        else
            stable=0
        fi
        previous="$current"
        elapsed=$((elapsed + 1))
    done
    [ "$stable" -ge 5 ]
}

convert_file() {
    local input="$1" output signature
    output="${input}_converted.mov"
    if [ -e "$output" ]; then
        log "SKIP" "Output already exists: $output"
        return
    fi
    log "DETECTED" "$input (waiting for the file to settle)"
    if ! wait_until_stable "$input"; then
        log "ERROR" "File disappeared or did not settle within 300 seconds: $input"
        return 1
    fi
    signature="$(file_signature "$input")" || {
        log "ERROR" "Cannot stat input: $input"
        return 1
    }
    TEMP_OUTPUT="$(mktemp "${input%/*}/.gpf-XXXXXXXX")" || {
        log "ERROR" "Cannot create a temporary output beside: $input"
        return 1
    }
    log "CONVERTING" "$input"
    if ! ffmpeg -nostdin -hide_banner -loglevel error -xerror -i "$input" \
        -map 0:v:0 -map '0:a:0?' -c:v h264_videotoolbox -b:v 8M \
        -c:a aac -b:a 192k -f mov -y "$TEMP_OUTPUT"; then
        log "ERROR" "Conversion failed: $input"
        rm -f "$TEMP_OUTPUT"
        TEMP_OUTPUT=""
        return 1
    fi
    if [ ! -s "$TEMP_OUTPUT" ] || [ "$(file_signature "$input")" != "$signature" ]; then
        log "ERROR" "Output is empty or input changed during conversion: $input"
        rm -f "$TEMP_OUTPUT"
        TEMP_OUTPUT=""
        return 1
    fi
    # A hard link publishes atomically without replacing a concurrently created output.
    if ! ln "$TEMP_OUTPUT" "$output"; then
        log "ERROR" "Could not publish output (it may already exist): $output"
        rm -f "$TEMP_OUTPUT"
        TEMP_OUTPUT=""
        return 1
    fi
    rm -f "$TEMP_OUTPUT"
    TEMP_OUTPUT=""
    log "SUCCESS" "Created $output"
}

main() {
    local command event relative name status
    if [ "$#" -gt 0 ]; then
        if [ "$#" -ne 1 ]; then
            log "ERROR" "Expected at most one argument"
            return 2
        fi
        case "$1" in
            --help|-h)
                printf 'GooglePhoto-Fixer %s\nRun without arguments to watch the script directory and its subfolders.\n' "$VERSION"
                return 0 ;;
            --version)
                printf '%s\n' "$VERSION"
                return 0 ;;
            *)
                log "ERROR" "Unknown argument: $1"
                return 2 ;;
        esac
    fi
    for command in fswatch ffmpeg; do
        if ! command -v "$command" >/dev/null 2>&1; then
            log "ERROR" "Missing dependency: $command (install with Homebrew)"
            return 1
        fi
    done
    if ! ffmpeg -hide_banner -encoders 2>/dev/null | grep -q 'h264_videotoolbox'; then
        log "ERROR" "FFmpeg does not provide the h264_videotoolbox encoder"
        return 1
    fi
    TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/google-photo-fixer.XXXXXXXX")" || return 1
    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    mkfifo "$TEMP_DIR/events" || return 1
    fswatch -r -0 -E -e '.*' -i '\.([Mm][Oo][Vv]|[Mm][Pp]4)$' "$WATCH_DIR" > "$TEMP_DIR/events" &
    WATCH_PID=$!
    log "INFO" "Watching $WATCH_DIR and its subfolders (Ctrl-C to stop)"
    while IFS= read -r -d '' event; do
        relative="${event#"$WATCH_DIR"/}"
        name="${event##*/}"
        case "$relative" in .git/*) continue ;; esac
        case "$name" in
            .*|*_converted.mov) continue ;;
        esac
        [ -f "$event" ] || continue
        convert_file "$event" || true
    done < "$TEMP_DIR/events"
    wait "$WATCH_PID"
    status=$?
    WATCH_PID=""
    log "ERROR" "File watcher stopped unexpectedly (exit $status)"
    return 1
}

main "$@"
