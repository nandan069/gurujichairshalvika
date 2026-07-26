import os
from datetime import datetime

base_url = "https://gurujichair.in/"
root_dir = r"c:\Users\Anurag Singh\Downloads\website_scraper\guruji_chair"

html_files = [f for f in os.listdir(root_dir) if f.endswith(".html")]

sitemap_content = '<?xml version="1.0" encoding="UTF-8"?>\n'
sitemap_content += '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'

# Sort files to have index.html first, then others
html_files.sort()
if "index.html" in html_files:
    html_files.remove("index.html")
    html_files.insert(0, "index.html")

for file in html_files:
    if file == "index.html":
        loc = base_url
        priority = "1.0"
        changefreq = "daily"
    elif file.startswith("product_"):
        loc = base_url + file
        priority = "0.8"
        changefreq = "weekly"
    else:
        loc = base_url + file
        priority = "0.6"
        changefreq = "monthly"
    
    lastmod = datetime.now().strftime("%Y-%m-%d")
    
    sitemap_content += "  <url>\n"
    sitemap_content += f"    <loc>{loc}</loc>\n"
    sitemap_content += f"    <lastmod>{lastmod}</lastmod>\n"
    sitemap_content += f"    <changefreq>{changefreq}</changefreq>\n"
    sitemap_content += f"    <priority>{priority}</priority>\n"
    sitemap_content += "  </url>\n"

sitemap_content += "</urlset>"

with open(os.path.join(root_dir, "sitemap.xml"), "w", encoding="utf-8") as f:
    f.write(sitemap_content)

print("sitemap.xml generated successfully.")
