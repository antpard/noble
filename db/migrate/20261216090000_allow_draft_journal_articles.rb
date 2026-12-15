class AllowDraftJournalArticles < ActiveRecord::Migration[8.1]
  def change
    change_column_null :journal_articles, :published_at, true
  end
end
