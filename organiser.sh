#!/bin/bash
# File Organiser - A robust bash file organization tool
# Version 2.0 - Extended and Modular

set -o pipefail

# Get script directory for loading modules
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load common library
source "$SCRIPT_DIR/lib/common.sh"

# Mode modules
source "$SCRIPT_DIR/lib/modes/ext.sh"
source "$SCRIPT_DIR/lib/modes/date.sh"
source "$SCRIPT_DIR/lib/modes/size.sh"
source "$SCRIPT_DIR/lib/modes/type.sh"
source "$SCRIPT_DIR/lib/modes/prefix.sh"

# Version
readonly VERSION="2.0.0"

# Default options
declare -A options=(
    [recursive]="true"
    [operation]="copy"
    [collision_policy]="rename"
    [date_source]="modified"
    [date_group]="daily"
    [size_mode]="category"
    [prefix_length]="1"
    [separator]=""
    [include_patterns]=""
    [exclude_patterns]=""
    [logfile]=""
    [dry_run]="0"
    [debug]="0"
    [compress_after]=""
    [verbose]="0"
)

# Compression targets
declare -a compress_targets=()

# Print usage information
print_usage() {
    cat << EOF
File Organiser v${VERSION}
A robust bash file organization tool with multiple sorting modes.

USAGE:
    $0 <source_dir> <destination_dir> [MODE] [OPTIONS]

MODES:
    -s, --style <mode>     Organization mode (default: ext)
                           Available modes: ext, date, size, type, prefix

OPTIONS:
    Path Options:
        -r, --recursive     Process directories recursively (default: true)
        -R, --no-recursive  Only process top-level files

    Operation:
        -m, --move          Move files instead of copying
        -c, --copy          Copy files (default)
        -d, --delete        Alias for --move

    Collision Handling:
        --collision <policy>    How to handle name conflicts (default: rename)
                                Options: skip, overwrite, rename, ask

    Filtering:
        --include <patterns>    Only include files matching patterns (comma-separated)
                                Examples: "*.jpg,*.png", "photo*,video*",
        --exclude <patterns>    Exclude files matching patterns (comma-separated)
                                Examples: "*.tmp,*.log", "temp_*",

    Mode-Specific Options:
        Date mode:
            --date-source <type>     Date to use: modified, created, accessed (default: modified)
            --date-group <interval>  Grouping: daily, monthly, yearly (default: daily)

        Size mode:
            --size-mode <type>       Size grouping: category, exact, human (default: category)

        Type mode:
            --custom-types <pairs>   Custom extension mappings (colon-separated)
                                    Example: "jpg=photos:mp4=videos:txt=notes"

        Prefix mode:
            --prefix-length <num>    Number of characters for prefix (default: 1)
            --separator <char>       Split on separator instead of fixed length

    Logging:
        -l, --log <file>     Write log file
        --verbose            Show detailed progress
        --debug              Enable debug output

    Safety:
        --dry-run            Show what would happen without making changes
        -y, --yes            Skip confirmation prompts

    Compression:
        --compress <patterns> Compress matching destination folders after organizing
                             Format: tar.gz, tar.bz2, or zip (default: tar.gz)
                             Example: "jpg,png:tar.gz;pdf,doc:zip"

    Other:
        -h, --help           Show this help message
        -v, --version        Show version information

EXAMPLES:
    # Organize by extension (copy)
    $0 ~/Downloads ~/Organized -s ext

    # Organize by date, move files, use monthly grouping
    $0 ~/Downloads ~/Archived -s date --date-group monthly --move

    # Organize by file type, exclude temporary files
    $0 ~/Downloads ~/Sorted -s type --exclude "*.tmp,.DS_Store,Thumbs.db"

    # Organize by size category, only PDF and DOC files
    $0 ~/Documents ~/BySize -s size --include "*.pdf,*.doc*"

    # Dry run - see what would happen
    $0 ~/Pictures ~/Photos -s type --dry-run --verbose

    # Organize by first character of filename
    $0 ~/Music ~/Sorted -s prefix --prefix-length 1

    # Organize and compress image folders
    $0 ~/Photos ~/Photos_Archive -s type --compress "images,pictures:tar.gz"

EOF
}

# Print version
print_version() {
    echo "File Organiser v${VERSION}"
    echo "A robust bash file organization tool with multiple sorting modes."
}

# Check for help/version before parsing
check_quick_flags() {
    for arg in "$@"; do
        case "$arg" in
            -h|--help)
                print_usage
                exit 0
                ;;
            -v|--version)
                print_version
                exit 0
                ;;
        esac
    done
}

