# frozen_string_literal: true

# Get host from Decidim organization (same way as Decidim does)
def get_decidim_host
  organization = Decidim::Organization.first
  return "http://localhost:3000" unless organization
  
  protocol = "https"
  "#{protocol}://#{organization.host}"
end

# Set the host name for URL creation using Decidim's organization host
SitemapGenerator::Sitemap.default_host = get_decidim_host
SitemapGenerator::Sitemap.public_path = "tmp/"
SitemapGenerator::Sitemap.sitemaps_host = get_decidim_host
SitemapGenerator::Sitemap.sitemaps_path = "sitemaps/"
SitemapGenerator::Sitemap.compress = true

SitemapGenerator::Sitemap.create do
  # Homepage
  add '/', priority: 1.0, changefreq: "daily"
  
  # =============================================================================
  # CUSTOM LINKS - Add your specific URLs here
  # =============================================================================

  add '/pages/help', priority: 0.9, changefreq: "monthly"
  add '/pages/o-nas', priority: 0.9, changefreq: "monthly"
  add '/aktualnosci', priority: 0.9, changefreq: "daily"
  add '/oferty/indywidualne', priority: 0.8, changefreq: "daily"
  add '/oferty/grupowe', priority: 0.8, changefreq: "daily"
  add '/organizatorzy', priority: 0.8, changefreq: "daily"
  add '/pages/kontakt', priority: 0.8, changefreq: "monthly"
end
