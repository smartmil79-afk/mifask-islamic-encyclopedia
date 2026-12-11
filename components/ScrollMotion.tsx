'use client';

import { useEffect } from 'react';

const SELECTORS = [
  '.hero-content', '.hero-art', '.welcome-strip', '.section-heading',
  '.category-card', '.article-card', '.journey-copy', '.journey-visual',
  '.principle', '.gallery-home-cta', '.closing-cta', '.page-hero',
  '.category-hero', '.article-header', '.article-content', '.source-notice',
  '.toolkit-card', '.feature-card', '.prose'
].join(',');

export default function ScrollMotion() {
  useEffect(() => {
    const elements = Array.from(document.querySelectorAll<HTMLElement>(SELECTORS));
    if (!('IntersectionObserver' in window) || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    elements.forEach((element, index) => {
      element.classList.add('motion-reveal');
      if (element.matches('.category-card,.article-card,.principle')) {
        const siblings = Array.from(element.parentElement?.children ?? []);
        element.style.setProperty('--motion-delay', `${Math.min(siblings.indexOf(element), 5) * 75}ms`);
      } else {
        element.style.setProperty('--motion-delay', `${Math.min(index % 4, 3) * 45}ms`);
      }
    });
    const observer = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add('is-visible');
          observer.unobserve(entry.target);
        }
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -36px 0px' });
    elements.forEach((element) => observer.observe(element));
    return () => observer.disconnect();
  }, []);

  return null;
}
