# File_Organiser

A flexible Bash script for organizing files by extension or creation date.

## Features

- Organize files by file extension or by creation date
- Delete original files after organizing (optional)
- Exclude specific file types or directories
- Generate a log file of all file operations
- Compress files of specific extensions into tar.gz archives

## Usage

```bash
bash organiser.sh <srcdir> <destdir> [options]
```

### Required Arguments

- `srcdir` - Source directory containing files to organize
- `destdir` - Destination directory where organized files will be placed

### Options

- `-s <style>` - Specify organization style: `ext` (default) or `date`
- `-d` - Delete original files after organizing
- `-e <excludes>` - Exclude file types or directories (comma-separated)
- `-l <logfile>` - Generate a log file with the specified name
- `-c <extension>` - Compress all files together with a particular extension
- `-H` - Print 'Hello' and exit

## Examples

### Basic Usage - Organize by Extension

```bash
bash organiser.sh ~/Downloads ~/Organized
```

### Organize by Date

```bash
bash organiser.sh ~/Downloads ~/Organized -s date
```

### Exclude File Types

```bash
bash organiser.sh ~/Downloads ~/Organized -e pdf,txt,jpg
```

### Generate Log File

```bash
bash organiser.sh ~/Downloads ~/Organized -l operations.log
```

### Delete Original Files

```bash
bash organiser.sh ~/Downloads ~/Organized -d
```

### Compress Specific Extensions

```bash
bash organiser.sh ~/Downloads ~/Organized -c pdf
```

### Print Hello Message

```bash
bash organiser.sh -H
```

Note: The `-H` flag prints "Hello" and exits immediately without requiring source or destination directory arguments. No file organization is performed when this flag is used.

## Output Summary

After running the script, you will see a summary including:
- Number of folders created
- Number of files transferred
- File count per folder