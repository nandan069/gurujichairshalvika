# Setup complete production environment
# Run this script after deploying to server

#!/bin/bash
set -e

echo "=== Guruji Chair Production Setup ==="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)"
    exit 1
fi

# Install system dependencies
echo "Installing system packages..."
apt-get update
apt-get install -y python3 python3-pip python3-venv nginx sqlite3

# Create application directory
mkdir -p /var/www/html/guruji/data
mkdir -p /var/www/html/guruji/logs
mkdir -p /var/www/html/guruji/images

# Set permissions
chown -R www-data:www-data /var/www/html/guruji
chmod 750 /var/www/html/guruji/data
chmod 750 /var/www/html/guruji/logs

# Copy files (assuming already uploaded)
echo "Files should already be in place via SFTP"

# Create Python virtual environment
echo "Creating Python virtual environment..."
cd /var/www/html/guruji
python3 -m venv venv
source venv/bin/activate

# Install Python dependencies
echo "Installing Python dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Initialize database
echo "Initializing database..."
python init_db.py

# Set up systemd service
echo "Installing systemd service..."
cp guruji.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable guruji
systemctl start guruji

# Set up nginx
echo "Configuring Nginx..."
cp nginx.conf /etc/nginx/sites-available/guruji
ln -sf /etc/nginx/sites-available/guruji /etc/nginx/sites-enabled/guruji
rm -f /etc/nginx/sites-enabled/default
nginx -t && systemctl restart nginx

# Set up log rotation
echo "Configuring log rotation..."
cat > /etc/logrotate.d/guruji <<EOF
/var/www/html/guruji/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 640 www-data www-data
}
EOF

# Set up cron job for backups
echo "Setting up backup cron job..."
(crontab -l 2>/dev/null; echo "0 2 * * * /var/www/html/guruji/scripts/backup.sh >/dev/null 2>&1") | crontab -

echo ""
echo "=== Setup Complete! ==="
echo "Application URL: https://yourdomain.com"
echo "Admin panel: https://yourdomain.com/admin"
echo "Health check: https://yourdomain.com/health"
echo ""
echo "Next steps:"
echo "1. Configure your domain's A record to point to this server"
echo "2. Run: sudo certbot --nginx -d yourdomain.com -d www.yourdomain.com"
echo "3. View logs: sudo journalctl -u guruji -f"