// SPDX-License-Identifier: Apache-2.0
(() => {
  const root = document.documentElement;
  const $ = selector => document.querySelector(selector);
  const cord = $('.cord');
  // Safari on iOS 26 tints its bars once, when the page loads, and does not
  // follow a changed theme-color, even a new meta element: on an iPhone or
  // iPad the page loads again after a switch, where it stands, once the
  // cord has swung back.
  const tintsOnLoadOnly = /iP(hone|ad|od)/.test(navigator.platform)
    || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  try {
    const kept = sessionStorage.getItem('codling.scroll');
    if (kept !== null) {
      sessionStorage.removeItem('codling.scroll');
      if (scrollY === 0) scrollTo(0,Number(kept) || 0);
    }
  } catch {}
  function retint() {
    if (!tintsOnLoadOnly) return;
    try { sessionStorage.setItem('codling.scroll',String(scrollY)); } catch {}
    setTimeout(() => location.reload(),420);
  }
  function tint(color) {
    const old = $('meta[name=theme-color]');
    if (old.content === color) return;
    const meta = document.createElement('meta');
    meta.name = 'theme-color';
    meta.content = color;
    old.replaceWith(meta);
  }
  function appearance(theme) {
    root.dataset.theme = theme;
    tint(theme === 'dark' ? '#041934' : '#dfebff');
    cord.setAttribute('aria-label', theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode');
  }
  function toggle() {
    appearance(root.dataset.theme === 'dark' ? 'light' : 'dark');
    let kept = false;
    try {
      localStorage.setItem('codling.appearance',root.dataset.theme);
      kept = localStorage.getItem('codling.appearance') === root.dataset.theme;
    } catch {}
    // Without storage, as in some private windows, the page would load
    // again in the other theme.
    if (kept) retint();
  }
  appearance(root.dataset.theme);
  let start = null, pulled = false;
  cord.addEventListener('pointerdown', e => {
    if (!e.isPrimary || e.button !== 0) return;
    start = e.clientY;
    pulled = false;
    cord.classList.add('drag');
    if (cord.setPointerCapture) cord.setPointerCapture(e.pointerId);
  });
  cord.addEventListener('pointermove', e => {
    if (start === null || !e.isPrimary) return;
    const y = Math.max(0,e.clientY - start);
    cord.style.setProperty('--pull',Math.min(62,y*.65)+'px');
    if (y > 12) pulled = true;
  });
  function release(e) {
    if (start === null || !e.isPrimary) return;
    start = null;
    cord.classList.remove('drag');
    cord.style.removeProperty('--pull');
    if (pulled && e.type === 'pointerup') toggle();
  }
  cord.addEventListener('pointercancel',release);
  cord.addEventListener('pointerup',release);
  cord.addEventListener('click',e => {
    if (pulled && e.detail !== 0) { pulled = false; return; }
    cord.classList.add('tug');
    toggle();
  });
  cord.addEventListener('animationend',() => cord.classList.remove('tug'));
  window.addEventListener('pageshow',() => {
    try {
      const saved = localStorage.getItem('codling.appearance');
      if (['dark','light'].includes(saved)) appearance(saved);
    } catch {}
  });
  const menu = $('.menu-trigger');
  const isOpen = () => menu.getAttribute('aria-expanded') === 'true';
  const close = () => menu.setAttribute('aria-expanded','false');
  menu.addEventListener('click',() => menu.setAttribute('aria-expanded',String(!isOpen())));
  document.addEventListener('click',e => { if (!menu.contains(e.target)) close(); });
  document.addEventListener('focusin',e => { if (!e.target.closest('.nav-glass')) close(); });
  document.addEventListener('keydown',e => {
    if (e.key === 'Escape' && isOpen()) { close(); menu.focus(); }
  });
  window.addEventListener('resize',() => { if (innerWidth>760) close(); });
  if (!$('#devices')) return;
  function segment(key,apply) {
    const items = Array.from(document.querySelectorAll('[data-'+key+']'));
    function update(active) {
      for (const item of items) item.setAttribute('aria-pressed',String(item === active));
      apply(active.dataset[key]);
    }
    items.forEach(item=>item.addEventListener('click',()=>update(item)));
    update(items[0]);
  }
  segment('build',id => {
    for (const p of document.querySelectorAll('.build-notes p')) p.hidden = p.id !== id;
  });
  const command = $('#command'), feedback = $('#feedback');
  const template = command.textContent;
  segment('repo',key => {
    feedback.textContent = '';
    command.textContent = key === 'earlier' ? template.replace('codling-app/codling','Nexus-jb/codling') : template;
  });
  let timer;
  $('#copy-code').addEventListener('click',async () => {
    clearTimeout(timer);
    const value = command.textContent;
    let copied = false;
    try {
      await navigator.clipboard.writeText(value);
      copied = true;
    } catch {
      const selection = window.getSelection();
      selection.removeAllRanges();
      const range = document.createRange();
      range.selectNodeContents(command);
      selection.addRange(range);
      try { copied = document.execCommand('copy'); } catch {}
      if (copied) selection.removeAllRanges();
    }
    if (value === command.textContent) feedback.textContent = copied ? 'Command copied' : 'Command selected. Use Copy on your device.';
    timer = setTimeout(()=>feedback.textContent = '',4000);
  });
})();
