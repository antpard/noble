import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  rememberRemoval(event) {
    this.removedIndex = Array.from(this.element.querySelectorAll("[data-cart-line]")).indexOf(event.currentTarget.closest("[data-cart-line]"))
  }

  restoreAfterRemoval(event) {
    if (!event.detail.success || this.removedIndex === undefined) return

    requestAnimationFrame(() => {
      const controls = this.element.querySelectorAll('[data-cart-focus-target="remove"]')
      const target = controls[Math.min(this.removedIndex, controls.length - 1)] || this.element.querySelector("#cart-title")
      target?.focus()
      this.removedIndex = undefined
    })
  }
}
