#!/bin/bash
#
# Guruji Chair Website - Backup Script
# Creates compressed backups of database and uploaded images
#

set -e

# Configuration
BACKUP_DIR="/backup/guruji"
DB_PATH="data/admin_data.db"
IMAGES_DIR="images"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="guruji_backup_$DATE"

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

echo "Starting backup of Guruji Chair website..."

# Create backup archive
tar -czf "$BACKUP_DIR/$BACKUP_NAME.tar.gz" \
    "$DB_PATH" \
    "$IMAGES_DIR" \
    2>/dev/null || {
        echo "Error creating backup archive"
        exit 1
    }

# Calculate size
BACKUP_SIZE=$(du -h "$BACKUP_DIR/$BACKUP_NAME.tar.gz" | cut -f1)

# Keep only last 30 days of backups
find "$BACKUP_DIR" -name "guruji_backup_*.tar.gz" -mtime +30 -delete

echo "Backup created successfully: $BACKUP_NAME.tar.gz"
echo "Backup size: $BACKUP_SIZE"
echo "Backup location: $BACKUP_DIR"

# Optional: Sync to remote storage
# if command -v rclone &> /dev/null; then
#     rclone copy "$BACKUP_DIR/$BACKUP_NAME.tar.gz" remote:backup/guruji/
#     echo "Backup synced to remote storage"
# fi

exit 0