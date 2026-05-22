module Decidim::Volunteering
  class OfferVersion < PaperTrail::Version
    self.table_name = "decidim_volunteering_offer_versions"
    self.sequence_name = "offer_versions_id_seq"
  end
end
