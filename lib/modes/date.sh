#!/bin/bash
# Date-based file organization mode

# Date sorting mode
organize_by_date() {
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
    local date_source="${options[date_source]:-modified}"
    local date_group="${options[date_group]:-daily}"  # daily, monthly, yearly
    
    log_step "Organizing by date (group by $date_group, source: $date_source)..."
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
        local file_date=$(get_file_date "$file" "%Y-%m-%d %H:%M:%S" "$date_source")
        local category
        
        if [[ "$file_date" == "unknown_date" ]]; then
            category="unknown_date"
        else
            case "$date_group" in
                daily)
                    category=$(echo "$file_date" | cut -d' ' -f1)  # YYYY-MM-DD
                    ;;
                monthly)
                    category=$(echo "$file_date" | cut -d' ' -f1 | cut -d'-' -f1-2)  # YYYY-MM
                    ;;
                yearly)
                    category=$(echo "$file_date" | cut -d' ' -f1 | cut -d'-' -f1)  # YYYY
                    ;;
                *)
                    category=$(echo "$file_date" | cut -d' ' -f1)
                    ;;
            esac
        fi
        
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
    
    log_info "Date sorting complete. Processed $file_count files."
}