#!/bin/bash
# Common utility functions for File Organiser

# Color output
readonly COLOR_RED='\033[0;31m'
readonly COLOR_GREEN='\033[0;32m'
readonly COLOR_YELLOW='\033[1;33m'
readonly COLOR_BLUE='\033[0;34m'
readonly COLOR_CYAN='\033[0;36m'
readonly COLOR_RESET='\033[0m'

# Logging
log_info() {
    echo -e "${COLOR_GREEN}[INFO]${COLOR_RESET} $*" >&2
}

log_warn() {
    echo -e "${COLOR_YELLOW}[WARN]${COLOR_RESET} $*" >&2
}

log_error() {
    echo -e "${COLOR_RED}[ERROR]${COLOR_RESET} $*" >&2
}

log_debug() {
    if [[ "${DEBUG:-0}" == "1" ]]; then
        echo -e "${COLOR_CYAN}[DEBUG]${COLOR_RESET} $*" >&2
    fi || true
}

log_step() {
    echo -e "${COLOR_BLUE}[STEP]${COLOR_RESET} $*" >&2
}

# Path validation and sanitization
sanitize_path() {
    local path="$1"
    # Remove trailing slashes
    path="${path%/}"
    # Resolve absolute path
    path="$(cd "$(dirname "$path")" 2>/dev/null && pwd)/$(basename "$path")"
    echo "$path"
}

validate_path() {
    local path="$1"
    local path_type="$2"
    
    if [[ -z "$path" ]]; then
        log_error "$path_type path is empty"
        return 1
    fi
    
    if [[ ! -e "$path" ]]; then
        log_error "$path_type path does not exist: $path"
        return 1
    fi
    
    if [[ "$path_type" == "Source" ]] && [[ ! -d "$path" ]]; then
        log_error "$path_type path is not a directory: $path"
        return 1
    fi
    
    if [[ "$path" == *".."* ]] || [[ "$path" == "~"* ]]; then
        log_error "$path_type path contains invalid characters: $path"
        return 1
    fi
    
    return 0
}

# Check if destination would cause infinite recursion
check_recursive_danger() {
    local src="$1"
    local dest="$2"
    
    src="$(sanitize_path "$src")"
    dest="$(sanitize_path "$dest")"
    
    if [[ "$src" == "$dest"* ]]; then
        log_error "Destination path is a subdirectory of source. This would cause infinite recursion."
        log_error "  Source: $src"
        log_error "  Destination: $dest"
        return 1
    fi
    
    return 0
}

