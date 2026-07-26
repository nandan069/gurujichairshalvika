# Guruji Chair — Architecture & Deployment

A high-performance hybrid e-commerce platform combining a secure Python (Flask) CMS with lightning-fast static HTML generation. Built for maximum SEO performance, premium user experience, and robust security.

## 🏗 System Architecture

*   **Frontend**: Pre-generated static HTML (Zero-latency delivery, maximum SEO)
*   **Backend/CMS**: Flask, SQLAlchemy, Flask-Login (Secure administrative control)
*   **Database**: SQLite (Dev) / PostgreSQL (Production)
*   **Infrastructure**: Nginx, Gunicorn, Systemd

## ✨ Core Capabilities

*   **Static Site Generation (SSG)**: Products added via the CMS instantly compile into static `.html` files.
*   **SEO & Conversion Optimized**: Pre-configured meta tags, Schema.org structured data, and micro-animations.
*   **Enterprise Security**: Role-based access, CSRF protection, PBKDF2-SHA256 password hashing.
*   **Asset Management**: Automated image validation, caching, and optimized delivery.

## 🚀 Quick Start (Development)

**1. Environment Setup**
```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
mkdir -p data logs images
cp .env.example .env
```

**2. Initialize System**
```bash
python admin_app.py
# Captures initial admin credentials from the output
```

**3. Access Dashboard**
Navigate to: `http://localhost:5000/admin`

## 🚢 Production Deployment

Designed for seamless deployment on VPS (Ubuntu/Debian) via Nginx and Gunicorn.

**1. System Dependencies**
```bash
sudo apt update && sudo apt install python3-venv nginx -y
```

**2. Nginx Configuration**
```bash
sudo cp nginx.conf /etc/nginx/sites-available/guruji
sudo ln -sf /etc/nginx/sites-available/guruji /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl restart nginx
```

**3. Systemd Service Activation**
```bash
sudo cp guruji.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now guruji
```

## 🔒 Security Posture

*   **Immutable Frontend**: Public site cannot be compromised via database injection.
*   **Hardened Headers**: Enforced `X-Frame-Options`, `X-Content-Type-Options`, `X-XSS-Protection`.
*   **Protected Assets**: `.htaccess` and `nginx.conf` explicitly deny access to `.env`, `/data/`, and `/instance/`.

---
*Proprietary system designed and maintained for Shalvika Living / Guruji Chair.*