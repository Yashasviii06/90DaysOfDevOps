# no_shebang.sh - no shebang, uses bash-only [[ ]] syntax
name="DevOps"
if [[ $name == Dev* ]]; then
    echo "Matched: $name"
fi
