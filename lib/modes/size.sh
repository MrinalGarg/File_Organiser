#!/bin/bash
# Size-based file organization mode

# Size sorting mode
organize_by_size() {
    local src_dir="$1"
    local dest_dir="$2"
    
    # Use global options array (defined in organiser.sh)
    local recursive="${options[recursive]:-true}"
    local operation="${options[operation]:-copy}"
    local collision_policy="${options[collision_policy]:-rename}"
    local include_patterns="${options[include_patterns]:-}"
    local exclude_patterns="${options[exclude_patterns]:-}"
    local logfile="${options[logfile]:-}"
    local dry_run="${options[dry_run]:-0}"
    local size_mode="${options[size_mode]:-category}"  # category, exact, custom
    
    log_step "Organizing by size (mode: $size_mode)..."
    log_info "Source: $src_dir"
    log_info "Destination: $dest_dir"
    log_info "Recursive: $recursive"
    log_info "Operation: $operation"
    log_info "Collision policy: $collision_policy"
    
    local find_cmd="find \"$src_dir\" -type f"
    if [[ "$recursive" != "true" ]]; then
        find_cmd="find \"$src_dir\" -maxdepth 1 -type f"
    fi
    
    local file_count=0
    
    while IFS= read -r -d '' file; do
        if ! should_process_file "$file" "$include_patterns" "$exclude_patterns"; then
            continue
        fi
        
        local filename="$(basename "$file")"
        local category
        local bytes
        
        bytes=$(stat -c "%s" "$file" 2>/dev/null) || bytes=$(wc -c < "$file" 2>/dev/null) || bytes=0
        
        case "$size_mode" in
            category)
                category=$(get_size_category "$bytes")
                ;;
            exact)
                # Group by exact size in KB
                category="${bytes}_bytes"
                ;;
            human)
                category=$(get_human_size "$bytes")
                ;;
        esac
        
        local dest_path="$dest_dir/$category/$filename"
        
        if copy_or_move_file "$file" "$dest_path" "$operation" "$collision_policy"; then
            ((file_count++))
            stats_record_folder "$category"
            stats_record_file "$category" "processed"
            log_action "$logfile" "$operation" "$file" "$dest_path"
        else
            stats_record_file "$category" "failed"
        fi
        
    done < <(eval "$find_cmd" -print0 2>/dev/null)
    
    log_info "Size sorting complete. Processed $file_count files."
}