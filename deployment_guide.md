# Guruji Chair Website - Simple Deployment Guide

Follow these easy steps to get your Guruji Chair website live on the internet.

## What You'll Need
- A credit/debit card to purchase the server
- About 30-45 minutes of time
- Basic computer skills (copy/paste, typing)

## Step 1: Buy Your Server (5 minutes)

1. Go to [GoDaddy VPS Hosting](https://www.godaddy.com/vps-hosting)
2. Click "Get Started"
3. Choose this plan:
   - **1 vCPU / 2GB RAM / 40GB NVMe SSD**
   - Price: Around ₹649/month (3-year term)
4. Configure your server:
   - Term: 36 Months (cheapest per month)
   - OS: **Ubuntu 24.04 LTS** (this is important!)
   - Control Panel: **"None"** (we don't need cPanel)
   - Add-ons: Skip everything (we'll get free SSL later)
5. Complete checkout
6. GoDaddy will email you:
   - Your server's IP address (like 123.45.67.89)
   - Username: usually "root"
   - Your password

## Step 2: Prepare Your Website Files on Your Computer (10 minutes)

1. Download the Guruji Chair website files (you should already have these)
2. Open the folder on your computer
3. Rename `.env.example` to `.env` (just remove the ".example" part)
4. Open the `.env` file in Notepad (Windows) or TextEdit (Mac)
5. Change these lines:
   ```
   SECRET_KEY=your-secret-key-here-change-this-in-production
   FLASK_ENV=production
   FLASK_DEBUG=0
   ```
   To:
   ```
   SECRET_KEY=your-really-long-random-secret-here-make-it-at-least-32-characters
   FLASK_ENV=production
   FLASK_DEBUG=0
   ```
   To make a secret key, you can use: `yourbirthdayyourdogname123!@#` (make it long and random)
6. Save and close the file
7. OPTIONAL: If you want to set your own admin username/password, also change:
   ```
   # ADMIN_USERNAME=
   # ADMIN_PASSWORD=
   ```
   To:
   ```
   ADMIN_USERNAME=yourname
   ADMIN_PASSWORD=yourstrongpassword
   ```
   (If you leave these blank, the system will create a random password for you and show it when you first start the app)

## Step 3: Connect to Your Server (5 minutes)

1. On Windows:
   - Press Windows key + R
   - Type: `cmd`
   - Press Enter
2. On Mac:
   - Open Applications → Utilities → Terminal
3. In the command window, type:
   ```
   ssh root@YOUR_IP_ADDRESS
   ```
   (Replace YOUR_IP_ADDRESS with the IP address GoDaddy emailed you)
4. Press Enter
5. Type your server password (you won't see anything as you type - this is normal)
6. Press Enter
7. You should now see something like: `root@your-server-name:~#`

## Step 4: Set Up the Server (10 minutes)

Copy and paste these commands one at a time, pressing Enter after each:

```
# Update the server
sudo apt update
sudo apt upgrade -y

# Install required software
sudo apt install python3 python3-pip python3-venv nginx -y

# Go to the website folder
cd /var/www/html

# Download the website files (you'll do this manually in next step)
# For now, just create the folder:
mkdir -p guruji
cd guruji

# Create required directories
mkdir -p data logs
chmod 750 data logs
```

## Step 5: Upload Your Website Files (5 minutes)

You need to get your website files from your computer to the server. Use FileZilla (free):

1. Download and install FileZilla: https://filezilla-project.org/
2. Open FileZilla
3. Fill in at the top:
   - Host: `sftp://YOUR_IP_ADDRESS`
   - Username: `root`
   - Password: your server password
   - Port: `22`
4. Click "Quickconnect"
5. On the left side (your computer), navigate to your guruji folder
6. On the right side (server), you should see `/var/www/html/guruji`
7. Select all files and folders on the left, right-click, and choose "Upload"
8. Wait for all files to upload (this may take a few minutes)

## Step 6: Install Python Dependencies (2 minutes)

In your SSH window (where you're connected to the server), run:

```
cd /var/www/html/guruji
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

## Step 7: Start the Website (1 minute)

Still in the SSH window:

```
# This will start the website and create the database
python admin_app.py

# You should see output like:
# ============================
# IMPORTANT: Default admin user created!
# Username: admin
# Password: xxxxxxxx
# ============================
```

**IMPORTANT**: If you see the admin credentials above, WRITE THEM DOWN! You'll need them to log in.

Press `Ctrl+C` to stop the app (we'll start it properly in the next step).

## Step 8: Make It Run Automatically (3 minutes)

We need to make the website run all the time, even when you close the SSH window.

Still in SSH:

```
# Copy the service file
sudo cp guruji.service /etc/systemd/system/

# Enable and start the service
sudo systemctl daemon-reload
sudo systemctl enable guruji
sudo systemctl start guruji

# Check if it's running
sudo systemctl status guruji
```

You should see "active (running)" in green.

## Step 9: Set Up Nginx Web Server (2 minutes)

Still in SSH:

```
# Copy our nginx configuration
sudo cp nginx.conf /etc/nginx/sites-available/guruji

# Enable our site and disable the default
sudo ln -sf /etc/nginx/sites-available/guruji /etc/nginx/sites-enabled/guruji
sudo rm -f /etc/nginx/sites-enabled/default

# Test the config and restart nginx
sudo nginx -t
sudo systemctl restart nginx
```

## Step 10: Get Free SSL Certificate (HTTPS) (3 minutes)

This makes your site show the padlock 🔒 in browsers:

```
# Install certbot
sudo apt install certbot python3-certbot-nginx -y

# Get the certificate (replace yourdomain.com with your actual domain)
sudo certbot --nginx -d yourdomain.com -d www.yourdomain.com
```

When prompted:
- Enter your email (for renewal notices)
- Agree to the terms
- Choose to redirect HTTP to HTTPS (select option 2)

## Step 11: Point Your Domain to the Server (if you have a domain)

If you bought a domain like `gurujichair.in` from GoDaddy:

1. Go to your GoDaddy account
2. Find your domain and click "DNS"
3. Find the "A Record" (it might say @ or yourdomain.com)
4. Click edit/pencil icon
5. Change the "Points to" field to your server's IP address
6. Save changes
7. Wait 5-30 minutes for it to propagate

## Step 12: Test Your Website! 🎉

Open a web browser and visit:
- Your website: `http://your-server-ip-address` or `http://yourdomain.com`
- Admin panel: `http://your-server-ip-address/admin` or `http://yourdomain.com/admin`

If you set up SSL in Step 10, use `https://` instead of `http://`.

To log in to the admin panel:
- Username: `admin` (or whatever you set in .env)
- Password: the password shown when you first ran `python admin_app.py` (or your custom one)

## Troubleshooting

**Website not loading?**
- Check if the service is running: `sudo systemctl status guruji`
- View logs: `sudo journalctl -u guruji -f`
- Check nginx: `sudo systemctl status nginx`
- Test nginx config: `sudo nginx -t`

**Can't connect via SSH?**
- Double-check your IP address and password
- Make sure port 22 is open in your GoDaddy firewall settings

**Images not showing?**
- Make sure you uploaded the images folder
- Check file permissions: `ls -la /var/www/html/guruji/images/`

**Need to restart the website?**
- `sudo systemctl restart guruji`

**Want to see error logs?**
- `sudo tail -f /var/www/html/guruji/logs/app.log`

## Maintenance Tips

- **Backup**: Run `sudo /var/www/html/guruji/scripts/backup.sh` to create a backup
- **Update**: To get new features, replace files and run `sudo systemctl restart guruji`
- **Renew SSL**: Certbot automatically renews, but you can test with `sudo certbot renew --dry-run`

## You're Done! 🎊

Your Guruji Chair website is now live and secure. Visitors can browse your products, and you can manage everything through the admin panel at `/admin`.

Remember to:
- Keep your server updated: `sudo apt update && sudo apt upgrade -y` (run monthly)
- Backup regularly: Run the backup script weekly
- Monitor logs occasionally: `sudo journalctl -u guruji -n 50`

Congratulations on your new website!