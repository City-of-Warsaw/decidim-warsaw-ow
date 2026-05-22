# frozen_string_literal: true

module Decidim
  module Volunteering
    module Users
      class UpdateAdultStatusJob < ApplicationJob
        queue_as :default

        def perform
          user_data_to_update = find_user_data_with_birth_date
          Rails.logger.info "Found #{user_data_to_update.count} user records with birth_date to check for adult status."

          ActiveRecord::Base.transaction do
            user_data_to_update.find_each do |user_data|
              new_adult_status = calculate_adult_status(user_data.birth_date)
              
              if user_data.is_adult != new_adult_status
                Rails.logger.info "Updating adult status for user ID: #{user_data.decidim_user_id} to #{new_adult_status}"
                user_data.update!(is_adult: new_adult_status)
              end
            end
          end
        end

        private

        def find_user_data_with_birth_date
          Decidim::Volunteering::Accounts::UserAdditionalData
            .where.not(birth_date: nil)
            .where(is_adult: false)
        end

        def calculate_adult_status(birth_date)
          return false if birth_date.nil?
          
          age = Date.current.year - birth_date.year
          age -= 1 if Date.current < birth_date + age.years
          
          age >= 18
        end
      end
    end
  end
end
