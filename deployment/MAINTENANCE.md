################################################################################
# MATTERMOST MAINTENANCE & MONITORING COMMANDS
# For: Lexocrates Legal Services Pvt. Ltd. - msg.lexocrates.com
# Location: /opt/mattermost/MAINTENANCE.md
################################################################################

## Quick Reference

### Container Management
```bash
# Check container status
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml ps

# Start all containers
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml up -d

# Stop all containers
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml stop

# Restart all containers
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml restart

# Restart specific container
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml restart mattermost
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml restart postgres
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml restart nginx_mattermost

# Stop specific container
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml stop mattermost
```

### Logs & Diagnostics
```bash
# View Mattermost logs (latest 50 lines)
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml logs mattermost --tail=50

# View Mattermost logs (follow in real-time)
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml logs -f mattermost

# View PostgreSQL logs
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml logs postgres --tail=50

# View Nginx logs
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml logs nginx_mattermost --tail=50

# View detailed Nginx error log from container
cd /opt/mattermost && sudo docker exec nginx_mattermost cat /var/log/nginx/mm.error.log | tail -30

# Check Mattermost config errors
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 grep -i "error" /mattermost/logs/*.log | tail -20
```

### System Health Checks
```bash
# Check all container health
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml ps --format "table {{.Service}}\t{{.Status}}"

# Check Mattermost API health
curl -k https://msg.lexocrates.com/api/v4/system/ping

# Check database connectivity from Mattermost
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 \
  curl http://localhost:8065/api/v4/system/database_status

# Verify HTTPS connectivity and redirect
curl -v http://msg.lexocrates.com 2>&1 | grep -E "Location:|HTTP"

# Test DNS resolution
dig msg.lexocrates.com
nslookup msg.lexocrates.com

# Check container network connectivity
cd /opt/mattermost && sudo docker exec nginx_mattermost ping -c 2 mattermost
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 ping -c 2 postgres
```

### Port & Firewall Verification
```bash
# Check public port exposure (should only show 22, 80, 443)
sudo ss -tulpn | grep LISTEN

# Verify internal ports are NOT exposed
sudo ss -tulpn | grep -E '8065|5432' || echo "✓ No exposed internal ports"

# Check UFW firewall status
sudo ufw status verbose

# List UFW rules
sudo ufw show added
```

### SSL/HTTPS Certificate Management
```bash
# Check certificate expiry
openssl s_client -connect msg.lexocrates.com:443 -showcerts 2>/dev/null | \
  openssl x509 -noout -dates

# View certificate details
openssl s_client -connect msg.lexocrates.com:443 -showcerts 2>/dev/null | \
  openssl x509 -noout -text

# Check certificate from host
cd /opt/mattermost && openssl x509 -noout -dates -in volumes/web/cert/cert.pem

# View Nginx DH parameters size
openssl dhparam -in /opt/mattermost/nginx/dhparams4096.pem -text -noout | grep "Private-Key"

# Test HTTPS configuration quality
curl -v -k --tlsv1.3 https://msg.lexocrates.com 2>&1 | grep -E "SSL|TLS|certificate"
```

### Database Management
```bash
# Access PostgreSQL console
cd /opt/mattermost && sudo docker exec -it mattermost-postgres-1 \
  psql -U mmuser -d mattermost

# PostgreSQL commands (after accessing console):
# \dt - List all tables
# \l - List databases
# SELECT COUNT(*) FROM users; - Check user count
# \q - Exit

# Database size
cd /opt/mattermost && sudo docker exec mattermost-postgres-1 \
  psql -U mmuser -d mattermost -c "SELECT pg_size_pretty(pg_database_size('mattermost'));"

# Backup database manually
cd /opt/mattermost && sudo docker exec mattermost-postgres-1 \
  pg_dump -U mmuser -d mattermost -Fc > /tmp/mattermost_manual_backup.dump

# List database backups
pg_dump -U mmuser -d mattermost -Fc > /tmp/mattermost_manual_$(date +%Y%m%d).dump
```

### Disk Space & Resource Monitoring
```bash
# Check overall disk usage
df -h

# Check Mattermost directory size
du -sh /opt/mattermost

# Check backup directory size
du -sh /local-backups/mattermost

# Check Docker volumes usage
docker system df

# Monitor Docker resource usage
docker stats --no-stream

# Check container resource limits
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml ps --format "table {{.Service}}\t{{.MemUsage}}"
```

### Backup Operations
```bash
# Run manual backup
/opt/mattermost/backup-mattermost.sh

# List available backups
ls -lth /local-backups/mattermost/mattermost_backup_*

# Check backup size
du -sh /local-backups/mattermost/mattermost_backup_*

# View backup info
cat /local-backups/mattermost/mattermost_backup_LATEST_HERE/BACKUP_INFO.txt

# View backup logs
tail -50 /local-backups/mattermost/backup.log

# Restore from backup (interactive)
/opt/mattermost/restore-mattermost.sh

# Verify backup integrity
ls -R /local-backups/mattermost/mattermost_backup_LATEST_HERE/ | head -30
```

### File Storage & Uploads
```bash
# Check uploaded files directory
ls -lh /opt/mattermost/volumes/app/mattermost/data/

# Check total upload storage size
du -sh /opt/mattermost/volumes/app/mattermost/data

# Clean old files (if needed - backup first!)
find /opt/mattermost/volumes/app/mattermost/data -type f -mtime +30 -ls
```

