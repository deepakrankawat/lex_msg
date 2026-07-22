#!/bin/bash
################################################################################
# Mattermost Production Backup Script
# For: Lexocrates Legal Services Pvt. Ltd.
# Deployment: msg.lexocrates.com
# Location: /opt/mattermost/backup-mattermost.sh
################################################################################

set -e

# Configuration
BACKUP_DIR="/local-backups/mattermost"
MATTERMOST_DIR="/opt/mattermost"
POSTGRES_CONTAINER="mattermost-postgres-1"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="mattermost_backup_${TIMESTAMP}"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_NAME}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Main backup process
main() {
    log_info "Starting Mattermost backup: $BACKUP_NAME"
    
    # Create backup directory
    mkdir -p "$BACKUP_PATH"
    log_info "Backup directory created: $BACKUP_PATH"
    
    # Backup 1: PostgreSQL Database Dump
    log_info "Backing up PostgreSQL database..."
    mkdir -p "$BACKUP_PATH/database"
    
    sudo docker exec $POSTGRES_CONTAINER pg_dump -U mmuser -d mattermost -Fc > \
        "$BACKUP_PATH/database/mattermost_db.dump" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        log_info "✓ PostgreSQL database backed up"
        du -h "$BACKUP_PATH/database/mattermost_db.dump" | awk '{print "  Size: " $1}'
    else
        log_error "Failed to backup PostgreSQL database"
        return 1
    fi
    
    # Backup 2: Mattermost volumes
    log_info "Backing up Mattermost volumes..."
    mkdir -p "$BACKUP_PATH/volumes"
    
    sudo cp -r "$MATTERMOST_DIR/volumes/app/mattermost" "$BACKUP_PATH/volumes/" 2>/dev/null
    sudo cp -r "$MATTERMOST_DIR/volumes/web" "$BACKUP_PATH/volumes/" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        log_info "✓ Mattermost volumes backed up"
        du -sh "$BACKUP_PATH/volumes" | awk '{print "  Size: " $1}'
    else
        log_error "Failed to backup Mattermost volumes"
        return 1
    fi
    
    # Backup 3: Configuration files
    log_info "Backing up configuration files..."
    mkdir -p "$BACKUP_PATH/config"
    
    sudo cp "$MATTERMOST_DIR/.env" "$BACKUP_PATH/config/.env" 2>/dev/null
    sudo cp "$MATTERMOST_DIR/docker-compose.yml" "$BACKUP_PATH/config/" 2>/dev/null
    sudo cp "$MATTERMOST_DIR/docker-compose.nginx.yml" "$BACKUP_PATH/config/" 2>/dev/null
    sudo cp -r "$MATTERMOST_DIR/nginx" "$BACKUP_PATH/config/" 2>/dev/null
    
    if [ $? -eq 0 ]; then
        log_info "✓ Configuration files backed up"
    else
        log_error "Failed to backup configuration files"
        return 1
    fi
    
    # Backup 4: Create backup metadata
    log_info "Creating backup metadata..."
    cat > "$BACKUP_PATH/BACKUP_INFO.txt" << EOF
================================================================================
Mattermost Backup Information
================================================================================
Backup Date: $(date)
Backup Name: $BACKUP_NAME
Backup Location: $BACKUP_PATH

Deployment Details:
  Domain: msg.lexocrates.com
  Deployment Path: /opt/mattermost
  Organization: Lexocrates Legal Services Pvt. Ltd.

Contents:
  1. database/mattermost_db.dump - PostgreSQL database dump
  2. volumes/mattermost - Mattermost data, config, logs, plugins
  3. volumes/web - SSL certificates
  4. config/ - Docker Compose and Nginx configurations

Container Status at Backup Time:
$(sudo docker-compose -f "$MATTERMOST_DIR/docker-compose.yml" -f "$MATTERMOST_DIR/docker-compose.nginx.yml" ps 2>/dev/null)

System Status at Backup Time:
  Disk Usage: $(df -h / | tail -1 | awk '{print "Used: " $3 ", Available: " $4}')
  Memory: $(free -h | grep Mem | awk '{print "Used: " $3 ", Available: " $7}')
  
================================================================================
EOF
    
    log_info "✓ Backup metadata created"
    
    # Backup 5: Set permissions
    log_info "Setting backup permissions..."
    sudo chown -R ubuntu:ubuntu "$BACKUP_PATH"
    chmod -R 700 "$BACKUP_PATH"
    
    log_info "✓ Permissions set"
    
    # Final summary
    log_info "Backup completed successfully!"
    log_info "Backup size: $(du -sh "$BACKUP_PATH" | awk '{print $1}')"
    log_info "Location: $BACKUP_PATH"
    
    # Cleanup: Keep only last 7 backups
    log_info "Cleaning up old backups (keeping last 7)..."
    cd "$BACKUP_DIR"
    ls -td mattermost_backup_* 2>/dev/null | tail -n +8 | xargs -r rm -rf
    log_info "✓ Old backups cleaned up"
    
    return 0
}

# Run main function
if main; then
    exit 0
else
    log_error "Backup failed!"
    exit 1
fi
