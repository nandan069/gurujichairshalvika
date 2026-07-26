document.addEventListener('DOMContentLoaded', () => {
  // Navbar scroll effect
  const navbar = document.getElementById('navbar');
  if (navbar) {
    window.addEventListener('scroll', () => {
      navbar.classList.toggle('scrolled', window.scrollY > 60);
    });
  }

  // Mobile navigation toggle
  const navToggle = document.getElementById('navToggle');
  const navLinks = document.getElementById('navLinks');
  if (navToggle && navLinks) {
    navToggle.addEventListener('click', () => {
      navLinks.classList.toggle('active');
      navToggle.classList.toggle('active');
    });
    navLinks.querySelectorAll('a').forEach(a => {
      a.addEventListener('click', () => {
        navLinks.classList.remove('active');
        navToggle.classList.remove('active');
      });
    });
  }

  // Hero Slider with fade effect
  const heroSlides = document.querySelectorAll('.hero-slide');
  const heroDots = document.querySelectorAll('.hero-slider-nav .dot');
  let currentSlide = 0;
  let heroInterval = null;
  const SLIDE_DURATION = 5000;

  function goToSlide(index) {
    heroSlides[currentSlide].classList.remove('active');
    heroDots[currentSlide].classList.remove('active');
    currentSlide = index;
    heroSlides[currentSlide].classList.add('active');
    heroDots[currentSlide].classList.add('active');
  }

  function nextSlide() {
    goToSlide((currentSlide + 1) % heroSlides.length);
  }

  function prevSlide() {
    goToSlide((currentSlide - 1 + heroSlides.length) % heroSlides.length);
  }

  // Arrow navigation
  const heroPrev = document.getElementById('heroPrev');
  const heroNext = document.getElementById('heroNext');
  if (heroPrev) heroPrev.addEventListener('click', () => { prevSlide(); clearInterval(heroInterval); heroInterval = setInterval(nextSlide, SLIDE_DURATION); });
  if (heroNext) heroNext.addEventListener('click', () => { nextSlide(); clearInterval(heroInterval); heroInterval = setInterval(nextSlide, SLIDE_DURATION); });

  // Dot click navigation
  heroDots.forEach(dot => {
    dot.addEventListener('click', () => {
      const slideIndex = parseInt(dot.getAttribute('data-slide'));
      if (slideIndex !== currentSlide) {
        goToSlide(slideIndex);
        clearInterval(heroInterval);
        heroInterval = setInterval(nextSlide, SLIDE_DURATION);
      }
    });
  });

  // Start auto-play immediately
  if (heroSlides.length > 1) {
    heroInterval = setInterval(nextSlide, SLIDE_DURATION);
  }

  // Scroll reveal animations with stagger
  const revealObserver = new IntersectionObserver((entries) => {
    entries.forEach((entry, index) => {
      if (entry.isIntersecting) {
        setTimeout(() => entry.target.classList.add('visible'), index * 100);
        revealObserver.unobserve(entry.target);
      }
    });
  }, { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });
  document.querySelectorAll('.reveal').forEach(el => revealObserver.observe(el));

  // Counter animation for craft stats
  const animateCounter = (el, target, suffix) => {
    const dur = 2000, startTime = performance.now();
    const update = (now) => {
      const p = Math.min((now - startTime) / dur, 1);
      const eased = 1 - (1 - p) * (1 - p);
      el.textContent = Math.floor(target * eased) + suffix;
      if (p < 1) requestAnimationFrame(update);
    };
    requestAnimationFrame(update);
  };
  const counterObserver = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      const text = entry.target.textContent.trim();
      if (text.includes('%')) animateCounter(entry.target, parseInt(text), '%');
      else if (text.includes('+')) animateCounter(entry.target, parseInt(text), '+');
      else if (text.includes('hrs')) animateCounter(entry.target, parseInt(text), ' hrs');
      else if (text.includes('Star')) animateCounter(entry.target, parseInt(text), ' Star');
      counterObserver.unobserve(entry.target);
    });
  }, { threshold: 0.5 });
  document.querySelectorAll('.craft-stat .stat-value').forEach(el => counterObserver.observe(el));

  // Smooth scroll for anchor links
  document.querySelectorAll('a[href^="#"]').forEach(anchor => {
    anchor.addEventListener('click', e => {
      const id = anchor.getAttribute('href');
      if (id === '#') return;
      e.preventDefault();
      const target = document.querySelector(id);
      if (target) {
        const offset = navbar ? navbar.offsetHeight : 0;
        window.scrollTo({ top: target.offsetTop - offset, behavior: 'smooth' });
      }
    });
  });

  // Parallax for hero particles
  window.addEventListener('scroll', () => {
    const scrolled = window.scrollY;
    document.querySelectorAll('.particle').forEach((p, i) => {
      p.style.transform = `translateY(${scrolled * (0.1 + i * 0.05)}px)`;
    });
  });

  // Card overlay backdrop
  const overlay = document.getElementById('cardOverlay');
  if (overlay) {
    document.querySelectorAll('.product-card').forEach(card => {
      card.addEventListener('mouseenter', () => overlay.classList.add('active'));
      card.addEventListener('mouseleave', () => overlay.classList.remove('active'));
    });
    overlay.addEventListener('click', () => overlay.classList.remove('active'));
  }
});

function toggleFaq(questionEl) {
  const faqItem = questionEl.parentElement;
  const isActive = faqItem.classList.contains('active');
  document.querySelectorAll('.faq-item').forEach(item => item.classList.remove('active'));
  if (!isActive) faqItem.classList.add('active');
}
