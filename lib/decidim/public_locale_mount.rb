# frozen_string_literal: true

module Decidim
  # Mounts public custom engines under Decidim 0.32's "/:locale" scope and
  # redirects the previous unprefixed paths. Authentication and API mounts
  # stay outside this helper so their URLs do not change.
  module PublicLocaleMount
    PREFIXES = %w[
      rejestracja
      oferty
      subskrypcja-ofert
      wydarzenia
      moje-wydarzenia
      aktualnosci
      organizatorzy
      baza-wiedzy
      moje-wolontariaty
      pochwal-organizatora
      mapa-strony
    ].freeze

    class UnprefixedConstraint
      def matches?(request)
        prefix = request.path.split("/")[1]
        return false if prefix.blank?
        return false if Decidim::ALLOWED_LOCALES.include?(prefix)

        PREFIXES.include?(prefix)
      end
    end

    class Redirector
      def call(_params, request)
        locale_redirect({}, request, request.path)
      end

      def locale_redirect(params, request, path)
        redirector.locale_redirect(params, request, path)
      end

      private

      def redirector
        @redirector ||= Class.new do
          include Decidim::Routes::LocaleRedirects
        end.new
      end
    end

    def self.draw(mapper, engine, at: "/", **mount_options)
      require "decidim/routes/locale_redirects"
      mapper.extend(Decidim::Routes::LocaleRedirects)
      mapper.scope "/:locale", **mapper.locale_scope_options do
        mapper.mount(engine, **mount_options.merge(at: at))
      end
    end

    def self.redirect_path(request, path)
      Redirector.new.locale_redirect({}, request, path)
    end
  end
end
