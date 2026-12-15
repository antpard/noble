module AdminHelper
  def event_action_label(action)
    {
      "wine.created" => "Wine created",
      "wine.updated" => "Wine updated",
      "wine.stock_changed" => "Wine stock changed",
      "wine.visibility_changed" => "Wine visibility changed",
      "order.status_changed" => "Order status changed",
      "journal_article.created" => "Journal article created",
      "journal_article.updated" => "Journal article updated",
      "journal_article.deleted" => "Journal article deleted"
    }.fetch(action, action.humanize)
  end

  def audit_subject_label(event)
    subject = event.auditable
    return "Deleted #{event.auditable_type} ##{event.auditable_id}" unless subject

    if subject.respond_to?(:reference)
      "Order #{subject.reference}"
    elsif subject.is_a?(JournalArticle)
      "Article #{subject.title}"
    elsif subject.respond_to?(:name)
      "Wine #{subject.name}"
    else
      "#{event.auditable_type} ##{event.auditable_id}"
    end
  end

  def audit_changes(event)
    (event.before_data.keys | event.after_data.keys).map do |key|
      [ key.humanize, event.before_data[key], event.after_data[key] ]
    end
  end

  def order_status_tone(status)
    { "received" => "neutral", "preparing" => "warning", "shipped" => "success" }.fetch(status.to_s, "neutral")
  end

  def payment_status_tone(status)
    { "paid" => "success", "pending" => "warning", "failed" => "danger", "expired" => "danger", "refunded" => "neutral" }.fetch(status.to_s, "neutral")
  end
end
