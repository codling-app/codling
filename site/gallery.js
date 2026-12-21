// SPDX-License-Identifier: Apache-2.0
/* The panel data and app screenshots are local, with no network requests or timers. */
(() => {
  'use strict';
  const root = document.getElementById('inside');
  if (!root) return;
  const tabs = Array.from(root.querySelectorAll('[role="tab"]'));
  const panels = tabs.map(tab => document.getElementById(tab.getAttribute('aria-controls')));
  const dots = root.querySelectorAll('.cg-dots button');
  const front = root.querySelector('.cg-front');
  const rear = root.querySelector('.cg-rear');
  const modal = root.querySelector('#cg-lightbox');
  const enlarged = modal.querySelector('.cg-full');
  const descriptions = {
    featured: 'Featured packages, categories and recent updates from your sources.',
    queue: 'Queue showing the last change and the option to undo it.',
    system: 'System showing the device, Burrow and root helper status.',
    'device-info': 'Device Info showing the model and software versions with the UDID concealed.'
  };
  let current = tabs.findIndex(tab => tab.getAttribute('aria-selected') === 'true');

  function updateImages(container, name) {
    container.querySelectorAll('img').forEach((image, index) => {
      const next = 'assets/images/' + name + (index ? '-dark' : '') + '.webp';
      if (image.getAttribute('src') !== next) image.setAttribute('src', next);
      if (container === enlarged) image.alt = descriptions[name];
    });
  }

  function select(index, moveFocus = false) {
    current = (index + tabs.length) % tabs.length;
    const tab = tabs[current];
    tabs.forEach((item, i) => {
      const active = i === current;
      item.tabIndex = active ? 0 : -1;
      item.setAttribute('aria-selected', String(active));
      panels[i].hidden = !active;
      panels[i].tabIndex = active ? 0 : -1;
      if (active) dots[i].setAttribute('aria-current', 'true');
      else dots[i].removeAttribute('aria-current');
    });
    updateImages(front, tab.dataset.shot);
    updateImages(rear, tabs[(current + tabs.length - 1) % tabs.length].dataset.shot);
    updateImages(enlarged, tab.dataset.shot);
    front.setAttribute('aria-label', 'Enlarge the ' + tab.textContent + ' screenshot');
    modal.querySelector('#cg-modal-title').textContent = tab.textContent;
    if (moveFocus) tab.focus({ preventScroll: true });
    if (front.animate && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      front.querySelector('.cg-display').animate(
        [{opacity: 0.6, transform: 'scale(.985)'}, {opacity: 1, transform: 'scale(1)'}],
        {duration: 240, easing: 'ease-out'}
      );
    }
  }

  tabs.forEach((tab, i) => {
    tab.addEventListener('click', () => select(i));
    dots[i].addEventListener('click', () => select(i));
  });
  root.querySelectorAll('[data-step]').forEach(button => {
    button.addEventListener('click', () => select(current + Number(button.dataset.step)));
  });
  root.addEventListener('keydown', event => {
    if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;
    const onTab = tabs.includes(event.target);
    const step = {ArrowRight: current + 1, ArrowLeft: current - 1, Home: 0, End: tabs.length - 1};
    if (!Object.prototype.hasOwnProperty.call(step, event.key)) return;
    if (!onTab && !modal.open && (event.key === 'Home' || event.key === 'End')) return;
    event.preventDefault();
    select(step[event.key], onTab);
  });

  front.addEventListener('click', () => {
    if (typeof modal.showModal === 'function') modal.showModal();
    else window.location.href = front.querySelector('img' +
      (document.documentElement.dataset.theme === 'dark' ? ':last-of-type' : ':first-of-type')).src;
  });
  modal.querySelector('[data-close-gallery]').addEventListener('click', () => modal.close());
  modal.addEventListener('click', event => {
    if (event.target === modal) modal.close();
  });

  // Vertical scrolling and pinch-to-zoom remain native. Never open the enlarged view after dragging.
  for (const area of [root.querySelector('.cg-stage'), enlarged]) {
    let start = null;
    let swiped = false;
    area.addEventListener('pointerdown', event => {
      swiped = false;
      if (!event.isPrimary || event.button !== 0) { start = null; return; }
      start = { id: event.pointerId, x: event.clientX, y: event.clientY };
      const owner = event.target.closest('button') || area;
      if (owner.setPointerCapture) owner.setPointerCapture(event.pointerId);
    });
    area.addEventListener('pointercancel', () => { start = null; });
    area.addEventListener('pointerup', event => {
      if (!start || event.pointerId !== start.id) return;
      const dx = event.clientX - start.x, dy = event.clientY - start.y;
      start = null;
      if (Math.abs(dx) > 34 && Math.abs(dx) > 1.3 * Math.abs(dy)) {
        swiped = true;
        select(current + (dx < 0 ? 1 : -1));
      }
    });
    area.addEventListener('click', event => {
      if (!swiped || event.detail === 0) return;
      swiped = false;
      event.preventDefault();
      event.stopPropagation();
    }, true);
  }
})();
