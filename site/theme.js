// SPDX-License-Identifier: Apache-2.0
// Apply appearance before layout. Storage can be disabled in private browsing.
(() => {
  const root = document.documentElement;
  root.classList.add('js');
  let theme;
  try { theme = localStorage.getItem('codling.appearance'); } catch {}
  if (!['dark','light'].includes(theme)) {
    theme = window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  }
  root.dataset.theme = theme;
  document.querySelector('meta[name=theme-color]').content = theme === 'dark' ? '#041934' : '#dfebff';
})();
