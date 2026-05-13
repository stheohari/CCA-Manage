/*
allows sidebar menu to be collapsible on smaller resolutions,
and stops dropdown menu from animating when resizing the window
*/

function syncAriaExpanded(toggleBtn, navMenu) {
  if (toggleBtn && navMenu) {
    toggleBtn.setAttribute('aria-expanded', navMenu.classList.contains('open').toString());
  }
}

document.addEventListener('click', (e) => {
  const toggleBtn = e.target.closest('#nav-toggle');
  if (toggleBtn) {
    const navMenu = document.getElementById('nav-menu');

    if (navMenu) {
      navMenu.classList.add('animate-menu');
      navMenu.classList.toggle('open');
      syncAriaExpanded(toggleBtn, navMenu);
    }
  }
});

window.addEventListener('resize', () => {
  if (window.innerWidth >= 768) {
    const navMenu = document.getElementById('nav-menu');
    const toggleBtn = document.getElementById('nav-toggle');

    if (navMenu) {
      navMenu.classList.remove('open', 'animate-menu');
      syncAriaExpanded(toggleBtn, navMenu);
    }
  }
});