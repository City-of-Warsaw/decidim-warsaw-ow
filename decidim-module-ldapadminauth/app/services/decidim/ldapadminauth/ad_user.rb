# frozen_string_literal: true

# Mapowanie danych uzytkownika z Active Directory
module Decidim
  module Ldapadminauth
    class AdUser

      attr_reader :user_attrs

      def initialize(dn, login, firstName, lastName, email, groups)
        @dn = dn
        @ad_name = login.gsub(".", "_") # replace dot with underscore
        @email = email
        @first_name = firstName
        @last_name = lastName
        @groups = groups

      end

      def ad_dn
        @dn
      end

      # return login to AD system
      def ad_name
        @ad_name
      end

      def email
        @email.downcase
      end

      def first_name
         @first_name
      end

      def last_name
        @last_name
      end

      def groups
        @groups
      end  

    end
  end
end