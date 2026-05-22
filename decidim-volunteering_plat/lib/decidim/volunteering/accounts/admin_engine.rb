# frozen_string_literal: true

module Decidim
  module Accounts
    module Registration
      # This is the engine that runs on the public interface of `Registration`.
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Accounts::Registration::Admin

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        def load_seed
          nil
        end
      end
    end
  end
end
