import { Controller } from "@hotwired/stimulus"
import "cally"

export default class extends Controller {
  static targets = [ "input", "calendar", "button", "popover", "month", "year" ]
  static values = { placeholder: String }

  connect() {
    this.calendarTarget.focusedDate = this.inputTarget.value || this.localToday()
    this.syncNavigation()
    this.updateButton()
  }

  navigate(event) {
    event.stopPropagation()
    const year = this.yearTarget.value
    const month = this.monthTarget.value.padStart(2, "0")
    this.calendarTarget.focusedDate = `${year}-${month}-01`
    this.syncNavigation()
  }

  syncNavigation(event) {
    const focusedDate = event?.detail || this.calendarTarget.focusedDate
    const value = focusedDate instanceof Date ? this.localDate(focusedDate) : String(focusedDate || "")
    const match = value.match(/^(\d{4})-(\d{2})-/)
    if (!match) return

    this.yearTarget.value = match[1]
    this.monthTarget.value = String(Number(match[2]))
  }

  select() {
    this.inputTarget.value = this.calendarTarget.value
    this.updateButton()
    this.popoverTarget.open = false
  }

  updateButton() {
    this.buttonTarget.textContent = this.inputTarget.value || this.placeholderValue
  }

  localToday() {
    return this.localDate(new Date())
  }

  localDate(date) {
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, "0")
    const day = String(date.getDate()).padStart(2, "0")
    return `${year}-${month}-${day}`
  }
}
