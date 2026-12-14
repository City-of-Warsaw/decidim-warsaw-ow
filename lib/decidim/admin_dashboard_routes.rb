# frozen_string_literal: true

module Decidim
  # Decidim 0.30 keeps organization admin routes behind this constraint.
  # Module engines that append routes on the admin engine have to use the
  # same constraint, otherwise those paths are reachable without a session.
  module AdminDashboardRoutes
    # Paths served by admin engines. The dashboard constraint calls
    # warden.authenticate!, which redirects anonymous users to the sign in page
    # and stores the current URL. A mount at "/" matches every unmatched path,
    # so that redirect must run only for these prefixes.
    # Decidim 0.32 prefixes admin with the locale (/pl/admin). Engines mounted at
    # the application root still need the unprefixed form.
    # The constraint is evaluated after the router consumes the "/:locale"
    # prefix, so script_name may already be "/pl" on public paths. The check
    # therefore uses the full request path (script_name + path_info).
    ADMIN_PATH = %r{\A/(?:[a-z]{2}(?:-[A-Z]{2})?/)?(admin|knowledge)(/|\z)}

    def self.constrain(mapper, &)
      mapper.constraints(->(request) { allow?(request) }, &)
    end

    def self.allow?(request)
      return false unless request.path.match?(ADMIN_PATH)

      ::Decidim::Admin::OrganizationDashboardConstraint.new(request).matches?
    end
  end
end
