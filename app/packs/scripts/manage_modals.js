/**
 * i can't lie i just took this from the worksheet solutions
 * essentially allows you to put forms into a modal / use turbo with modals
 * without this everything just implodes
 */

import { Modal } from "bootstrap"

function removeModalBackdrop() {
  document.querySelector('.modal-backdrop')?.remove()
  document.body.classList.remove('modal-open')
  document.body.style.overflow = null
  document.body.style.paddingRight = null
}

document.addEventListener("turbo:frame-render", (e) => {
  const modal = e.target.querySelector('#turbo-modal')

  if (modal) {
    removeModalBackdrop()
    const bsModal = new Modal(modal)
    bsModal.show()
    modal.classList.add('fade')
  }
})

document.addEventListener('turbo:submit-end', (e) => {
  const isModalForm = e.target.closest('#turbo-modal')

  // only trigger if the modal form was submitted (stops search bar from bugging)
  if (isModalForm && e.detail.success) {
    removeModalBackdrop()
    Turbo.visit(e.detail.fetchResponse.response.url)
  }
})
