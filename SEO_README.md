# SEO Optimization Guide & Log

This document serves as a record of the SEO optimizations applied to the Guruji Chair project.

## June 2026 Updates

### 1. URL Structure Optimization
**Issue:** The `/testimonials` URL was flagged by Ubersuggest as non-SEO friendly (too generic).
**Fix:** 
- Renamed `testimonials.html` to `customer-reviews.html`
- Updated all internal navigation links.
- Configured 301 Permanent Redirects in `.htaccess` and `nginx.conf` from `/testimonials` to `/customer-reviews` to preserve existing SEO authority and prevent 404 errors.

### 2. Title Tag Optimization
**Issue:** Ubersuggest flagged 39 product pages for having `<title>` tags that were too long (over 60 characters), causing them to be truncated in Google search results.
**Fix:**
- Removed the verbose suffix `— Guruji Chair | Handcrafted Spiritual Chair` from all static product pages.
- Replaced it with a cleaner, shorter suffix: `| Guruji Chair`.
- Updated the CMS template (`cms/templates/site/product_template.html`) so all newly generated products use this shortened, SEO-compliant format automatically.

## Best Practices Moving Forward
- When creating new product names, aim for clarity and keyword relevance without excessive length.
- Ensure any newly created static HTML pages keep their `<title>` under 60 characters.
- If URLs need to change in the future, always implement a 301 redirect in both Apache (`.htaccess`) and Nginx (`nginx.conf`).
