class JournalArticle < ApplicationRecord
  scope :published, -> { where("published_at <= ?", Time.current).order(published_at: :desc) }

  validates :title, :slug, :category, :excerpt, :body, :published_at, presence: true
  validates :slug, uniqueness: true, format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/ }

  def to_param
    slug
  end

  def paragraphs
    body.split(/\n\s*\n/).map(&:strip).reject(&:blank?)
  end
end
