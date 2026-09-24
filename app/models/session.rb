class Session < ApplicationRecord
  belongs_to :user

  def device_label
    browser = case user_agent.to_s
    when /Edg\// then "Edge"
    when /Chrome\// then "Chrome"
    when /Firefox\// then "Firefox"
    when /Safari\// then "Safari"
    when /curl\// then "curl"
    else "Unknown browser"
    end
    device = user_agent.to_s.match?(/Mobile|Android|iPhone|iPad/) ? "mobile" : "desktop"

    "#{browser} · #{device}"
  end
end
