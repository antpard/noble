class JournalArticle < ApplicationRecord
  scope :published, -> { where("published_at <= ?", Time.current).order(published_at: :desc) }

  validates :title, :slug, :category, :excerpt, :body, presence: true
  validates :slug, uniqueness: true, format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/ }

  def to_param
    slug
  end

  def paragraphs
    localized_body.split(/\n\s*\n/).map(&:strip).reject(&:blank?)
  end

  %i[title category excerpt body].each do |attribute|
    define_method("localized_#{attribute}") do
      I18n.t("content.journal.#{slug}.#{attribute}", default: public_send(attribute))
    end
  end
end
