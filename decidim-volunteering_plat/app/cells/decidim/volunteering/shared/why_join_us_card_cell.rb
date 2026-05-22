# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      class WhyJoinUsCardCell < Decidim::ViewModel

        def counter
          model[:counter]
        end

        def counter_text
          model[:counter_text]
        end

        def subtext
          model[:subtext]
        end
      end
    end
  end
end
