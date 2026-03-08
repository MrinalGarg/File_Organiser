#!/bin/bash
# Test suite for File Organiser

set -euo pipefail

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Colors
readonly COLOR_RED='\033[0;31m'
readonly COLOR_GREEN='\033[0;32m'
readonly COLOR_YELLOW='\033[1;33m'
readonly COLOR_BLUE='\033[0;34m'
readonly COLOR_RESET='\033[0m'

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Test output functions
test_start() {
    echo -e "${COLOR_BLUE}[TEST]${COLOR_RESET} $1..."
    ((TESTS_RUN++))
}

test_pass() {
    echo -e "${COLOR_GREEN}[PASS]${COLOR_RESET} $1"
    ((TESTS_PASSED++))
}

test_fail() {
    echo -e "${COLOR_RED}[FAIL]${COLOR_RESET} $1"
    ((TESTS_FAILED++))
}

test_info() {
    echo -e "${COLOR_CYAN}[INFO]${COLOR_RESET} $1"
}

# Create temporary test directories
setup_test_env() {
    TEST_BASE=$(mktemp -d -t file_organiser_test_XXXXX)
    TEST_SOURCE="$TEST_BASE/source"
    TEST_DEST="$TEST_BASE/destination"
    
    mkdir -p "$TEST_SOURCE"
    mkdir -p "$TEST_DEST"
    
    test_info "Test environment: $TEST_BASE"
}

# Cleanup test environment
cleanup_test_env() {
    if [[ -n "${TEST_BASE:-}" ]] && [[ -d "$TEST_BASE" ]]; then
        rm -rf "$TEST_BASE"
    fi
}

# Create test fixtures
create_sample_files() {
    local dir="$1"
    
    # Create various file types
    touch "$dir/file1.txt"
    touch "$dir/file2.txt"
    touch "$dir/photo1.jpg"
    touch "$dir/photo2.png"
    touch "$dir/document.pdf"
    touch "$dir/spreadsheet.xlsx"
    touch "$dir/video.mp4"
    touch "$dir/archive.zip"
    touch "$dir/script.sh"
    touch "$dir/no_extension"
    
    # Create nested directory
    mkdir -p "$dir/subdir"
    touch "$dir/subdir/nested_file.txt"
    touch "$dir/subdir/nested_image.jpg"
    
    # Create files with prefixes
    touch "$dir/AAA_prefix.txt"
    touch "$dir BBB_prefix.txt"
    touch "$dir/CCC_prefix.jpg"
}

# Test: Extension mode basic
test_extension_mode_basic() {
    test_start "Extension mode - basic organization"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --yes -l test.log
    
    # Check that folders were created
    if [[ -d "$TEST_DEST/txt" ]] && [[ -d "$TEST_DEST/jpg" ]] && [[ -d "$TEST_DEST/pdf" ]]; then
        # Check that files were moved
        if [[ -f "$TEST_DEST/txt/file1.txt" ]] && [[ -f "$TEST_DEST/jpg/photo1.jpg" ]]; then
            test_pass "Extension mode basic"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Extension mode basic"
    cleanup_test_env
    return 1
}

# Test: Extension mode with include filter
test_extension_mode_include() {
    test_start "Extension mode - include filter"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser with include filter (only txt files)
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --include "*.txt" --yes
    
    # Check only txt folder exists and has files
    if [[ -d "$TEST_DEST/txt" ]] && ! [[ -d "$TEST_DEST/jpg" ]]; then
        if [[ -f "$TEST_DEST/txt/file1.txt" ]] && ! [[ -f "$TEST_DEST/jpg/photo1.jpg" ]]; then
            test_pass "Extension mode include filter"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Extension mode include filter"
    cleanup_test_env
    return 1
}

