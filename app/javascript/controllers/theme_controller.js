import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["toggle", "darkIcon", "lightIcon", "label"]

  connect() {
    this.syncToggle()
  }

  toggle() {
    const theme = this.darkModeEnabled ? "light" : "dark"
    document.documentElement.dataset.nobleTheme = theme === "dark" ? "dark" : "light"

    try {
      localStorage.setItem("noble-theme", theme)
    } catch (_) {
      // The selected theme still applies for this page when storage is unavailable.
    }

    this.syncToggle()
  }

  get darkModeEnabled() {
    return document.documentElement.dataset.nobleTheme === "dark"
  }

  syncToggle() {
    const darkModeEnabled = this.darkModeEnabled
    this.toggleTarget.setAttribute("aria-pressed", String(darkModeEnabled))
    this.toggleTarget.title = darkModeEnabled ? this.toggleTarget.dataset.lightModeTitle : this.toggleTarget.dataset.darkModeTitle
    this.darkIconTarget.classList.toggle("hidden", darkModeEnabled)
    this.lightIconTarget.classList.toggle("hidden", !darkModeEnabled)
    this.labelTarget.textContent = darkModeEnabled ? this.toggleTarget.dataset.lightModeLabel : this.toggleTarget.dataset.darkModeLabel
  }
}
