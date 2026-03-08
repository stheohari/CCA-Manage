/*
allows sidebar menu to be collapsible on smaller resolutions,
and stops dropdown menu from animating when resizing the window
*/

document.addEventListener('DOMContentLoaded', () => {
  const toggleBtn = document.getElementById('nav-toggle');
  const navMenu = document.getElementById('nav-menu');

  if (toggleBtn && navMenu) {
    toggleBtn.replaceWith(toggleBtn.cloneNode(true));
    const newToggleBtn = document.getElementById('nav-toggle');

    newToggleBtn.addEventListener('click', () => {
      navMenu.classList.add('animate-menu');
      navMenu.classList.toggle('open');
    });

    window.addEventListener('resize', () => {
      if (window.innerWidth >= 768) {
        navMenu.classList.remove('open', 'animate-menu');
      }
    });
  }
});