#!/bin/bash
# file_check.sh - check whether a file exists

read -p "Enter a filename: " filename

if [ -f "$filename" ]; then
    echo "✅ '$filename' exists."
    ls -l "$filename"
elif [ -d "$filename" ]; then
    echo "📁 '$filename' is a directory, not a regular file."
else
    echo "❌ '$filename' does not exist."
fi
