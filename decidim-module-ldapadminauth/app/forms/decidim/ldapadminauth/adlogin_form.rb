module Decidim
  module Ldapadminauth
    class AdloginForm < Decidim::Form
      attribute :login, String
      attribute :password, String

      validates :login, presence: true
      validates :password, presence: true
    end
  end
end