# Test: Extension mode with exclude filter
test_extension_mode_exclude() {
    test_start "Extension mode - exclude filter"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser with exclude filter (exclude jpg files)
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --exclude "*.jpg" --yes
    
    # Check txt files exist but jpg folder is empty or doesn't exist
    if [[ -d "$TEST_DEST/txt" ]] && [[ -f "$TEST_DEST/txt/file1.txt" ]]; then
        if ! [[ -f "$TEST_DEST/jpg/photo1.jpg" ]]; then
            test_pass "Extension mode exclude filter"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Extension mode exclude filter"
    cleanup_test_env
    return 1
}

# Test: Dry run mode
test_dry_run() {
    test_start "Dry run mode"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in dry-run mode
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --dry-run --yes
    
    # Check that source files still exist
    if [[ -f "$TEST_SOURCE/file1.txt" ]] && [[ -f "$TEST_SOURCE/photo1.jpg" ]]; then
        # Check that destination was not populated
        if ! [[ -f "$TEST_DEST/txt/file1.txt" ]]; then
            test_pass "Dry run mode"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Dry run mode"
    cleanup_test_env
    return 1
}

# Test: Move operation
test_move_operation() {
    test_start "Move operation"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser with move
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --move --yes
    
    # Check source files no longer exist
    if ! [[ -f "$TEST_SOURCE/file1.txt" ]]; then
        # Check dest files exist
        if [[ -f "$TEST_DEST/txt/non_extension" ]] && [[ -f "$TEST_DEST/txt/file2.txt" ]]; then
            test_pass "Move operation"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Move operation"
    cleanup_test_env
    return 1
}

# Test: Non-recursive mode
test_non_recursive() {
    test_start "Non-recursive mode"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in non-recursive mode
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --no-recursive --yes
    
    # Check that main level files were organized
    if [[ -f "$TEST_DEST/txt/file1.txt" ]]; then
        # Check that nested files were NOT organized
        if ! [[ -f "$TEST_DEST/txt/nested_file.txt" ]]; then
            test_pass "Non-recursive mode"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Non-recursive mode"
    cleanup_test_env
    return 1
}

