module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyFile < Decidim::Commands::DestroyResource
          def initialize(file, current_user)
            @file = file
            @offer = file.offer
            @current_user = current_user
          end

          def call
            destroy_file!
            broadcast(:ok)
          end

          attr_reader :file, :current_user

          private
          
          def destroy_file!
            Decidim.traceability.perform_action!(:delete, file, current_user, extra_log_attributes) do
              file.destroy!
            end
          end

          def extra_log_attributes
            {
              offer: {
                id: @offer.id,
                title: @offer.title
              }
            }
          end
        end
      end
    end
  end
end