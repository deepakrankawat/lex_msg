#!/bin/bash
################################################################################
# Mattermost Production Restore Script
# For: Lexocrates Legal Services Pvt. Ltd.
# Deployment: msg.lexocrates.com
# Location: /opt/mattermost/restore-mattermost.sh
################################################################################

set -e

# Configuration
BACKUP_DIR="/local-backups/mattermost"
MATTERMOST_DIR="/opt/mattermost"
POSTGRES_CONTAINER="mattermost-postgres-1"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

log_prompt() {
    echo -e "${BLUE}[PROMPT]${NC} $1"
}

confirm() {
    local prompt="$1"
    local response
    read -p "$(echo -e ${BLUE})[CONFIRM]${NC} $prompt (yes/no): " response
    [[ "$response" == "yes" ]]
}

# Functions
list_backups() {
    log_info "Available backups:"
    echo ""
    ls -td "$BACKUP_DIR"/mattermost_backup_* 2>/dev/null | nl -v 1 -w 2 -s '. ' || {
        log_error "No backups found in $BACKUP_DIR"
        return 1
    }
}

select_backup() {
    local selected_backup
    read -p "Enter backup number to restore (or path): " selected_backup
    
    # If it's a number, convert to path
    if [[ "$selected_backup" =~ ^[0-9]+$ ]]; then
        selected_backup=$(ls -td "$BACKUP_DIR"/mattermost_backup_* 2>/dev/null | sed -n "${selected_backup}p")
    fi
    
    if [ ! -d "$selected_backup" ]; then
        log_error "Backup not found: $selected_backup"
        return 1
    fi
    
    echo "$selected_backup"
}

# Main restore process
main() {
    log_warn "=============================================="
    log_warn "MATTERMOST RESTORE PROCEDURE"
    log_warn "=============================================="
    log_warn "This will restore Mattermost from a backup."
    log_warn "Current data will be OVERWRITTEN!"
    log_warn "=============================================="
    echo ""
    
    # List available backups
    if ! list_backups; then
        return 1
    fi
    echo ""
    
    # Select backup
    BACKUP_PATH=$(select_backup) || return 1
    
    log_info "Selected backup: $BACKUP_PATH"
    echo ""
    
    # Show backup info
    if [ -f "$BACKUP_PATH/BACKUP_INFO.txt" ]; then
        log_info "Backup information:"
        cat "$BACKUP_PATH/BACKUP_INFO.txt" | head -20
        echo ""
    fi
    
    # Confirm restore
    if ! confirm "Are you sure you want to restore from this backup? This will overwrite current data!"; then
        log_warn "Restore cancelled"
        return 1
    fi
    
    log_warn "Starting restore process..."
    echo ""
    
    # Step 1: Stop containers
    log_info "Step 1: Stopping containers..."
    cd "$MATTERMOST_DIR"
    sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml stop
    log_info "✓ Containers stopped"
    echo ""
    
    # Step 2: Restore database
    log_info "Step 2: Restoring PostgreSQL database..."
    if [ -f "$BACKUP_PATH/database/mattermost_db.dump" ]; then
        # Delete current database
        sudo docker exec $POSTGRES_CONTAINER dropdb -U mmuser mattermost 2>/dev/null || true
        # Create new database
        sudo docker exec $POSTGRES_CONTAINER createdb -U mmuser mattermost
        # Restore from dump
        sudo docker exec -i $POSTGRES_CONTAINER pg_restore -U mmuser -d mattermost < \
            "$BACKUP_PATH/database/mattermost_db.dump" 2>/dev/null
        log_info "✓ PostgreSQL database restored"
    else
        log_error "Database backup not found"
        return 1
    fi
    echo ""
    
    # Step 3: Restore volumes
    log_info "Step 3: Restoring Mattermost volumes..."
    if [ -d "$BACKUP_PATH/volumes/mattermost" ]; then
        sudo rm -rf "$MATTERMOST_DIR/volumes/app/mattermost"
        sudo cp -r "$BACKUP_PATH/volumes/mattermost" "$MATTERMOST_DIR/volumes/app/"
        sudo chown -R 2000:2000 "$MATTERMOST_DIR/volumes/app/mattermost"
        sudo chmod -R 700 "$MATTERMOST_DIR/volumes/app/mattermost"
        log_info "✓ Mattermost data restored"
    else
        log_error "Mattermost volume backup not found"
        return 1
    fi
    echo ""
    
    # Step 4: Restore SSL certificates
    log_info "Step 4: Restoring SSL certificates..."
    if [ -d "$BACKUP_PATH/volumes/web" ]; then
        sudo rm -rf "$MATTERMOST_DIR/volumes/web"
        sudo cp -r "$BACKUP_PATH/volumes/web" "$MATTERMOST_DIR/volumes/"
        sudo chown -R ubuntu:ubuntu "$MATTERMOST_DIR/volumes/web"
        log_info "✓ SSL certificates restored"
    else
        log_warn "SSL certificate backup not found (will use existing)"
    fi
    echo ""
    
    # Step 5: Start containers
    log_info "Step 5: Starting containers..."
    cd "$MATTERMOST_DIR"
    sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml up -d
    sleep 10
    log_info "✓ Containers started"
    echo ""
    
    # Step 6: Verify restoration
    log_info "Step 6: Verifying restoration..."
    HEALTH=$(sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml ps | grep mattermost | grep healthy)
    
    if [ ! -z "$HEALTH" ]; then
        log_info "✓ Mattermost is healthy"
        log_info "✓ Restore completed successfully!"
        log_info "Access Mattermost at: https://msg.lexocrates.com"
    else
        log_error "Mattermost health check failed"
        log_error "Check logs with: docker-compose logs mattermost"
        return 1
    fi
    
    return 0
}

# Print usage
usage() {
    echo "Usage: $0"
    echo ""
    echo "This script will guide you through restoring Mattermost from a backup."
    echo ""
    echo "Location: /opt/mattermost/restore-mattermost.sh"
    echo "Backups stored in: /local-backups/mattermost"
    echo ""
}

# Run main function
if [ "$1" == "-h" ] || [ "$1" == "--help" ]; then
    usage
    exit 0
fi

if main; then
    exit 0
else
    log_error "Restore failed!"
    exit 1
fi
