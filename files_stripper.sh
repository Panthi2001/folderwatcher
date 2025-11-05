#!/usr/bin/env bash

set -euo pipefail             # Exit on error, unset variables are error, pipelines fail on any command
IFS=$'\n\t'                    # Set safe field separator for filenames with spaces

# Directories and processed log
SRC_DIR="${SRC_DIR:-x/y/z}"                # Source folder containing PDFs, REPLACE with ACTUAL PATH
DEST_DIR="${DEST_DIR:-x/y/a}"             # Destination folder for renamed PDFs, REPLACE with ACTUAL PATH
PROCESSED_LIST="${PROCESSED_LIST:-/tmp/processed_pdfs.txt}"  # Track processed files

# Mode selection
MODE="watch"                               # Default mode: continuous watch
if [ "${1:-}" = "--once" ]; then
    MODE="once"                            # One-time processing mode
fi

mkdir -p "$SRC_DIR" "$DEST_DIR"           # Ensure directories exist
touch "$PROCESSED_LIST"                   # Ensure processed log exists

log() { printf '%s\n' "$*" >&2; }         # Logging function (stderr)

# Function to get file size (cross-platform macOS/Linux)
file_size() {
    local f="$1"
    if stat -f%z "$f" >/dev/null 2>&1; then   # macOS stat
        stat -f%z "$f"
    else
        stat -c%s "$f"                        # Linux stat
    fi
}

# Main function to process a single PDF file
process_file() {
    local file="$1"
    [ -f "$file" ] || return 0                 # Skip if not a regular file

    local filename base newbase newname
    filename=$(basename "$file")               # Extract just the filename

    # Skip if file was already processed
    if grep -Fxq "$filename" "$PROCESSED_LIST" 2>/dev/null; then
        return 0
    fi

    base="${filename%.[pP][dD][fF]}"          # Remove extension to get base name

    # Wait until file size stabilizes (avoid copying half-written PDFs)
    local prev_size=-1 cur_size tries=0
    while :; do
        if ! cur_size=$(file_size "$file" 2>/dev/null); then
            log "⚠️  Unable to stat $file, skipping"
            return 0
        fi
        if [ "$cur_size" -eq "$prev_size" ]; then
            break                              # File size stable → proceed
        fi
        prev_size=$cur_size
        tries=$((tries + 1))
        if [ "$tries" -ge 10 ]; then
            log "⚠️  $file not stable after $tries checks, proceeding anyway"
            break
        fi
        sleep 1
    done

    # Remove last 3 characters (if filename longer than 3)
    if [ ${#base} -gt 3 ]; then
        newbase=$(echo "$base" | sed 's/...$//')   # POSIX-safe removal for macOS
    else
        newbase="$base"                            # Leave short names unchanged
    fi

    newname="${newbase}.pdf"                       # Add .pdf extension back

    # Copy file to destination
    if cp "$file" "$DEST_DIR/$newname"; then
        echo "$filename" >> "$PROCESSED_LIST"     # Log as processed
        sort -u "$PROCESSED_LIST" -o "$PROCESSED_LIST"  # Remove duplicates
        log "✅ Processed: $filename → $newname"  # Success message
    else
        log "❌ Failed to copy $file"              # Failure message
    fi
}

# One-time mode: process existing PDFs and exit
if [ "$MODE" = "once" ]; then
    log "Running one-time scan of PDFs in $SRC_DIR"
    for file in "$SRC_DIR"/*.[pP][dD][fF]; do
        [ -e "$file" ] || continue
        process_file "$file"
    done
    exit 0
fi

# Watch mode: continuously monitor folder
if ! command -v fswatch >/dev/null 2>&1; then
    log "⚠️  fswatch not found. Install: brew install fswatch"
    log "ℹ️  Or run once: ./files_stripper.sh --once"
    exit 1
fi

log "👀 Watching $SRC_DIR for new PDFs (press Ctrl+C to quit)"
fswatch -0 "$SRC_DIR" | while IFS= read -r -d '' event; do
    for file in "$SRC_DIR"/*.[pP][dD][fF]; do
        [ -e "$file" ] || continue
        process_file "$file"                    # Process each new PDF
    done
done
