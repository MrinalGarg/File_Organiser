#!/bin/bash
# Directory Reset/Cleanup Utility for File Organiser Tests
# SAFETY: This utility requires explicit source and destination paths

set -euo pipefail

# Colors
readonly COLOR_RED='\033[0;31m'
readonly COLOR_GREEN='\033[0;32m'
readonly COLOR_YELLOW='\033[1;33m'
readonly COLOR_CYAN='\033[0;36m'
readonly COLOR_RESET='\033[0m'

# Print usage
print_usage() {
    cat << EOF
Directory Reset Utility
Safely reset test directories for File Organiser.

USAGE:
    $0 [OPTIONS] <source_path> <destination_path>

OPTIONS:
    -h, --help          Show this help message
    -c, --confirm       Skip confirmation prompt
    -v, --verbose       Show detailed operations

DESCRIPTION:
    This utility safely resets test directories by:
    1. Removing the destination directory entirely
    2. Recreating the destination directory

    SAFETY WARNINGS:
    - Only operates on directories that include "test" in the path
    - Requires explicit paths (no wildcards)
    - Prompts for confirmation unless --confirm is used
    - Does NOT touch source directory

EXAMPLES:
    # Reset test directories
    $0 ~/Downloads/test_source ~/Downloads/test_dest

    # Reset without confirmation
    $0 --confirm ./test_dir1 ./test_dest

    # Verbose output
    $0 --verbose --confirm ./test_source ./test_dest

EOF
}

# Log functions
log_info() {
    echo -e "${COLOR_GREEN}[INFO]${COLOR_RESET} $*"
}

log_warn() {
    echo -e "${COLOR_YELLOW}[WARN]${COLOR_RESET} $*"
}

log_error() {
    echo -e "${COLOR_RED}[ERROR]${COLOR_RESET} $*"
}

log_verbose() {
    if [[ "${VERBOSE:-0}" == "1" ]]; then
        echo -e "${COLOR_CYAN}[VERBOSE]${COLOR_RESET} $*"
    fi
}

# Validate path is safe
validate_safe_path() {
    local path="$1"
    
    # Path must not be empty
    if [[ -z "$path" ]]; then
        return 1
    fi
    
    # Reject wildcard characters
    if [[ "$path" == *"*"* ]] || [[ "$path" == *"?"* ]]; then
        log_error "Path contains wildcards: $path"
        return 1
    fi
    
    # Path must be absolute or relative to current directory
    if [[ "$path" == ~* ]]; then
        path="$HOME/${path#~}"
    fi
    
    # Safety check: path should contain "test" to avoid accidental deletion
    # This can be overridden with FORCE_UNSAFE=1 environment variable
    if [[ ! "$path" =~ test ]] && [[ "${FORCE_UNSAFE:-0}" != "1" ]]; then
        log_error "Path must contain 'test' to be considered safe for reset."
        log_error "Path: $path"
        log_error "This is a safety measure to prevent accidental data loss."
        log_error "To bypass, set FORCE_UNSAFE=1 (not recommended)."
        return 1
    fi
    
    # Reject system directories
    local system_dirs=("/" "/home" "/usr" "/var" "/etc" "/bin" "/sbin" "/lib" "/opt")
    for sys_dir in "${system_dirs[@]}"; do
        if [[ "$(readlink -f "$path")" == "$sys_dir" ]]; then
            log_error "Cannot reset system directory: $path"
            return 1
        fi
    done
    
    return 0
}

# Reset destination directory
reset_destination() {
    local dest_path="$1"
    
    # Check if destination exists
    if [[ -d "$dest_path" ]]; then
        log_verbose "Removing existing destination: $dest_path"
        rm -rf "$dest_path"
        log_info "Removed: $dest_path"
    else
        log_verbose "Destination does not exist: $dest_path"
    fi
    
    # Create fresh destination
    mkdir -p "$dest_path"
    log_info "Created new directory: $dest_path"
}

# Confirm operation
confirm_reset() {
    if [[ "${CONFIRM:-0}" == "1" ]]; then
        return 0
    fi
    
    echo ""
    echo -e "${COLOR_RED}========================================${COLOR_RESET}"
    echo -e "${COLOR_YELLOW}  WARNING: About to reset directories${COLOR_RESET}"
    echo -e "${COLOR_RED}========================================${COLOR_RESET}"
    echo "Destination will be REMOVED and recreated:"
    echo "  $dest_path"
    echo ""
    echo "Source directory will NOT be touched:"
    echo "  $src_path"
    echo ""
    echo -e "${COLOR_RED}This action cannot be undone!${COLOR_RESET}"
    echo ""
    
    read -p "Do you want to proceed? [yes/NO]: " response
    response="$(echo "$response" | tr '[:upper:]' '[:lower:]')"
    
    if [[ "$response" == "yes" ]]; then
        return 0
    else
        log_info "Operation cancelled by user."
        exit 0
    fi
}

# Parse arguments
parse_args() {
    CONFIRM=0
    VERBOSE=0
    src_path=""
    dest_path=""
    
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help)
                print_usage
                exit 0
                ;;
            -c|--confirm)
                CONFIRM=1
                shift
                ;;
            -v|--verbose)
                VERBOSE=1
                shift
                ;;
            -*)
                log_error "Unknown option: $1"
                print_usage
                exit 1
                ;;
            *)
                if [[ -z "$src_path" ]]; then
                    src_path="$1"
                elif [[ -z "$dest_path" ]]; then
                    dest_path="$1"
                else
                    log_error "Too many arguments"
                    print_usage
                    exit 1
                fi
                shift
                ;;
        esac
    done
    
    if [[ -z "$src_path" ]] || [[ -z "$dest_path" ]]; then
        log_error "Both source and destination paths are required"
        print_usage
        exit 1
    fi
}

# Main execution
main() {
    parse_args "$@"
    
    # Expand home directory
    src_path="${src_path/#\~/$HOME}"
    dest_path="${dest_path/#\~/$HOME}"
    
    # Get absolute paths
    src_path="$(cd "$(dirname "$src_path")" 2>/dev/null && pwd)/$(basename "$src_path")"
    dest_path="$(cd "$(dirname "$dest_path")" 2>/dev/null && pwd)/$(basename "$dest_path")"
    
    # Validate paths
    if ! validate_safe_path "$src_path"; then
        exit 1
    fi
    
    if ! validate_safe_path "$dest_path"; then
        exit 1
    fi
    
    # Validate source exists
    if [[ ! -d "$src_path" ]]; then
        log_error "Source directory does not exist: $src_path"
        exit 1
    fi
    
    # Confirm operation
    confirm_reset
    
    # Perform reset
    log_info "Starting directory reset..."
    log_verbose "Source: $src_path"
    log_verbose "Destination: $dest_path"
    
    reset_destination "$dest_path"
    
    log_info "Reset complete!"
    echo ""
    echo "Directories ready for testing:"
    echo "  Source:      $src_path"
    echo "  Destination: $dest_path"
}

# Run main
main "$@"