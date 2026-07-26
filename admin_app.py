import os
import re
import logging
from datetime import datetime
from flask import Flask, render_template, request, redirect, url_for, flash, jsonify
from flask_sqlalchemy import SQLAlchemy
from flask_login import LoginManager, UserMixin, login_user, login_required, logout_user, current_user
from flask_wtf.csrf import CSRFProtect, generate_csrf
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address
from werkzeug.utils import secure_filename
from werkzeug.security import generate_password_hash, check_password_hash
from bs4 import BeautifulSoup
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Initialize Flask app
app = Flask(__name__, template_folder="cms/templates")
app.config['SECRET_KEY'] = os.environ.get('SECRET_KEY', 'default-dev-key-12345')

# Database configuration
basedir = os.path.abspath(os.path.dirname(__file__))
db_path = os.path.join(basedir, 'data', 'admin_data.db')
os.makedirs(os.path.join(basedir, 'data'), exist_ok=True)
app.config['SQLALCHEMY_DATABASE_URI'] = f'sqlite:///{db_path}'
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

# Upload configuration
app.config['UPLOAD_FOLDER'] = 'images'
app.config['ALLOWED_EXTENSIONS'] = {'png', 'jpg', 'jpeg', 'webp', 'gif'}
app.config['MAX_CONTENT_LENGTH'] = 16 * 1024 * 1024  # 16MB
os.makedirs(os.path.join(basedir, 'images'), exist_ok=True)

# Initialize extensions
db = SQLAlchemy(app)
csrf = CSRFProtect(app)
limiter = Limiter(
    key_func=get_remote_address,
    app=app,
    default_limits=["200 per day", "50 per hour"],
    storage_uri="memory://"
)

login_manager = LoginManager()
login_manager.init_app(app)
login_manager.login_view = 'login'

# Models
class User(UserMixin, db.Model):
    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(80), unique=True, nullable=False)
    password = db.Column(db.String(200), nullable=False)