# Parse options and arguments
parse_options() {
    local src_dir=""
    local dest_dir=""
    local style="ext"
    local compress_args=""
    
    # Only process options we know about
    while [[ $# -gt 0 ]]; do
        case $1 in
            # Skip help/version (handled in check_quick_flags)
            -h|--help|-v|--version)
                shift
                ;;
            # Source and destination
            [^-]*)
                if [[ -z "$src_dir" ]]; then
                    src_dir="$1"
                elif [[ -z "$dest_dir" ]]; then
                    dest_dir="$1"
                else
                    log_error "Unexpected argument: $1"
                    print_usage
                    exit 1
                fi
                shift
                ;;
            
            # Help and version
            -h|--help)
                print_usage
                exit 0
                ;;
            -v|--version)
                print_version
                exit 0
                ;;
            
            # Mode
            -s|--style)
                style="$2"
                shift 2
                ;;
            
            # Recursive options
            -r|--recursive)
                options[recursive]="true"
                shift
                ;;
            -R|--no-recursive)
                options[recursive]="false"
                shift
                ;;
            
            # Operation
            -m|--move|-d|--delete)
                options[operation]="move"
                shift
                ;;
            -c|--copy)
                options[operation]="copy"
                shift
                ;;
            
            # Collision policy
            --collision)
                options[collision_policy]="$2"
                shift 2
                ;;
            
            # Filtering
            --include)
                options[include_patterns]="$2"
                shift 2
                ;;
            --exclude)
                options[exclude_patterns]="$2"
                shift 2
                ;;
            
            # Date-specific options
            --date-source)
                options[date_source]="$2"
                shift 2
                ;;
            --date-group)
                options[date_group]="$2"
                shift 2
                ;;
            
            # Size-specific options
            --size-mode)
                options[size_mode]="$2"
                shift 2
                ;;
            
            # Type-specific options
            --custom-types)
                options[custom_types]="$2"
                shift 2
                ;;
            
            # Prefix-specific options
            --prefix-length)
                options[prefix_length]="$2"
                shift 2
                ;;
            --separator)
                options[separator]="$2"
                shift 2
                ;;
            
            # Compression
            --compress)
                compress_args="$2"
                parse_compress_args "$compress_args"
                shift 2
                ;;
            
            # Logging
            -l|--log)
                options[logfile]="$2"
                shift 2
                ;;
            --verbose)
                options[verbose]="1"
                DEBUG=1
                shift
                ;;
            --debug)
                options[debug]="1"
                DEBUG=1
                shift
                ;;
            
            # Safety
            --dry-run)
                options[dry_run]="1"
                DRY_RUN=1
                shift
                ;;
            -y|--yes)
                QUIET=1
                shift
                ;;
            
            # Unknown option
            *)
                log_error "Unknown option: $1"
                print_usage
                exit 1
                ;;
        esac
    done
    
    # Validate source and destination
    if [[ -z "$src_dir" ]] || [[ -z "$dest_dir" ]]; then
        log_error "Both source and destination directories are required."
        print_usage
        exit 1
    fi
    
    # Validate mode
    if [[ ! "$style" =~ ^(ext|date|size|type|prefix)$ ]]; then
        log_error "Invalid mode: $style"
        log_error "Valid modes: ext, date, size, type, prefix"
        exit 1
    fi
    
    # Return values
    echo "$src_dir|$dest_dir|$style"
}

# Parse compression arguments
# Format: "pattern1,pattern2:format;pattern3:format"
parse_compress_args() {
    local args="$1"
    
    if [[ -z "$args" ]]; then
        return
    fi
    
    IFS=';' read -ra entries <<< "$args"
    for entry in "${entries[@]}"; do
        local patterns="${entry%%:*}"
        local format="${entry##*:}"
        
        if [[ -z "$format" ]]; then
            format="tar.gz"
        fi
        
        compress_targets+=("$patterns|$format")
        log_debug "Will compress folders matching: $patterns (format: $format)"
    done
}

# Validate all options
validate_options() {
    local style="$1"
    
    # Validate collision policy
    case "${options[collision_policy]}" in
        skip|overwrite|rename|ask)
            ;;
        *)
            log_error "Invalid collision policy: ${options[collision_policy]}"
            log_error "Valid policies: skip, overwrite, rename, ask"
            exit 1
            ;;
    esac
    
    # Validate date options
    case "${options[date_source]}" in
        modified|created|accessed)
            ;;
        *)
            log_error "Invalid date source: ${options[date_source]}"
            exit 1
            ;;
    esac
    
    case "${options[date_group]}" in
        daily|monthly|yearly)
            ;;
        *)
            log_error "Invalid date group: ${options[date_group]}"
            exit 1
            ;;
    esac
    
    # Validate size mode
    case "${options[size_mode]}" in
        category|exact|human)
            ;;
        *)
            log_error "Invalid size mode: ${options[size_mode]}"
            exit 1
            ;;
    esac
    
    # Validate prefix length
    if [[ ! "${options[prefix_length]}" =~ ^[0-9]+$ ]] || [[ "${options[prefix_length]}" -lt 1 ]]; then
        log_error "Prefix length must be a positive integer"
        exit 1
    fi
}

