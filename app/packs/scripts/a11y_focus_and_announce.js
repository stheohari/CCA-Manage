// Accessibility: things Turbo does silently that screen-reader and
// keyboard users need to be told about.

// (a) After a Turbo navigation, focus is left on <body>. Move it to the
//     main landmark so users land on the new page's content instead of
//     being stranded at the top of the document. Only acts when nothing
//     meaningful already holds focus, so it never steals focus from a
//     modal, the error summary, etc. Skips the very first paint so the
//     skip link stays the first focusable thing.
let firstLoad = true
document.addEventListener('turbo:load', () => {
  if (firstLoad) {
    firstLoad = false
    return
  }
  const active = document.activeElement
  if (!active || active === document.body) {
    document.getElementById('main-content')?.focus()
  }
})

// (b) Filter / search / sort swap results into a Turbo frame silently.
//     Announce the new result count via a polite live region.
function liveRegion() {
  let el = document.getElementById('a11y-live-region')
  if (!el) {
    el = document.createElement('div')
    el.id = 'a11y-live-region'
    el.className = 'visually-hidden'
    el.setAttribute('role', 'status')
    el.setAttribute('aria-live', 'polite')
    document.body.appendChild(el)
  }
  return el
}

document.addEventListener('turbo:frame-render', (e) => {
  const frame = e.target
  if (!frame || frame.id === 'remote_modal') return // modals handled elsewhere

  const rows = frame.querySelectorAll('table tbody tr')
  const msg = rows.length > 0
    ? `${rows.length} result${rows.length === 1 ? '' : 's'}`
    : 'Results updated'

  const region = liveRegion()
  region.textContent = ''
  requestAnimationFrame(() => { region.textContent = msg })
})