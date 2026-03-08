#!/bin/bash
# Prefix-based file organization mode

# Prefix sorting mode
organize_by_prefix() {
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
    local prefix_length="${options[prefix_length]:-1}"
    local separator="${options[separator]:-}"
    
    log_step "Organizing by prefix (length: $prefix_length, separator: '${separator}')..."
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
        local prefix
        
        # Extract prefix based on configuration
        if [[ -n "$separator" ]]; then
            # Split by separator and take first part
            prefix="${filename%%"$separator"*}"
            [[ -z "$prefix" ]] && prefix="no_prefix"
        else
            # Take first N characters
            prefix="${filename:0:$prefix_length}"
            [[ -z "$prefix" ]] && prefix="no_prefix"
        fi
        
        # Sanitize prefix (remove unsafe characters)
        prefix=$(echo "$prefix" | sed 's/[^a-zA-Z0-9_-]/_/g')
        [[ -z "$prefix" ]] && prefix="no_prefix"
        
        local dest_path="$dest_dir/$prefix/$filename"
        
        if copy_or_move_file "$file" "$dest_path" "$operation" "$collision_policy"; then
            ((file_count++))
            stats_record_folder "$prefix"
            stats_record_file "$prefix" "processed"
            log_action "$logfile" "$operation" "$file" "$dest_path"
        else
            stats_record_file "$prefix" "failed"
        fi
        
    done < <(eval "$find_cmd" -print0 2>/dev/null)
    
    log_info "Prefix sorting complete. Processed $file_count files."
}