# frozen_string_literal: true
module Decidim
    module Ldapadminauth
        class Current < ActiveSupport::CurrentAttributes

            # return current organization
            def organization
                @organization ||= Decidim::Organization.first
            end
        end
    end
end