import { Turbo } from '@hotwired/turbo-rails'
import { Modal } from 'bootstrap'

Turbo.setConfirmMethod((message) => {
  const modalEl = document.getElementById('turbo-confirm-modal')
  if (!modalEl) {
    return new Promise((resolve) => resolve(window.confirm(message)))
  }

  return new Promise((resolve) => {
    const messageEl = document.getElementById('turbo-confirm-modal-message')
    const okBtn = document.getElementById('turbo-confirm-modal-ok')

    if (messageEl) messageEl.textContent = message

    const modal = Modal.getOrCreateInstance(modalEl)
    let resolved = false

    const finish = (result) => {
      if (resolved) return
      resolved = true
      okBtn.removeEventListener('click', onConfirm)
      modalEl.removeEventListener('hidden.bs.modal', onHidden)
      resolve(result)
    }

    const onConfirm = () => {
      modal.hide()
      finish(true)
    }
    const onHidden = () => finish(false)

    okBtn.addEventListener('click', onConfirm)
    modalEl.addEventListener('hidden.bs.modal', onHidden)
    modal.show()
  })
})
