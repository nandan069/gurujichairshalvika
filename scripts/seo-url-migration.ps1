# =============================================================================
# SEO-Friendly URL Migration Script for GurujiChair.in
# =============================================================================
# This script:
# 1. Creates a products/ directory
# 2. Copies product files with clean names (underscore removed, truncations fixed)
# 3. Updates ALL internal links across ALL HTML files
# 4. Updates canonical URLs, OG URLs, Twitter URLs
# 5. Updates sitemap.xml
# 6. Adds 301 redirects to .htaccess and nginx.conf
# 7. Updates the CMS template
# =============================================================================

$projectDir = "c:\Users\Anurag Singh\OneDrive\Documents\guruji_chair"

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "SEO URL Migration - GurujiChair.in" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# ---- PHASE 1: Create products/ directory and copy files ----
Write-Host "`n[PHASE 1] Creating products/ directory and copying files..." -ForegroundColor Yellow

$productsDir = Join-Path $projectDir "products"
if (-not (Test-Path $productsDir)) {
    New-Item -ItemType Directory -Path $productsDir | Out-Null
    Write-Host "  Created: products/" -ForegroundColor Green
}

# Define the truncated slug mapping (old truncated slug -> new full slug)
$truncatedSlugs = @{
    "designer-wooden-guruji-chair-design-in-royal-white-gold-fini" = "designer-wooden-guruji-chair-design-in-royal-white-gold-finish"
    "lion-handle-chair-in-wood-for-guruji-royal-handcrafted-singh" = "lion-handle-chair-in-wood-for-guruji-royal-handcrafted-singhasan"
    "wooden-handcrafted-design-guruji-chair-a-symbol-of-divine-ro" = "wooden-handcrafted-design-guruji-chair-a-symbol-of-divine-royalty"
    "wooden-handcrafted-king-chair-in-teak-wood-with-gold-deco-pa" = "wooden-handcrafted-king-chair-in-teak-wood-with-gold-deco-paint"
    "traditional-wooden-guruji-chair-singhasan-in-teak-wood-with" = "traditional-wooden-guruji-chair-singhasan-in-teak-wood-with-lion-handles"
    "premium-guruji-singhasan-design-with-lion-carving-by-saharan" = "premium-guruji-singhasan-design-with-lion-carving-by-saharanpur-artisians"
    "guru-maharaj-ji-chair-in-gold-polish-handcrafted-by-shalvika" = "guru-maharaj-ji-chair-in-gold-polish-handcrafted-by-shalvika-living"
    "wooden-guruji-chair-with-lion-faces-in-teak-wood-red-velvet" = "wooden-guruji-chair-with-lion-faces-in-teak-wood-red-velvet"
    "wooden-guruji-singhasan-with-lion-design-for-divine-spaces" = "wooden-guruji-singhasan-with-lion-design-for-divine-spaces"
}

# Get all product files
$productFiles = Get-ChildItem -Path $projectDir -Name "product_*.html"
$fileMapping = @{} # old reference -> new reference (for link replacement)

foreach ($file in $productFiles) {
    # Extract slug: remove "product_" prefix and ".html" suffix
    $oldSlug = $file -replace '^product_', '' -replace '\.html$', ''
    
    # Check if this slug needs truncation fix
    $newSlug = $oldSlug
    if ($truncatedSlugs.ContainsKey($oldSlug)) {
        $newSlug = $truncatedSlugs[$oldSlug]
    }
    
    $newFileName = "$newSlug.html"
    $oldRef = "product_$oldSlug"
    
    # Store mapping: product_old-slug -> products/new-slug  (without .html for both href and URL patterns)
    $fileMapping[$oldRef] = "products/$newSlug"
    
    # Copy file to products/ directory with new name
    $srcPath = Join-Path $projectDir $file
    $destPath = Join-Path $productsDir $newFileName
    Copy-Item -Path $srcPath -Destination $destPath -Force
    
    if ($oldSlug -ne $newSlug) {
        Write-Host "  Copied + Fixed: $file -> products/$newFileName" -ForegroundColor Green
    } else {
        Write-Host "  Copied: $file -> products/$newFileName" -ForegroundColor Gray
    }
}

Write-Host "  Total product files migrated: $($productFiles.Count)" -ForegroundColor Cyan

# ---- PHASE 2 & 3: Update ALL internal links across ALL HTML files ----
Write-Host "`n[PHASE 2/3] Updating internal links in ALL HTML files..." -ForegroundColor Yellow

# Get ALL HTML files (root + products/)
$allHtmlFiles = @()
$allHtmlFiles += Get-ChildItem -Path $projectDir -Name "*.html" | ForEach-Object { Join-Path $projectDir $_ }
$allHtmlFiles += Get-ChildItem -Path $productsDir -Name "*.html" -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $productsDir $_ }