# Test: Date mode
test_date_mode() {
    test_start "Date mode"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in date mode
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s date --yes
    
    # Check that date folders were created
    local date_folder=$(find "$TEST_DEST" -maxdepth 1 -type d | grep -E '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)
    
    if [[ -n "$date_folder" ]] && [[ -d "$date_folder" ]]; then
        # Check that files were moved
        if [[ -f "$date_folder/file1.txt" ]]; then
            test_pass "Date mode"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Date mode"
    cleanup_test_env
    return 1
}

# Test: Size mode
test_size_mode() {
    test_start "Size mode"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in size mode
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s size --yes
    
    # Check that size category folder was created
    if [[ -d "$TEST_DEST/tiny" ]] || [[ -d "$TEST_DEST/small" ]]; then
        # Check that files were moved
        if [[ -d "$TEST_DEST/tiny" ]] && [[ -f "$TEST_DEST/tiny/file1.txt" ]]; then
            test_pass "Size mode"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Size mode"
    cleanup_test_env
    return 1
}

# Test: Type mode
test_type_mode() {
    test_start "Type mode"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in type mode
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s type --yes
    
    # Check that type folders were created
    if [[ -d "$TEST_DEST/images" ]] || [[ -d "$TEST_DEST/text" ]]; then
        # Check that files were moved
        if [[ -d "$TEST_DEST/images" ]] && [[ -f "$TEST_DEST/images/photo1.jpg" ]]; then
            test_pass "Type mode"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Type mode"
    cleanup_test_env
    return 1
}

# Test: Prefix mode
test_prefix_mode() {
    test_start "Prefix mode"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in prefix mode
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s prefix --yes
    
    # Check that prefix folder was created (should be 'A' from AAA_prefix.txt)
    if [[ -d "$TEST_DEST/A" ]]; then
        # Check that file was moved
        if [[ -f "$TEST_DEST/A/AAA_prefix.txt" ]]; then
            test_pass "Prefix mode"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Prefix mode"
    cleanup_test_env
    return 1
}

# Test: Collision handling - rename
test_collision_rename() {
    test_start "Collision handling - rename"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Create a file in destination with same name
    mkdir -p "$TEST_DEST/txt"
    echo "existing content" > "$TEST_DEST/txt/file1.txt"
    
    # Run organiser
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --yes
    
    # Check that both files exist (original and renamed)
    if [[ -f "$TEST_DEST/txt/file1.txt" ]] && [[ -f "$TEST_DEST/txt/file1_1.txt" ]]; then
        test_pass "Collision handling - rename"
        cleanup_test_env
        return 0
    fi
    
    test_fail "Collision handling - rename"
    cleanup_test_env
    return 1
}

# Test: Collision handling - skip
test_collision_skip() {
    test_start "Collision handling - skip"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Create a file in destination with same name
    mkdir -p "$TEST_DEST/txt"
    echo "existing content" > "$TEST_DEST/txt/file1.txt"
    
    # Record original size
    local original_size=$(stat -c "%s" "$TEST_DEST/txt/file1.txt")
    
    # Run organiser with skip policy
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --collision skip --yes
    
    # Check that file was not overwritten (same size)
    local new_size=$(stat -c "%s" "$TEST_DEST/txt/file1.txt")
    if [[ "$original_size" -eq "$new_size" ]]; then
        test_pass "Collision handling - skip"
        cleanup_test_env
        return 0
    fi
    
    test_fail "Collision handling - skip"
    cleanup_test_env
    return 1
}

# Test: Logging
test_logging() {
    test_start "Logging functionality"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    local log_file="organizer_test.log"
    
    # Run organiser with logging
    bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext -l "$log_file" --yes
    
    # Check that log file exists in destination
    if [[ -f "$TEST_DEST/$log_file" ]]; then
        # Check that log contains entries
        if grep -q "Organisation Session:" "$TEST_DEST/$log_file"; then
            test_pass "Logging functionality"
            cleanup_test_env
            return 0
        fi
    fi
    
    test_fail "Logging functionality"
    cleanup_test_env
    return 1
}

# Test: Verbose mode
test_verbose_mode() {
    test_start "Verbose mode output"
    
    setup_test_env
    create_sample_files "$TEST_SOURCE"
    
    # Run organiser in verbose mode (capture output)
    local output
    output=$(bash "$PROJECT_ROOT/organiser.sh" "$TEST_SOURCE" "$TEST_DEST" -s ext --verbose --yes)
    
    # Check for verbose indicators in output
    if echo "$output" | grep -qE "\[INFO\]|\[DEBUG\]|\[STEP\]"; then
        test_pass "Verbose mode output"
        cleanup_test_env
        return 0
    fi
    
    test_fail "Verbose mode output"
    cleanup_test_env
    return 1
}

# Run all tests
run_all_tests() {
    echo ""
    echo "========================================"
    echo "     File Organiser Test Suite"
    echo "========================================"
    echo ""
    
    # Run smoke tests
    test_extension_mode_basic
    test_extension_mode_include
    test_extension_mode_exclude
    test_dry_run
    test_move_operation
    test_non_recursive
    test_date_mode
    test_size_mode
    test_type_mode
    test_prefix_mode
    test_collision_rename
    test_collision_skip
    test_logging
    test_verbose_mode
    
    # Print summary
    echo ""
    echo "========================================"
    echo "           TEST SUMMARY"
    echo "========================================"
    echo "Tests run:    $TESTS_RUN"
    echo -e "Passed:       ${COLOR_GREEN}$TESTS_PASSED${COLOR_RESET}"
    echo -e "Failed:       ${COLOR_RED}$TESTS_FAILED${COLOR_RESET}"
    echo "========================================"
    echo ""
    
    if [[ $TESTS_FAILED -eq 0 ]]; then
        echo -e "${COLOR_GREEN}All tests passed!${COLOR_RESET}"
        return 0
    else
        echo -e "${COLOR_RED}Some tests failed.${COLOR_RESET}"
        return 1
    fi
}

# Main
run_all_tests "$@"