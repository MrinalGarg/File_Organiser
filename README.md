# File Organiser 📁

A robust, modular Bash file organization tool with multiple sorting modes, advanced filtering, collision handling, and comprehensive reporting.

## Version

**2.0.0** - Complete rewrite with modular architecture and extensive features

## Features

### Organization Modes

- **Extension (`ext`)** - Sort files by their file extension (default)
- **Date (`date`)** - Sort files by creation/modification/access date
- **Size (`size`)** - Sort files by size category or exact size
- **Type (`type`)** - Sort files by MIME type category (images, videos, documents, etc.)
- **Prefix (`prefix`)** - Sort files by filename prefix or separator pattern

### Operations

- **Copy** - Copy files to destination while preserving originals (default)
- **Move** - Move files, removing from source

### Collision Handling

- **Rename** - Automatically rename conflicting files with a counter (default)
- **Skip** - Skip files that would cause conflicts
- **Overwrite** - Overwrite existing files in destination
- **Ask** - Prompt user for each collision

### Filtering

- **Include patterns** - Only process files matching patterns (comma-separated)
- **Exclude patterns** - Exclude files matching patterns (comma-separated)
- Supports wildcards (`*`, `?`) and substring matching

### Mode-Specific Options

#### Date Mode
- `--date-source` - Which date to use (modified, created, accessed)
- `--date-group` - Grouping interval (daily, monthly, yearly)

#### Size Mode
- `--size-mode` - Size categorization (category, exact, human)

#### Type Mode
- `--custom-types` - Custom extension to category mappings

#### Prefix Mode
- `--prefix-length` - Number of characters for prefix
- `--separator` - Split by separator instead of fixed length

### Additional Features

- **Dry-run mode** - Preview changes without affecting files
- **Verbose logging** - Detailed progress information
- **Log files** - Full operation logging
- **Compression** - Compress destination folders after organizing
- **Recursive/non-recursive** - Process entire trees or just top-level
- **Statistics** - Comprehensive reports on processed, skipped, and failed files
- **Safe path handling** - Prevents infinite recursion and validates paths

## Installation

1. Clone or download the repository
2. Make the script executable:
   ```bash
   chmod +x organiser.sh
   chmod +x tests/run_tests.sh
   ```

3. Optionally, add to PATH for system-wide access:
   ```bash
   export PATH="$PATH:/path/to/File_Organiser"
   ```

## Usage

### Basic Syntax

```bash
./organiser.sh <source_dir> <destination_dir> [MODE] [OPTIONS]
```

### Core Options

```
MODES:
  -s, --style <mode>     Organization mode (default: ext)
                         Options: ext, date, size, type, prefix

OPERATION:
  -c, --copy             Copy files (default)
  -m, --move             Move files (same as -d, --delete)
  -d, --delete           Alias for --move

RECURSIVE:
  -r, --recursive        Process recursively (default)
  -R, --no-recursive     Only top-level files

COLLISIONS:
  --collision <policy>   skip, overwrite, rename, ask (default: rename)

FILTERING:
  --include <patterns>   Include only matching files
  --exclude <patterns>   Exclude matching files

LOGGING:
  -l, --log <file>       Write log file
  --verbose              Show detailed progress
  --debug                Enable debug output

SAFETY:
  --dry-run              Preview without changes
  -y, --yes              Skip confirmation prompts

HELP:
  -h, --help             Show help
  -v, --version          Show version
```

## Examples

### Basic Organization

Sort by extension (copy mode):
```bash
./organiser.sh ~/Downloads ~/Organized
```

Sort by extension (move mode):
```bash
./organiser.sh ~/Downloads ~/Organized --move
```

### Using Different Modes

Organize by date with monthly grouping:
```bash
./organiser.sh ~/Downloads ~/Archived -s date --date-group monthly
```

Organize by MIME category:
```bash
./organiser.sh ~/Pictures ~/Photos -s type
```

Organize by size category:
```bash
./organiser.sh ~/Documents ~/BySize -s size
```

Organize by first character of filename:
```bash
./organiser.sh ~/Music ~/Sorted -s prefix --prefix-length 1
```

Organize by custom separator (e.g., photos named with underscore):
```bash
./organiser.sh ~/Photos ~/Categorized -s prefix --separator "_"
```

### Filtering Examples

Only organize image files:
```bash
./organiser.sh ~/Downloads ~/Images -s ext --include "*.jpg,*.png,*.gif,*.svg"
```

Exclude temporary files and system files:
```bash
./organiser.sh ~/Downloads ~/Cleaned -s ext --exclude "*.tmp,.DS_Store,Thumbs.db,*.log"
```

Organize PDF and DOC files by date:
```bash
./organiser.sh ~/Documents ~/Documents_Sorted -s date --include "*.pdf,*.docx,*.doc"
```

### Mode-Specific Examples

Organize by modified date with monthly grouping:
```bash
./organiser.sh ~/Downloads ~/ByMonth -s date --date-source modified --date-group monthly
```

Organize by exact size in bytes:
```bash
./organiser.sh ~/Downloads ~/ExactSize -s size --size-mode exact
```

Custom type mappings:
```bash
./organiser.sh ~/Downloads ~/Custom -s type --custom-types "raw=photos:arw=photos:mp4=office_videos:mov=office_videos"
```

### Safety and Testing

Dry run - see what will happen:
```bash
./organiser.sh ~/Downloads ~/Organized --dry-run --verbose
```

Verbose output with stats:
```bash
./organiser.sh ~/Downloads ~/Organized --verbose
```

### Logging