# Also include CMS template
$cmsTemplate = Join-Path $projectDir "cms\templates\site\product_template.html"
if (Test-Path $cmsTemplate) {
    $allHtmlFiles += $cmsTemplate
}

$updatedCount = 0

foreach ($htmlFile in $allHtmlFiles) {
    $content = Get-Content -Path $htmlFile -Raw -Encoding UTF8
    $originalContent = $content
    $isProductsSubdir = $htmlFile -like "*\products\*"
    
    # --- Replace product links: product_slug.html -> products/slug ---
    foreach ($oldRef in $fileMapping.Keys) {
        $newRef = $fileMapping[$oldRef]
        
        # For files inside products/ subdirectory, use relative paths
        if ($isProductsSubdir) {
            $relativeNewRef = ($newRef -replace '^products/', '')
            # href="product_slug.html" -> href="slug" (relative within products/)
            # But also handle "../product_slug.html" patterns
            $content = $content -replace [regex]::Escape("href=""$oldRef.html"""), "href=""$relativeNewRef"""
            $content = $content -replace [regex]::Escape("href=""../$oldRef.html"""), "href=""$relativeNewRef"""
            # Fix asset paths: since we're now in products/, relative paths to assets/images need ../
            # This is handled separately below
        } else {
            # For root-level files
            $content = $content -replace [regex]::Escape("href=""$oldRef.html"""), "href=""$newRef"""
        }
        
        # Update canonical, og:url, twitter:url (full URLs with domain)
        $content = $content -replace [regex]::Escape("https://gurujichair.in/$oldRef.html"), "https://gurujichair.in/$newRef"
    }
    
    # --- Phase 3: Remove .html from static page links ---
    # Navigation and footer links (only for non-product pages)
    $staticPages = @("index", "products", "about", "contact", "categories", "privacy-policy", "terms-of-service", "shipping-info", "testimonials")
    
    foreach ($page in $staticPages) {
        if ($isProductsSubdir) {
            # Inside products/, static pages need ../ prefix
            $content = $content -replace [regex]::Escape("href=""$page.html"""), "href=""../$page"""
            # Also handle index.html#about
            $content = $content -replace [regex]::Escape("href=""$page.html#"), "href=""../$page#"
        } else {
            $content = $content -replace [regex]::Escape("href=""$page.html"""), "href=""$page"""
            # Handle index.html#about style links
            $content = $content -replace [regex]::Escape("href=""$page.html#"), "href=""$page#"
        }
        
        # Full URL versions (canonical, og:url, etc.)
        $content = $content -replace [regex]::Escape("https://gurujichair.in/$page.html"), "https://gurujichair.in/$page"
    }
    
    # --- Fix asset paths for product files in products/ subdirectory ---
    if ($isProductsSubdir) {
        # Fix relative paths: assets/css/style.css -> ../assets/css/style.css
        $content = $content -replace 'href="assets/', 'href="../assets/'
        $content = $content -replace 'src="assets/', 'src="../assets/'
        
        # Fix image paths: images/ -> ../images/
        $content = $content -replace 'src="images/', 'src="../images/'
        $content = $content -replace "changeMain\('images/", "changeMain('../images/"
        
        # Fix apple-touch-icon
        $content = $content -replace 'href="images/', 'href="../images/'
        
        # Avoid double-fixing: don't add ../ if already there
        $content = $content -replace '\.\./\.\./assets/', '../assets/'
        $content = $content -replace '\.\./\.\./images/', '../images/'
    }
    
    # --- Handle CMS template ---
    if ($htmlFile -eq $cmsTemplate) {
        # Update the template URL patterns
        $content = $content -replace [regex]::Escape('product_{{ product.slug }}.html'), 'products/{{ product.slug }}'
        $content = $content -replace [regex]::Escape('href="https://gurujichair.in/product_{{ product.slug }}'), 'href="https://gurujichair.in/products/{{ product.slug }}'
        $content = $content -replace [regex]::Escape('content="https://gurujichair.in/product_{{ product.slug }}'), 'content="https://gurujichair.in/products/{{ product.slug }}'
    }
    
    if ($content -ne $originalContent) {
        # Write with UTF8 encoding without BOM
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($htmlFile, $content, $utf8NoBom)
        $updatedCount++
        $fileName = Split-Path $htmlFile -Leaf
        Write-Host "  Updated: $fileName" -ForegroundColor Green
    }
}

Write-Host "  Total files updated: $updatedCount" -ForegroundColor Cyan

# ---- PHASE 5: Update sitemap.xml ----
Write-Host "`n[PHASE 5] Updating sitemap.xml..." -ForegroundColor Yellow

$sitemapPath = Join-Path $projectDir "sitemap.xml"
$sitemapContent = Get-Content -Path $sitemapPath -Raw -Encoding UTF8

