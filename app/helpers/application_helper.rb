module ApplicationHelper
  def canonical_url
    "#{request.base_url}#{request.path}"
  end

  def seo_robots_content
    indexable = case [ controller_name, action_name ]
    when [ "storefront", "home" ], [ "wines", "show" ], [ "journal", "index" ], [ "journal", "show" ]
      true
    when [ "storefront", "index" ]
      params.except(:controller, :action, :format).values.all?(&:blank?)
    else
      false
    end

    indexable ? "index,follow" : "noindex,follow"
  end

  def website_json_ld
    {
      "@context" => "https://schema.org",
      "@graph" => [
        {
          "@type" => "Organization",
          "@id" => "#{root_url}#organization",
          "name" => "Noble",
          "url" => root_url,
          "logo" => "#{request.base_url}/noble-icon-v2.png"
        },
        {
          "@type" => "WebSite",
          "@id" => "#{root_url}#website",
          "url" => root_url,
          "name" => "Noble",
          "publisher" => { "@id" => "#{root_url}#organization" },
          "inLanguage" => "en"
        }
      ]
    }
  end

  def breadcrumb_json_ld(items)
    {
      "@context" => "https://schema.org",
      "@type" => "BreadcrumbList",
      "itemListElement" => items.each_with_index.map do |(name, url), index|
        { "@type" => "ListItem", "position" => index + 1, "name" => name, "item" => url }
      end
    }
  end

  def noble_javascript_importmap_tags
    importmap = Rails.application.importmap
    safe_join([
      javascript_inline_importmap_tag(importmap.to_json(resolver: self)),
      javascript_importmap_module_preload_tags(importmap, entry_point: "application"),
      tag.script('import "application"'.html_safe,
        type: "module",
        nonce: request&.content_security_policy_nonce,
        data: { cfasync: "false" })
    ], "\n")
  end

  def cart_item_count
    Cart.new({ "cart" => (session["cart"] || {}).dup }).total_quantity
  end
end