# Perform compression on target folders
perform_compression() {
    local dest_dir="$1"
    
    if [[ ${#compress_targets[@]} -eq 0 ]]; then
        return
    fi
    
    log_step "Performing compression..."
    
    for target in "${compress_targets[@]}"; do
        local patterns="${target%%:*}"
        local format="${target##*:}"
        
        IFS=',' read -ra pattern_list <<< "$patterns"
        
        # Find directories matching patterns
        while IFS= read -r -d '' folder; do
            local folder_name="$(basename "$folder")"
            local match=0
            
            for pattern in "${pattern_list[@]}"; do
                pattern="${pattern// /}"
                if [[ -n "$pattern" ]] && [[ "$folder_name" == $pattern ]]; then
                    match=1
                    break
                fi
            done
            
            if [[ "$match" -eq 1 ]]; then
                local output_file
                case "$format" in
                    tar.gz|tgz) output_file="${folder}.tar.gz" ;;
                    tar.bz2) output_file="${folder}.tar.bz2" ;;
                    zip) output_file="${folder}.zip" ;;
                    *) output_file="${folder}.tar.gz" ;;
                esac
                
                if compress_directory "$folder" "$output_file" "$format"; then
                    # Remove original folder after compression
                    if [[ "${DRY_RUN:-0}" != "1" ]]; then
                        log_info "Removing compressed folder: $folder"
                        rm -rf "$folder"
                    fi
                fi
            fi
        done < <(find "$dest_dir" -maxdepth 1 -type d -print0 2>/dev/null | grep -z -v "^$(printf '%s' "$dest_dir" | sed 's/[[\.*^$()+?{|\\]/\\&/g')$")
    done
}

# Confirm operation
confirm_operation() {
    local src_dir="$1"
    local dest_dir="$2"
    local style="$3"
    
    if [[ "${QUIET:-0}" == "1" ]] || [[ "${options[dry_run]}" == "1" ]]; then
        return 0
    fi
    
    echo ""
    echo "========================================"
    echo "  File Organiser v${VERSION}"
    echo "========================================"
    echo "Source directory:   $src_dir"
    echo "Destination:        $dest_dir"
    echo "Mode:               $style"
    echo "Operation:          ${options[operation]}"
    echo "Recursive:          ${options[recursive]}"
    echo "Collision policy:   ${options[collision_policy]}"
    if [[ -n "${options[include_patterns]}" ]]; then
        echo "Include patterns:   ${options[include_patterns]}"
    fi
    if [[ -n "${options[exclude_patterns]}" ]]; then
        echo "Exclude patterns:   ${options[exclude_patterns]}"
    fi
    if [[ "${options[dry_run]}" == "1" ]]; then
        echo -e "${COLOR_YELLOW}[DRY RUN MODE - No files will be changed]${COLOR_RESET}"
    fi
    echo "========================================"
    echo ""
    
    read -p "Do you want to proceed? [y/N] " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Operation cancelled by user."
        exit 0
    fi
}

# Main execution
main() {
    # Handle help/version first
    check_quick_flags "$@"
    
    local parsed="$(parse_options "$@")"
    local src_dir="${parsed%%|*}"
    local remainder="${parsed#*|}"
    local dest_dir="${remainder%%|*}"
    local style="${remainder##*|}"
    
    # Validate paths
    validate_path "$src_dir" "Source" || exit 1
    src_dir="$(sanitize_path "$src_dir")"
    
    # Check for recursive danger
    check_recursive_danger "$src_dir" "$dest_dir" || exit 1
    dest_dir="$(sanitize_path "$dest_dir")"
    
    # Validate options
    validate_options "$style"
    
    # Confirm operation
    confirm_operation "$src_dir" "$dest_dir" "$style"
    
    # Initialize
    stats_init
    create_dir_if_not_exists "$dest_dir"
    log_init "${options[logfile]}"
    
    log_step "Starting organization (mode: $style)..."
    
    # Run organization
    case "$style" in
        ext)
            organize_by_extension "$src_dir" "$dest_dir"
            ;;
        date)
            organize_by_date "$src_dir" "$dest_dir"
            ;;
        size)
            organize_by_size "$src_dir" "$dest_dir"
            ;;
        type)
            organize_by_type "$src_dir" "$dest_dir"
            ;;
        prefix)
            organize_by_prefix "$src_dir" "$dest_dir"
            ;;
    esac
    
    # Perform compression if requested
    perform_compression "$dest_dir"
    
    # Close logging
    log_close "${options[logfile]}"
    
    # Print report
    stats_print_report
    
    # Move log file to destination if specified
    if [[ -n "${options[logfile]}" ]] && [[ -f "${options[logfile]}" ]]; then
        mv "${options[logfile]}" "$dest_dir/"
        log_info "Log file moved to: $dest_dir/${options[logfile]}"
    fi
    
    log_info "File organisation complete!"
}

# Run main function
main "$@"