Generate a log file:
```bash
./organiser.sh ~/Downloads ~/Organized --log organization.log --verbose
```

### Compression

Compress organized image folders:
```bash
./organiser.sh ~/Photos ~/Photos_Archive -s type --compress "images,pictures:tar.gz"
```

Compress multiple folder types with different formats:
```bash
./organiser.sh ~/Downloads ~/Archive -s type --compress "images:tar.gz;videos:zip;documents:tar.bz2"
```

### Non-Recursive

Only organize files in source directory (no subdirectories):
```bash
./organiser.sh ~/Downloads ~/TopLevelOnly -R
```

### Collision Handling

Skip existing files:
```bash
./organiser.sh ~/Downloads ~/Organized --collision skip
```

Overwrite existing files (be careful!):
```bash
./organiser.sh ~/Downloads ~/Organized --collision overwrite
```

Prompt for each conflict:
```bash
./organiser.sh ~/Downloads ~/Organized --collision ask
```

## Architecture

The script is organized into modular components:

```
File_Organiser/
├── organiser.sh          # Main entry point and CLI
├── lib/
│   ├── common.sh         # Shared utilities and helper functions
│   └── modes/
│       ├── ext.sh        # Extension-based sorting
│       ├── date.sh       # Date-based sorting
│       ├── size.sh       # Size-based sorting
│       ├── type.sh       # Type-based sorting (MIME)
│       └── prefix.sh     # Prefix-based sorting
├── tests/
│   └── run_tests.sh      # Test suite
├── helpers/
│   └── reset.sh          # Directory reset/cleanup utility
└── README.md             # This file
```

### Module Descriptions

#### `lib/common.sh`

Core utility functions including:
- Path validation and sanitization
- Collision handling
- File operations (copy/move)
- Statistics tracking
- Logging (file and console)
- Compression utilities
- File type detection
- Size formatting
- Pattern matching

#### `lib/modes/*.sh`

Each mode module implements the `organize_by_<mode>` function:
- Accepts source, destination, and options
- Filters files based on patterns
- Categorizes files according to mode logic
- Executes file operations with collision handling
- Updates statistics

#### `tests/run_tests.sh`

Comprehensive test suite covering:
- Basic mode functionality
- Include/exclude filters
- Dry-run mode
- Move vs copy operations
- Recursive vs non-recursive
- Collision handling
- Logging functionality
- All organization modes

## Testing

Run the test suite:
```bash
./tests/run_tests.sh
```

The tests create temporary directories, run operations, and verify results. Tests cover:
- All organization modes
- Filtering options
- Collision handling strategies
- Dry-run mode
- Logging
- Statistics reporting

## Safety Features

### Path Validation
- Checks source directory exists and is readable
- Validates destination can be written to
- Prevents infinite recursion (destination as subdirectory of source)
- Sanitizes paths to prevent traversal attacks

### Dry-Run Mode
Preview all operations before execution with `--dry-run`. No files are modified in this mode.

### Collision Policies
Choose how to handle filename conflicts:
- `rename` - Safest, preserves all files
- `skip` - Conservative, keeps existing files
- `overwrite` - Destructive, replaces existing files
- `ask` - Interactive, decide per file

### Logging
Complete audit trail with `--log <file>`:
- Timestamp for each operation
- Source and destination paths
- Final report with statistics

## Output and Reports

After running, the script provides:

```
========================================
           ORGANISATION REPORT
========================================

SUMMARY
  Folders created/used: N
  Files processed: N
  Files skipped: N
  Files failed: N

BY CATEGORY
  pdf: N processed, N skipped, N failed
  jpg: N processed, N skipped, N failed
  ...

========================================
```

## Performance Tips

- Use non-recursive mode (`-R`) for large directories when only top-level files are needed
- Include/exclude patterns improve performance by reducing file processing
- Use exact or category-based compression for large archives

## Limitations

- Date detection varies by filesystem (creation date not always available)
- MIME type detection requires the `file` command; falls back to extension-based guessing
- Very large directory trees may take significant time
- Symbolic links are handled as regular files (targets are not followed)

## Requirements

- Bash 4.0 or higher
- Standard Unix utilities: `find`, `mkdir`, `cp`, `mv`, `stat`, `tar`, `zip`
- Optional: `file` command for accurate MIME type detection

## Troubleshooting

### Files not being organized
- Check file permissions
- Verify include/exclude patterns are correct
- Use `--verbose` to see what's happening

### Date mode not working
- Some filesystems don't support creation time
- Try `--date-source modified` instead

### Missing file types in type mode
- Install the `file` command: `sudo apt-get install file` (Debian/Ubuntu)
- Or define custom types with `--custom-types`

### Permission errors
- Ensure write permissions on destination directory
- Run with appropriate user permissions

## Contributing

Contributions are welcome! Areas for improvement:
- Additional organization modes
- More collision handling strategies
- Performance optimizations
- Additional compression formats
- Better error messages

## License

This project is provided as-is for personal and educational use.

## Changelog

### Version 2.0.0
- Complete modular rewrite
- Added date, size, type, and prefix organization modes
- Comprehensive filtering (include/exclude patterns)
- Multiple collision handling strategies
- Dry-run mode
- Detailed statistics and reporting
- Logging support
- Compression after organization
- Non-recursive mode option
- Custom type mappings
- Full test suite
- Improved error handling and path validation

### Previous Versions
- Basic extension-based organization
- Simple copy/move operations
- Basic collision renaming

## Authors

File Organiser v2.0 - A robust, modular Bash file organization tool.

## Support

For issues, questions, or contributions, please refer to the repository or documentation.