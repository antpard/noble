import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "toggle"]

  connect() {
    this.menuTarget.classList.add("hidden")
    this.toggleTarget.classList.remove("hidden")
  }

  toggle() {
    this.setOpen(this.toggleTarget.getAttribute("aria-expanded") !== "true")
  }

  close() {
    this.setOpen(false)
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || this.toggleTarget.getAttribute("aria-expanded") !== "true") return

    event.preventDefault()
    this.setOpen(false)
    this.toggleTarget.focus()
  }

  setOpen(open) {
    this.menuTarget.classList.toggle("hidden", !open)
    this.toggleTarget.setAttribute("aria-expanded", String(open))
    this.toggleTarget.setAttribute("aria-label", open ? "Close navigation menu" : "Open navigation menu")
    this.toggleTarget.innerHTML = open
      ? '<svg xmlns="http://www.w3.org/2000/svg" class="size-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true"><path stroke-linecap="round" d="m6 6 12 12M18 6 6 18"/></svg>'
      : '<svg xmlns="http://www.w3.org/2000/svg" class="size-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true"><path stroke-linecap="round" d="M4 6h16M4 12h16M4 18h16"/></svg>'
  }
}
