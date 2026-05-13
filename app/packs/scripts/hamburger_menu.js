/*
allows sidebar menu to be collapsible on smaller resolutions,
locks the underlying page scroll while the menu is open,
and stops dropdown menu from animating when resizing the window
*/

document.addEventListener('click', (e) => {
  const toggleBtn = e.target.closest('#nav-toggle');
  if (!toggleBtn) return;

  const navMenu = document.getElementById('nav-menu');
  if (!navMenu) return;

  navMenu.classList.add('animate-menu');
  const isOpen = navMenu.classList.toggle('open');

  // keep screen readers in sync
  toggleBtn.setAttribute('aria-expanded', isOpen ? 'true' : 'false');

  // lock body scroll while menu is open (mobile only)
  document.body.classList.toggle('menu-open', isOpen && window.innerWidth < 768);
});

window.addEventListener('resize', () => {
  if (window.innerWidth >= 768) {
    const navMenu = document.getElementById('nav-menu');
    if (navMenu) {
      navMenu.classList.remove('open', 'animate-menu');
    }
    document.body.classList.remove('menu-open');
    const toggleBtn = document.getElementById('nav-toggle');
    if (toggleBtn) toggleBtn.setAttribute('aria-expanded', 'false');
  }
});