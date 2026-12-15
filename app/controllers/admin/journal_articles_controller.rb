module Admin
  class JournalArticlesController < BaseController
    def index
      @articles = JournalArticle.order(Arel.sql("published_at DESC NULLS LAST"), updated_at: :desc)
    end

    def new
      @article = JournalArticle.new(published_at: Time.current.change(sec: 0))
    end

    def create
      @article = JournalArticle.new(article_params)
      if JournalArticle.transaction do
        @article.save && AdminAuditEvent.record!(actor: Current.user, action: "journal_article.created", record: @article, before: {}, after: audit_attributes(@article))
      end
        redirect_to admin_journal_articles_path, notice: "Article saved."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @article = JournalArticle.find(params[:id])
    end

    def update
      @article = JournalArticle.find(params[:id])
      before = audit_attributes(@article)
      if JournalArticle.transaction do
        @article.update(article_params) && begin
          changed_before = before.slice(*@article.previous_changes.keys)
          changed_after = audit_attributes(@article).slice(*changed_before.keys)
          AdminAuditEvent.record!(actor: Current.user, action: "journal_article.updated", record: @article, before: changed_before, after: changed_after) if changed_before.any?
          true
        end
      end
        redirect_to admin_journal_articles_path, notice: "Article updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @article = JournalArticle.find(params[:id])
      before = audit_attributes(@article)
      JournalArticle.transaction do
        AdminAuditEvent.record!(actor: Current.user, action: "journal_article.deleted", record: @article, before:, after: {})
        @article.destroy!
      end
      redirect_to admin_journal_articles_path, notice: "Article deleted."
    end

    private

    def article_params
      params.expect(journal_article: %i[title slug category excerpt body published_at])
    end

    def audit_attributes(article)
      article.attributes.slice("title", "slug", "category", "excerpt", "body", "published_at")
    end
  end
end