class Product(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(200), nullable=False)
    slug = db.Column(db.String(200), unique=True, nullable=False)
    category = db.Column(db.String(100), nullable=False)
    price = db.Column(db.String(50), nullable=False)
    original_price = db.Column(db.String(50), nullable=True)
    description = db.Column(db.Text, nullable=False)
    key_features = db.Column(db.Text, nullable=True)
    image_main = db.Column(db.String(500), nullable=False)
    images_gallery = db.Column(db.Text, nullable=True) # Comma-separated paths
    is_featured = db.Column(db.Boolean, default=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

class Testimonial(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(100), nullable=False)
    role = db.Column(db.String(100), nullable=True)
    text = db.Column(db.Text, nullable=False)
    image = db.Column(db.String(500), nullable=True) # Path to avatar
    rating = db.Column(db.Integer, default=5)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

@login_manager.user_loader
def load_user(user_id):
    return User.query.get(int(user_id))

# Helper Functions
def allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in app.config['ALLOWED_EXTENSIONS']

def slugify(text):
    text = text.lower()
    text = re.sub(r'[^a-z0-9]+', '-', text)
    return text.strip('-')

def generate_static_files():
    """Generates product detail pages and updates index.html and products.html"""
    products = Product.query.order_by(Product.created_at.desc()).all()
    testimonials = Testimonial.query.order_by(Testimonial.created_at.desc()).all()

    products_dir = os.path.join(basedir, 'products')
    os.makedirs(products_dir, exist_ok=True)
    
    # 1. Generate Product Detail Pages
    for p in products:
        filename = f"{p.slug}.html"
        content = render_template('site/product_template.html', product=p, timestamp_iso=p.created_at.isoformat())
        with open(os.path.join(products_dir, filename), 'w', encoding='utf-8') as f:
            f.write(content)

    # 2. Update index.html
    update_main_pages(products, testimonials)

def update_main_pages(products, testimonials):
    pages = ['index.html', 'products.html']
    
    for page_name in pages:
        file_path = os.path.join(basedir, page_name)
        if not os.path.exists(file_path):
            continue
            
        with open(file_path, 'r', encoding='utf-8') as f:
            soup = BeautifulSoup(f.read(), 'html.parser')
            
        # Update Products Grid
        grid = soup.find('div', class_='products-grid')
        if grid:
            grid.clear()
            # On index, show only featured products
            if page_name == 'index.html':
                display_products = [p for p in products if p.is_featured][:6]
            else:
                display_products = products
            
            for p in display_products:
                card = soup.new_tag('div', attrs={'class': 'product-card reveal'})
                
                img_link = soup.new_tag('a', href=f'products/{p.slug}')
                img = soup.new_tag('img', src=p.image_main, alt=p.name, attrs={'loading': 'lazy', 'width': '600', 'height': '600'})
                img_link.append(img)
                
                card_img_div = soup.new_tag('div', attrs={'class': 'card-image'})
                card_img_div.append(img_link)
                card.append(card_img_div)
                
                card_body = soup.new_tag('div', attrs={'class': 'card-body'})
                cat_span = soup.new_tag('span', attrs={'class': 'card-category'})
                cat_span.string = p.category
                card_body.append(cat_span)
                
                title = soup.new_tag('h3', attrs={'class': 'card-title'})
                title.string = p.name
                card_body.append(title)
                
                view_btn = soup.new_tag('a', href=f'products/{p.slug}', attrs={'class': 'btn-view-detail'})
                view_btn.string = "View Details "
                arrow = soup.new_tag('span')
                arrow.string = "→"
                view_btn.append(arrow)
                card_body.append(view_btn)
                card.append(card_body)
                
                hover_info = soup.new_tag('div', attrs={'class': 'hover-info'})
                desc_p = soup.new_tag('p')
                desc_p.string = p.description[:100] + "..."
                hover_info.append(desc_p)
                hover_btn = soup.new_tag('a', href=f'products/{p.slug}', attrs={'class': 'btn-hover-detail'})
                hover_btn.string = "View Full Details →"
                hover_info.append(hover_btn)
                card.append(hover_info)
                
                grid.append(card)

        # Update Testimonials (only on index)
        if page_name == 'index.html':
            t_grid = soup.find('div', class_='testimonials-grid')
            if t_grid:
                t_grid.clear()
                for t in testimonials[:3]:
                    t_card = soup.new_tag('div', attrs={'class': 'testimonial-card reveal'})
                    
                    quote = soup.new_tag('div', attrs={'class': 'quote-icon'})
                    quote.string = '"'
                    t_card.append(quote)
                    
                    text_p = soup.new_tag('p', attrs={'class': 'testimonial-text'})
                    text_p.string = t.text
                    t_card.append(text_p)
                    
                    stars = soup.new_tag('div', attrs={'class': 'stars'})
                    stars.string = "★" * (t.rating or 5)
                    t_card.append(stars)
                    
                    author = soup.new_tag('div', attrs={'class': 'testimonial-author'})
                    avatar = soup.new_tag('div', attrs={'class': 'author-avatar'})
                    avatar.string = "".join([n[0] for n in t.name.split()])[:2].upper()
                    author.append(avatar)
                    
                    meta = soup.new_tag('div')
                    name_div = soup.new_tag('div', attrs={'class': 'author-name'})
                    name_div.string = t.name
                    meta.append(name_div)
                    if t.role:
                        role_div = soup.new_tag('div', attrs={'class': 'author-role'})
                        role_div.string = t.role
                        meta.append(role_div)
                    author.append(meta)
                    t_card.append(author)
                    
                    t_grid.append(t_card)

        with open(file_path, 'w', encoding='utf-8') as f:
            f.write(soup.prettify())

# Routes
@app.route('/admin/login', methods=['GET', 'POST'])
@limiter.limit("10 per minute")
def login():
    if current_user.is_authenticated:
        return redirect(url_for('dashboard'))
    if request.method == 'POST':
        user = User.query.filter_by(username=request.form.get('username')).first()
        if user and check_password_hash(user.password, request.form.get('password')):
            login_user(user)
            return redirect(url_for('dashboard'))
        flash('Invalid username or password', 'danger')
    return render_template('admin/login.html')

@app.route('/admin/logout')
@login_required
def logout():
    logout_user()
    return redirect(url_for('login'))

@app.route('/admin')
@login_required
def dashboard():
    products = Product.query.order_by(Product.created_at.desc()).all()
    testimonials = Testimonial.query.order_by(Testimonial.created_at.desc()).all()
    return render_template('admin/dashboard.html', products=products, testimonials=testimonials)

@app.route('/admin/product/add', methods=['GET', 'POST'])
@login_required
def add_product():
    if request.method == 'POST':
        name = request.form.get('name')
        category = request.form.get('category')
        price = request.form.get('price')
        original_price = request.form.get('original_price')
        description = request.form.get('description')
        key_features = request.form.get('key_features')
        
        # Handle Main Image
        image_main = request.files.get('image_main')
        if not image_main or not allowed_file(image_main.filename):
            flash('Main image is required and must be a valid format.', 'danger')
            return redirect(request.url)
        
        main_filename = secure_filename(f"{slugify(name)}_main.{image_main.filename.rsplit('.', 1)[1].lower()}")
        image_main.save(os.path.join(app.config['UPLOAD_FOLDER'], main_filename))
        
        # Handle Gallery Images
        gallery_paths = []
        gallery_images = request.files.getlist('gallery_images')
        for i, img in enumerate(gallery_images):
            if img and allowed_file(img.filename):
                fname = secure_filename(f"{slugify(name)}_{i}.{img.filename.rsplit('.', 1)[1].lower()}")
                img.save(os.path.join(app.config['UPLOAD_FOLDER'], fname))
                gallery_paths.append(f"images/{fname}")

        new_product = Product(
            name=name,
            slug=slugify(name),
            category=category,
            price=price,
            original_price=original_price,
            description=description,
            key_features=key_features,
            image_main=f"images/{main_filename}",
            images_gallery=",".join(gallery_paths),
            is_featured=request.form.get('is_featured') == 'on'
        )
        
        db.session.add(new_product)
        db.session.commit()
        
        try:
            generate_static_files()
            flash('Product added and website updated!', 'success')
        except Exception as e:
            logging.error(f"Error generating static files: {e}")
            flash('Product saved but failed to update website. Contact admin.', 'warning')
            
        return redirect(url_for('dashboard'))
    
    return render_template('admin/product_form.html')

@app.route('/admin/product/edit/<int:id>', methods=['GET', 'POST'])
@login_required
def edit_product(id):
    product = Product.query.get_or_404(id)
    if request.method == 'POST':
        product.name = request.form.get('name')
        product.category = request.form.get('category')
        product.price = request.form.get('price')
        product.original_price = request.form.get('original_price')
        product.description = request.form.get('description')
        product.key_features = request.form.get('key_features')
        
        # Handle Main Image (Optional in Edit)
        image_main = request.files.get('image_main')
        if image_main and allowed_file(image_main.filename):
            main_filename = secure_filename(f"{slugify(product.name)}_main.{image_main.filename.rsplit('.', 1)[1].lower()}")
            image_main.save(os.path.join(app.config['UPLOAD_FOLDER'], main_filename))
            product.image_main = f"images/{main_filename}"
        
        # Handle Gallery Images (Optional in Edit - Replaces existing)
        gallery_images = request.files.getlist('gallery_images')
        if gallery_images and any(img.filename for img in gallery_images):
            gallery_paths = []
            for i, img in enumerate(gallery_images):
                if img and allowed_file(img.filename):
                    fname = secure_filename(f"{slugify(product.name)}_{i}.{img.filename.rsplit('.', 1)[1].lower()}")
                    img.save(os.path.join(app.config['UPLOAD_FOLDER'], fname))
                    gallery_paths.append(f"images/{fname}")
            if gallery_paths:
                product.images_gallery = ",".join(gallery_paths)
        
        product.is_featured = request.form.get('is_featured') == 'on'

        db.session.commit()
        
        try:
            generate_static_files()
            flash('Product updated and website refreshed!', 'success')
        except Exception as e:
            logging.error(f"Error generating static files: {e}")
            flash('Product updated but failed to refresh website. Contact admin.', 'warning')
            
        return redirect(url_for('dashboard'))
    
    return render_template('admin/product_form.html', product=product)

@app.route('/admin/testimonial/add', methods=['GET', 'POST'])
@login_required
def add_testimonial():
    if request.method == 'POST':
        name = request.form.get('name')
        role = request.form.get('role')
        text = request.form.get('text')
        
        image_file = request.files.get('image')
        image_path = None
        if image_file and allowed_file(image_file.filename):
            fname = secure_filename(f"t_{slugify(name)}.{image_file.filename.rsplit('.', 1)[1].lower()}")
            image_file.save(os.path.join(app.config['UPLOAD_FOLDER'], fname))
            image_path = f"images/{fname}"

        new_t = Testimonial(
            name=name,
            role=role,
            text=text,
            image=image_path,
            rating=int(request.form.get('rating', 5))
        )
        db.session.add(new_t)
        db.session.commit()
        
        try:
            generate_static_files()
            flash('Testimonial added!', 'success')
        except Exception as e:
            flash('Testimonial saved but website update failed.', 'warning')
            
        return redirect(url_for('dashboard'))
    return render_template('admin/testimonial_form.html')

@app.route('/admin/testimonial/edit/<int:id>', methods=['GET', 'POST'])
@login_required
def edit_testimonial(id):
    t = Testimonial.query.get_or_404(id)
    if request.method == 'POST':
        t.name = request.form.get('name')
        t.role = request.form.get('role')
        t.text = request.form.get('text')
        t.rating = int(request.form.get('rating', 5))
        
        image_file = request.files.get('image')
        if image_file and allowed_file(image_file.filename):
            fname = secure_filename(f"t_{slugify(t.name)}.{image_file.filename.rsplit('.', 1)[1].lower()}")
            image_file.save(os.path.join(app.config['UPLOAD_FOLDER'], fname))
            t.image = f"images/{fname}"

        db.session.commit()
        
        try:
            generate_static_files()
            flash('Testimonial updated!', 'success')
        except Exception as e:
            flash('Testimonial updated but website update failed.', 'warning')
            
        return redirect(url_for('dashboard'))
    return render_template('admin/testimonial_form.html', testimonial=t)

@app.route('/admin/product/delete/<int:id>', methods=['POST'])
@login_required
def delete_product(id):
    product = Product.query.get_or_404(id)
    # Optional: Delete physical files? Better to keep them for safety.
    db.session.delete(product)
    db.session.commit()
    generate_static_files()
    flash('Product deleted!', 'success')
    return redirect(url_for('dashboard'))

@app.route('/admin/testimonial/delete/<int:id>', methods=['POST'])
@login_required
def delete_testimonial(id):
    t = Testimonial.query.get_or_404(id)
    db.session.delete(t)
    db.session.commit()
    generate_static_files()
    flash('Testimonial deleted!', 'success')
    return redirect(url_for('dashboard'))

@app.route('/health')
def health_check():
    return jsonify({"status": "healthy", "timestamp": datetime.utcnow().isoformat()}), 200

@app.route('/')
def home():
    return redirect(url_for('login'))

with app.app_context():
    db.create_all()
    # Create default admin if none exists
    admin_username = os.environ.get('ADMIN_USERNAME', 'admin')
    if not User.query.filter_by(username=admin_username).first():
        admin_password = os.environ.get('ADMIN_PASSWORD', 'admin123')
        hashed_pw = generate_password_hash(admin_password, method='pbkdf2:sha256')
        admin = User(username=admin_username, password=hashed_pw)
        db.session.add(admin)
        db.session.commit()
        print("============================")
        print("IMPORTANT: Default admin user created!")
        print(f"Username: {admin_username}")
        print(f"Password: {admin_password}")
        print("============================")

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=False)