### Mattermost Configuration
```bash
# View current Mattermost configuration
cat /opt/mattermost/.env | grep -v "^#" | grep -v "^$"

# View config.json (inside container)
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 cat /mattermost/config/config.json | jq . | head -50

# Edit environment variables (REQUIRES RESTART)
nano /opt/mattermost/.env
# Then restart: docker-compose restart mattermost

# View Mattermost version
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 mattermost version
```

### Plugin Management
```bash
# List installed plugins
ls -la /opt/mattermost/volumes/app/mattermost/plugins/

# Restart plugins service
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml exec mattermost \
  mattermost plugin list
```

### Performance & Optimization
```bash
# Check Mattermost metrics
curl -s http://localhost:8065/metrics | head -30

# Monitor real-time system resources
top -b -n 1 | head -20

# Check Linux load average
uptime

# Check memory usage in detail
free -h && echo "" && ps aux --sort=-%mem | head -10

# Check CPU usage per process
top -b -n 1 -o %CPU | head -15
```

### Email/SMTP Testing (after SMTP configuration)
```bash
# Test email configuration via Mattermost System Console
# Path: System Console > Notifications > Email > Test Connection

# Check if SMTP settings are configured
grep -i smtp /opt/mattermost/volumes/app/mattermost/config/config.json

# Test SMTP connectivity from container
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 \
  nc -zv smtppro.zoho.com 587
```

### Common Troubleshooting
```bash
# Check container restart history
sudo docker inspect mattermost-mattermost-1 | grep -A 5 RestartCount

# View Docker network
sudo docker network ls
sudo docker network inspect mattermost

# Check container logs with timestamps
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml logs --timestamps mattermost | tail -50

# Debug DNS resolution inside containers
cd /opt/mattermost && sudo docker exec nginx_mattermost nslookup mattermost
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 nslookup postgres

# Force restart and recreate containers
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml down
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml up -d
```

### Update Mattermost (Safe Procedure)
```bash
# 1. Backup current version
/opt/mattermost/backup-mattermost.sh

# 2. Update version in .env
nano /opt/mattermost/.env
# Change: MATTERMOST_IMAGE_TAG=X.Y.Z (check latest version)

# 3. Pull new image and restart
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml pull
cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml up -d

# 4. Wait for healthy status
sleep 30 && cd /opt/mattermost && sudo docker-compose -f docker-compose.yml -f docker-compose.nginx.yml ps

# 5. Verify accessibility
curl -k https://msg.lexocrates.com/api/v4/system/ping

# 6. Check if update successful
cd /opt/mattermost && sudo docker exec mattermost-mattermost-1 mattermost version
```

## Important Notes

### Production Best Practices
- Always backup before making changes
- Test email alerts after SMTP configuration
- Monitor disk space regularly (backups accumulate)
- Schedule monthly restore tests
- Keep SSL certificates current
- Review security settings quarterly
- Enable MFA for all admin accounts
- Disable public signup after initial setup

### Security Reminders
- Never share .env file or database passwords
- Keep system and Docker updated
- Only expose ports 22, 80, 443
- Enable UFW firewall logging
- Monitor failed login attempts
- Use strong admin passwords
- Enable audit logging

### Performance Considerations
- PostgreSQL memory limit: 16GB
- Mattermost memory limit: 4GB
- Monitor database query performance
- Archive old messages periodically
- Optimize image uploads
- Monitor WebSocket connections

## Emergency Procedures

### Mattermost Won't Start
```bash
# 1. Check logs
cd /opt/mattermost && sudo docker-compose logs mattermost --tail=100

# 2. Verify database is running
cd /opt/mattermost && sudo docker-compose ps postgres

# 3. If database error, check permissions
sudo chmod 777 /opt/mattermost/volumes/db/var/lib/postgresql/data

# 4. Force restart
cd /opt/mattermost && sudo docker-compose restart
```

### Database Corruption
```bash
# 1. Backup current state
/opt/mattermost/backup-mattermost.sh

# 2. Restart database
cd /opt/mattermost && sudo docker-compose restart postgres && sleep 30

# 3. If still corrupted, restore from backup
/opt/mattermost/restore-mattermost.sh
```

### SSL Certificate Issues
```bash
# 1. Check certificate validity
openssl x509 -noout -dates -in /opt/mattermost/volumes/web/cert/cert.pem

# 2. If expired or invalid, regenerate
cd /opt/mattermost/volumes/web/cert && \
  sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout key-no-password.pem -out cert.pem \
  -subj "/C=IN/ST=Gujarat/L=Vadodara/O=Lexocrates/CN=msg.lexocrates.com"

# 3. Restart Nginx
cd /opt/mattermost && sudo docker-compose restart nginx_mattermost
```

### Out of Disk Space
```bash
# 1. Check what's using space
du -sh /opt/mattermost/*
du -sh /local-backups/mattermost/*

# 2. Remove old backups
rm -rf /local-backups/mattermost/mattermost_backup_OLD_DATE

# 3. Clean Docker
docker system prune -a

# 4. Archive database (if needed)
# PostgreSQL automatic cleanup: VACUUM ANALYZE;
```

---
Last Updated: $(date)
Contact: it@lexocrates.com
Support Hours: Business hours IST
