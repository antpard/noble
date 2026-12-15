class CreateJournalArticles < ActiveRecord::Migration[8.1]
  def change
    create_table :journal_articles do |t|
      t.string :title, null: false
      t.string :slug, null: false
      t.string :category, null: false
      t.string :excerpt, null: false
      t.text :body, null: false
      t.datetime :published_at, null: false

      t.timestamps
    end

    add_index :journal_articles, :slug, unique: true
    add_index :journal_articles, :published_at
  end
end
