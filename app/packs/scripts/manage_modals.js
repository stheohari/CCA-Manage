
import { Modal } from "bootstrap"

function removeModalBackdrop() {
  document.querySelector('.modal-backdrop')?.remove()
  document.body.classList.remove('modal-open')
  document.body.style.overflow = null
  document.body.style.paddingRight = null
}

document.addEventListener("turbo:frame-render", (e) => {
  const modal = e.target.querySelector('#turbo-modal')
  if (!modal) return

  removeModalBackdrop()

  // Dialog semantics so screen readers announce it as a modal and
  // constrain to it. Applied here so every remote frame modal partial
  // gets them without each one repeating the markup.
  modal.setAttribute('role', 'dialog')
  modal.setAttribute('aria-modal', 'true')

  const title = modal.querySelector('.modal-title')
  if (title) {
    if (!title.id) title.id = 'turbo-modal-title'
    modal.setAttribute('aria-labelledby', title.id)
  }

  // Any close button that wasn't given an accessible name gets one.
  modal.querySelectorAll('.btn-close').forEach((btn) => {
    if (!btn.getAttribute('aria-label')) btn.setAttribute('aria-label', 'Close')
  })

  // Remember what had focus (the link that opened the modal) so focus
  // goes back there when it closes. If that element is gone after a
  // navigation, fall back to the main landmark.
  const trigger = document.activeElement

  modal.addEventListener('hidden.bs.modal', () => {
    if (trigger && document.body.contains(trigger)) {
      trigger.focus()
    } else {
      document.getElementById('main-content')?.focus()
    }
  }, { once: true })

  const bsModal = new Modal(modal)
  bsModal.show()
  modal.classList.add('fade')
})

document.addEventListener('turbo:submit-end', (e) => {
  const isModalForm = e.target.closest('#turbo-modal')

  // only trigger if the modal form was submitted (stops search bar from bugging)
  if (isModalForm && e.detail.success) {
    removeModalBackdrop()
    Turbo.visit(e.detail.fetchResponse.response.url)
  }
})