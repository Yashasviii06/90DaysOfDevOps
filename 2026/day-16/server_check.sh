#!/bin/bash
# server_check.sh - ask before checking a service's status

SERVICE="nginx"

read -p "Do you want to check the status of $SERVICE? (y/n): " choice

if [ "$choice" = "y" ] || [ "$choice" = "Y" ]; then
    echo "Checking $SERVICE..."
    systemctl status "$SERVICE" --no-pager | head -n 5

    if systemctl is-active --quiet "$SERVICE"; then
        echo "✅ $SERVICE is ACTIVE (running)"
    else
        echo "❌ $SERVICE is NOT active"
    fi
elif [ "$choice" = "n" ] || [ "$choice" = "N" ]; then
    echo "Skipped."
else
    echo "Invalid choice '$choice'. Please enter y or n."
    exit 1
fi
