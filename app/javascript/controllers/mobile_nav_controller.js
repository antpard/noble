import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "toggle", "label"]

  toggle() {
    const open = this.menuTarget.classList.toggle("is-open")
    this.toggleTarget.setAttribute("aria-expanded", open)
    this.labelTarget.textContent = open ? "Close" : "Menu"
  }
}
