#!/bin/bash
# Type-based file organization mode (MIME category)

# Type sorting mode
organize_by_type() {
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
    local custom_types="${options[custom_types]:-}"
    
    log_step "Organizing by file type (MIME category)..."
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
        local extension="${file##*.}"
        
        # Check for custom type mappings first
        if [[ -n "$custom_types" ]]; then
            local found_custom=0
            while IFS='=' read -r custom_ext custom_cat; do
                custom_ext="${custom_ext// /}"
                if [[ "$(echo "$extension" | tr '[:upper:]' '[:lower:]')" == "$(echo "$custom_ext" | tr '[:upper:]' '[:lower:]')" ]]; then
                    category="$custom_cat"
                    found_custom=1
                    break
                fi
            done <<< "$custom_types"
            
            if [[ "$found_custom" -eq 0 ]]; then
                category=$(get_file_category "$file")
            fi
        else
            category=$(get_file_category "$file")
        fi
        
        [[ -z "$category" ]] && category="unknown"
        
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
    
    log_info "Type sorting complete. Processed $file_count files."
}