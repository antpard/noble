require "test_helper"

class SeoControllerTest < ActionDispatch::IntegrationTest
  test "robots exposes the sitemap and allows public pages" do
    get "/robots.txt"

    assert_response :success
    assert_equal "text/plain", response.media_type
    assert_includes response.body, "User-agent: *"
    assert_includes response.body, "Allow: /"
    assert_includes response.body, "Sitemap: http://www.example.com/sitemap.xml"
  end

  test "sitemap includes public pages and available wines only" do
    get "/sitemap.xml"

    assert_response :success
    assert_equal "application/xml", response.media_type
    assert_includes response.body, "<loc>http://www.example.com/</loc>"
    assert_includes response.body, "<loc>http://www.example.com/wines</loc>"
    assert_includes response.body, "<loc>http://www.example.com/wines/crianza-de-la-tierra</loc>"
    assert_not_includes response.body, "nocturne-orange"
    assert_not_includes response.body, "/cart"
    assert_not_includes response.body, "/checkout"
  end
end
