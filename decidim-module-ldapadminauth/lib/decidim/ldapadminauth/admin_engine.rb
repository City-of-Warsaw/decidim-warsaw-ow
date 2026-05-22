# frozen_string_literal: true

module Decidim
  module Ldapadminauth
    # This is the engine that runs on the public interface of `Ldapadminauth`.
    class AdminEngine < ::Rails::Engine
      isolate_namespace Decidim::Ldapadminauth::Admin

      paths["db/migrate"] = nil
      paths["lib/tasks"] = nil

      routes do
        # Add admin engine routes here
        # resources :ldapadminauth do
        #   collection do
        #     resources :exports, only: [:create]
        #   end
        # end
        # root to: "ldapadminauth#index"
      end

      def load_seed
        nil
      end
    end
  end
end
