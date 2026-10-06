import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [ "checkbox", "submit" ]

  connect() {
    this.update()
  }

  checkboxTargetConnected() {
    this.update()
  }

  checkboxTargetDisconnected() {
    this.update()
  }

  update() {
    if (!this.hasSubmitTarget) return
    this.submitTarget.disabled = !this.checkboxTargets.some((checkbox) => checkbox.checked)
  }
}