# Replace product URLs in sitemap
foreach ($oldRef in $fileMapping.Keys) {
    $newRef = $fileMapping[$oldRef]
    $sitemapContent = $sitemapContent -replace [regex]::Escape("https://gurujichair.in/$oldRef.html"), "https://gurujichair.in/$newRef"
}

# Remove .html from static page URLs in sitemap
$staticPages | ForEach-Object {
    $sitemapContent = $sitemapContent -replace [regex]::Escape("https://gurujichair.in/$_.html"), "https://gurujichair.in/$_"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($sitemapPath, $sitemapContent, $utf8NoBom)
Write-Host "  Sitemap updated successfully" -ForegroundColor Green

# ---- PHASE 6: Add 301 redirects to .htaccess ----
Write-Host "`n[PHASE 6] Adding 301 redirects to .htaccess..." -ForegroundColor Yellow

$htaccessPath = Join-Path $projectDir ".htaccess"
$htaccessContent = Get-Content -Path $htaccessPath -Raw -Encoding UTF8

# Build redirect rules for truncated slugs (specific redirects before generic)
$redirectRules = @"

    # --- SEO 301 Redirects: Old product URLs -> New clean URLs ---
    # Specific truncated slug redirects (must come before generic rule)

"@

foreach ($oldSlug in $truncatedSlugs.Keys) {
    $newSlug = $truncatedSlugs[$oldSlug]
    if ($oldSlug -ne $newSlug) {
        $redirectRules += "    RewriteRule ^product_$([regex]::Escape($oldSlug))\.html`$ /products/$newSlug [R=301,L]`n"
    }
}

$redirectRules += @"

    # Generic redirect: product_<slug>.html -> /products/<slug>
    RewriteRule ^product_(.*)\.html`$ /products/`$1 [R=301,L]

    # Remove .html extension from static pages (redirect if accessed with .html)
    RewriteCond %{THE_REQUEST} \.html[\s?] [NC]
    RewriteRule ^(.+)\.html`$ /`$1 [R=301,L]

"@

# Insert redirect rules after RewriteEngine On line
$htaccessContent = $htaccessContent -replace '(RewriteEngine On\r?\n)', "`$1$redirectRules"

[System.IO.File]::WriteAllText($htaccessPath, $htaccessContent, $utf8NoBom)
Write-Host "  .htaccess updated with 301 redirects" -ForegroundColor Green

# ---- PHASE 6b: Update nginx.conf ----
Write-Host "`n[PHASE 6b] Updating nginx.conf with redirect rules..." -ForegroundColor Yellow

$nginxPath = Join-Path $projectDir "nginx.conf"
$nginxContent = Get-Content -Path $nginxPath -Raw -Encoding UTF8

$nginxRedirects = @"

    # --- SEO 301 Redirects ---
    # Redirect old product_ URLs to new /products/ clean URLs
    location ~ ^/product_(.*)\.html`$ {
        return 301 /products/`$1;
    }

    # Redirect .html extension URLs to clean URLs
    location ~ ^(.+)\.html`$ {
        return 301 `$1;
    }

"@

# Insert before the main location / block
$nginxContent = $nginxContent -replace '(    # Main site routing)', "$nginxRedirects`$1"

# Also update try_files to handle products/ subdirectory
$nginxContent = $nginxContent -replace '(try_files \$uri \$uri\.html \$uri/ /index\.html;)', 'try_files $uri $uri.html $uri/ $uri/index.html /index.html;'

[System.IO.File]::WriteAllText($nginxPath, $nginxContent, $utf8NoBom)
Write-Host "  nginx.conf updated with 301 redirects" -ForegroundColor Green

# ---- Summary ----
Write-Host "`n=========================================" -ForegroundColor Cyan
Write-Host "MIGRATION COMPLETE!" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "What was done:" -ForegroundColor White
Write-Host "  - Created products/ directory with $($productFiles.Count) renamed product files" -ForegroundColor Gray
Write-Host "  - Fixed 7 truncated slugs to full names" -ForegroundColor Gray
Write-Host "  - Updated $updatedCount HTML files with new link structure" -ForegroundColor Gray
Write-Host "  - Updated sitemap.xml with clean URLs" -ForegroundColor Gray
Write-Host "  - Added 301 redirects to .htaccess and nginx.conf" -ForegroundColor Gray
Write-Host "  - Updated CMS template for future products" -ForegroundColor Gray
Write-Host ""
Write-Host "IMPORTANT NEXT STEPS:" -ForegroundColor Red
Write-Host "  1. Test locally to verify all links work" -ForegroundColor Yellow
Write-Host "  2. Deploy to server" -ForegroundColor Yellow
Write-Host "  3. Submit updated sitemap.xml to Google Search Console" -ForegroundColor Yellow
Write-Host "  4. Monitor for 404 errors in Search Console" -ForegroundColor Yellow
Write-Host ""