# File size functions
get_human_size() {
    local bytes=$1
    local units=('B' 'KB' 'MB' 'GB' 'TB')
    local unit=0
    
    while (( bytes > 1024 && unit < ${#units[@]} - 1 )); do
        bytes=$((bytes / 1024))
        ((unit++))
    done
    
    echo "${bytes}${units[$unit]}"
}

get_size_category() {
    local bytes=$1
    if (( bytes < 1024 )); then
        echo "tiny"
    elif (( bytes < 1024 * 1024 )); then
        echo "small"
    elif (( bytes < 10 * 1024 * 1024 )); then
        echo "medium"
    elif (( bytes < 100 * 1024 * 1024 )); then
        echo "large"
    elif (( bytes < 1024 * 1024 * 1024 )); then
        echo "very_large"
    else
        echo "huge"
    fi
}

# File type detection (MIME-based)
get_file_category() {
    local file="$1"
    local mime_type
    
    if command -v file &>/dev/null; then
        mime_type="$(file --mime-type -b "$file" 2>/dev/null)"
    else
        # Fallback: guess by extension
        local ext="${file##*.}"
        case "$ext" in
            jpg|jpeg|png|gif|bmp|svg|webp|tiff|ico) mime_type="image/$ext" ;;
            mp4|avi|mkv|mov|wmv|flv|webm|m4v) mime_type="video/$ext" ;;
            mp3|wav|ogg|flac|aac|m4a|wma) mime_type="audio/$ext" ;;
            pdf|doc|docx|xls|xlsx|ppt|pptx|odt|ods|odp) mime_type="application/$ext" ;;
            txt|md|rtf|log|csv) mime_type="text/plain" ;;
            zip|tar|gz|bz2|rar|7z) mime_type="application/zip" ;;
            *) mime_type="application/octet-stream" ;;
        esac
    fi
    
    case "$mime_type" in
        image/*) echo "images" ;;
        video/*) echo "videos" ;;
        audio/*) echo "audio" ;;
        text/*) echo "text" ;;
        application/pdf) echo "documents" ;;
        application/msword|application/vnd.*word*) echo "documents" ;;
        application/ms-excel|application/vnd.*excel*) echo "spreadsheets" ;;
        application/ms-powerpoint|application/vnd.*powerpoint*) echo "presentations" ;;
        application/zip|application/x-*compressed|application/x-tar|application/gzip|application/x-gzip|application/x-bzip2) echo "archives" ;;
        application/java-archive) echo "code" ;;
        application/x-sh|application/x-python|application/x-ruby|application/x-perl) echo "scripts" ;;
        application/x-executable|application/x-elf) echo "executables" ;;
        *) echo "other" ;;
    esac
}

# Date functions
get_file_date() {
    local file="$1"
    local date_format="${2:-%Y-%m-%d}"
    local date_source="${3:-modified}"  # modified, created, accessed
    
    case "$date_source" in
        modified)
            stat -c "%y" "$file" 2>/dev/null | cut -d' ' -f1 || date -r "$file" +"%Y-%m-%d" 2>/dev/null || echo "unknown_date"
            ;;
        created)
            if stat -c "%w" "$file" 2>/dev/null | grep -q "[-:]"; then
                stat -c "%w" "$file" 2>/dev/null | cut -d' ' -f1
            else
                stat -c "%y" "$file" 2>/dev/null | cut -d' ' -f1 2>/dev/null || date -r "$file" +"%Y-%m-%d" 2>/dev/null || echo "unknown_date"
            fi
            ;;
        accessed)
            stat -c "%x" "$file" 2>/dev/null | cut -d' ' -f1 || echo "unknown_date"
            ;;
        *)
            echo "unknown_date"
            ;;
    esac
}

# Pattern matching for include/exclude
matches_pattern() {
    local file="$1"
    local pattern="$2"
    local filename="$(basename "$file")"
    local extension="${file##*.}"
    
    # Check if pattern is a wildcard
    if [[ "$pattern" == *"*"* ]] || [[ "$pattern" == *"?"* ]]; then
        [[ "$filename" == $pattern ]]
    # Check extension match
    elif [[ "$pattern" == "."* ]] || [[ "$pattern" =~ ^[a-zA-Z0-9_-]+$ ]]; then
        [[ "$(echo "$extension" | tr '[:upper:]' '[:lower:]')" == "$(echo "${pattern#.}" | tr '[:upper:]' '[:lower:]')" ]]
    # Check substring match
    else
        [[ "$filename" == *"$pattern"* ]]
    fi
}

# Apply include/exclude filters
should_process_file() {
    local file="$1"
    local include_patterns="$2"
    local exclude_patterns="$3"
    local filename
    
    filename="$(basename "$file")"
    
    # If include patterns exist, file must match at least one
    if [[ -n "$include_patterns" ]]; then
        local match_included=0
        IFS=',' read -ra patterns <<< "$include_patterns"
        for pattern in "${patterns[@]}"; do
            pattern="${pattern// /}"
            if [[ -n "$pattern" ]] && matches_pattern "$file" "$pattern"; then
                match_included=1
                break
            fi
        done
        if [[ "$match_included" -eq 0 ]]; then
            log_debug "Excluding (not in include list): $file"
            return 1
        fi
    fi
    
    # If exclude patterns exist, file must not match any
    if [[ -n "$exclude_patterns" ]]; then
        IFS=',' read -ra patterns <<< "$exclude_patterns"
        for pattern in "${patterns[@]}"; do
            pattern="${pattern// /}"
            if [[ -n "$pattern" ]] && matches_pattern "$file" "$pattern"; then
                log_debug "Excluding (in exclude list): $file"
                return 1
            fi
        done
    fi
    
    return 0
}

# Collision handling
handle_collision() {
    local src_file="$1"
    local dest_path="$2"
    local policy="${3:-rename}"
    
    if [[ ! -e "$dest_path" ]]; then
        echo "$dest_path"
        return 0
    fi
    
    case "$policy" in
        skip)
            log_warn "Skipping (destination exists): $dest_path"
            return 1
            ;;
        overwrite)
            log_warn "Overwriting: $dest_path"
            echo "$dest_path"
            return 0
            ;;
        rename)
            local base="${dest_path%.*}"
            local ext="${dest_path##*.}"
            local counter=1
            local new_dest
            
            # If no extension, treat entire path as base
            if [[ "$dest_path" == "$base" ]]; then
                ext=""
                base="$dest_path"
            fi
            
            while true; do
                if [[ -n "$ext" ]]; then
                    new_dest="${base}_${counter}.${ext}"
                else
                    new_dest="${base}_${counter}"
                fi
                
                if [[ ! -e "$new_dest" ]]; then
                    log_debug "Renaming to avoid collision: $new_dest"
                    echo "$new_dest"
                    return 0
                fi
                ((counter++))
            done
            ;;
        ask)
            while true; do
                echo -e "${COLOR_YELLOW}Collision detected: $dest_path${COLOR_RESET}"
                echo "Choose an action:"
                echo "  1) Skip"
                echo "  2) Overwrite"
                echo "  3) Rename"
                echo "  4) Abort all"
                read -p "Your choice [1-4]: " choice
                
                case "$choice" in
                    1) return 1 ;;
                    2) echo "$dest_path"; return 0 ;;
                    3) 
                        local result=$(handle_collision "$src_file" "$dest_path" "rename")
                        echo "$result"
                        return $?
                        ;;
                    4) exit 1 ;;
                    *) echo "Invalid choice. Please try again." ;;
                esac
            done
            ;;
        *)
            log_error "Unknown collision policy: $policy"
            return 1
            ;;
    esac
}

# File and directory operations
create_dir_if_not_exists() {
    local dir="$1"
    
    if [[ ! -d "$dir" ]]; then
        if [[ "${DRY_RUN:-0}" == "1" ]]; then
            log_info "[DRY RUN] Would create directory: $dir"
        else
            mkdir -p "$dir" || {
                log_error "Failed to create directory: $dir"
                return 1
            }
            log_debug "Created directory: $dir"
        fi
        return 0
    fi
    
    return 0
}

copy_or_move_file() {
    local src_file="$1"
    local dest_file="$2"
    local operation="${3:-copy}"  # copy or move
    local coll_policy="${4:-rename}"
    
    # Handle collisions
    local final_dest=$(handle_collision "$src_file" "$dest_file" "$coll_policy")
    if [[ $? -ne 0 ]]; then
        return 1
    fi
    
    # Check if source and destination are the same
    if [[ "$src_file" == "$final_dest" ]]; then
        log_debug "Source and destination are the same, skipping: $src_file"
        return 0
    fi
    
    if [[ "${DRY_RUN:-0}" == "1" ]]; then
        log_info "[DRY RUN] Would ${operation}: '$src_file' -> '$final_dest'"
        return 0
    fi
    
    # Ensure destination directory exists
    local dest_dir="$(dirname "$final_dest")"
    create_dir_if_not_exists "$dest_dir" || return 1
    
    # Perform operation
    case "$operation" in
        copy|cp)
            if cp "$src_file" "$final_dest"; then
                log_debug "Copied: '$src_file' -> '$final_dest'"
                return 0
            else
                log_error "Failed to copy: '$src_file' -> '$final_dest'"
                return 1
            fi
            ;;
        move|mv)
            if mv "$src_file" "$final_dest"; then
                log_debug "Moved: '$src_file' -> '$final_dest'"
                return 0
            else
                log_error "Failed to move: '$src_file' -> '$final_dest'"
                return 1
            fi
            ;;
        *)
            log_error "Unknown operation: $operation"
            return 1
            ;;
    esac
}

# Statistics tracking
declare -A STATS_folders_created
declare -A STATS_files_processed
declare -A STATS_files_skipped
declare -A STATS_files_failed

stats_init() {
    STATS_folders_created=()
    STATS_files_processed=()
    STATS_files_skipped=()
    STATS_files_failed=()
}

stats_record_folder() {
    STATS_folders_created["$1"]=$((${STATS_folders_created["$1"]:-0} + 1))
}

stats_record_file() {
    local category="$1"
    local status="$2"  # processed, skipped, failed
    
    case "$status" in
        processed) STATS_files_processed["$category"]=$((${STATS_files_processed["$category"]:-0} + 1)) ;;
        skipped) STATS_files_skipped["$category"]=$((${STATS_files_skipped["$category"]:-0} + 1)) ;;
        failed) STATS_files_failed["$category"]=$((${STATS_files_failed["$category"]:-0} + 1)) ;;
    esac
}

stats_print_report() {
    echo ""
    echo "========================================"
    echo "           ORGANISATION REPORT"
    echo "========================================"
    echo ""
    
    # Summary totals
    local total_folders=0 total_processed=0 total_skipped=0 total_failed=0
    
    for key in "${!STATS_folders_created[@]}"; do
        ((total_folders += STATS_folders_created["$key"]))
    done
    
    for key in "${!STATS_files_processed[@]}"; do
        ((total_processed += STATS_files_processed["$key"]))
    done
    
    for key in "${!STATS_files_skipped[@]}"; do
        ((total_skipped += STATS_files_skipped["$key"]))
    done
    
    for key in "${!STATS_files_failed[@]}"; do
        ((total_failed += STATS_files_failed["$key"]))
    done
    
    echo -e "${COLOR_BLUE}SUMMARY${COLOR_RESET}"
    echo "  Folders created/used: $total_folders"
    echo "  Files processed: $total_processed"
    echo "  Files skipped: $total_skipped"
    echo "  Files failed: $total_failed"
    echo ""
    
    # Details by category
    if [[ "${#STATS_files_processed[@]}" -gt 0 || "${#STATS_files_skipped[@]}" -gt 0 ]]; then
        echo -e "${COLOR_BLUE}BY CATEGORY${COLOR_RESET}"
        
        # Get all unique categories
        local all_categories=($(
            {
                for key in "${!STATS_files_processed[@]}"; do echo "$key"; done
                for key in "${!STATS_files_skipped[@]}"; do echo "$key"; done
                for key in "${!STATS_files_failed[@]}"; do echo "$key"; done
            } | sort -u
        ))
        
        for category in "${all_categories[@]}"; do
            local proc="${STATS_files_processed[$category]:-0}"
            local skip="${STATS_files_skipped[$category]:-0}"
            local fail="${STATS_files_failed[$category]:-0}"
            echo "  $category: $proc processed, $skip skipped, $fail failed"
        done
        echo ""
    fi
    
    echo "========================================"
    echo ""
}

# Logging to file
log_init() {
    local logfile="$1"
    
    if [[ -n "$logfile" ]]; then
        {
            echo "========================================"
            echo "Organisation Session: $(date '+%Y-%m-%d %H:%M:%S')"
            echo "========================================"
        } > "$logfile"
    fi
}

log_action() {
    local logfile="$1"
    local action="$2"
    local source="$3"
    local dest="$4"
    
    if [[ -n "$logfile" ]]; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') | $action | '$source' -> '$dest'" >> "$logfile"
    fi
}

log_close() {
    local logfile="$1"
    
    if [[ -n "$logfile" ]]; then
        {
            echo "========================================"
            echo "Session End: $(date '+%Y-%m-%d %H:%M:%S')"
            echo "========================================"
            echo ""
        } >> "$logfile"
    fi
}

# Compression utilities
compress_directory() {
    local src_dir="$1"
    local output_file="$2"
    local format="${3:-tar.gz}"
    
    if [[ ! -d "$src_dir" ]]; then
        log_error "Cannot compress: not a directory: $src_dir"
        return 1
    fi
    
    if [[ -z "$(ls -A "$src_dir")" ]]; then
        log_warn "Skipping compression: directory is empty: $src_dir"
        return 1
    fi
    
    if [[ "${DRY_RUN:-0}" == "1" ]]; then
        log_info "[DRY RUN] Would compress '$src_dir' to '$output_file'"
        return 0
    fi
    
    case "$format" in
        tar.gz|tgz)
            if tar -czf "$output_file" -C "$(dirname "$src_dir")" "$(basename "$src_dir")"; then
                log_info "Compressed (tar.gz): '$output_file'"
                return 0
            fi
            ;;
        tar.bz2)
            if tar -cjf "$output_file" -C "$(dirname "$src_dir")" "$(basename "$src_dir")"; then
                log_info "Compressed (tar.bz2): '$output_file'"
                return 0
            fi
            ;;
        zip)
            if (cd "$(dirname "$src_dir")" && zip -r "$output_file" "$(basename "$src_dir")" -q); then
                log_info "Compressed (zip): '$output_file'"
                return 0
            fi
            ;;
        *)
            log_error "Unsupported compression format: $format"
            return 1
            ;;
    esac
    
    log_error "Failed to compress: '$src_dir' to '$output_file'"
    return 1
}