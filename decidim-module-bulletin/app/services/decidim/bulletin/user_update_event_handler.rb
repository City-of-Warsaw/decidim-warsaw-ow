module Decidim
    module Bulletin
        class UserUpdateEventHandler
            def initialize(user, changes)
                @user = user
                @changes = changes
            end

            def process
                return unless @user && @changes

                # When the account is being anonymized (deleted), remove all subscriptions
                # instead of updating them with a blank email, which would violate the
                # unique index on (bulletin_list_id, email).
                if account_being_deleted?
                    Decidim::Bulletin::ListSubscription.where(user_id: @user.id).delete_all
                    return
                end

                Decidim::Bulletin::ListSubscription.transaction do
                    subscriptions = Decidim::Bulletin::ListSubscription.where(
                        user_id: @user.id
                    )

                    subscriptions.find_each do |subscription|
                        subscription.update!(
                            email: @user.email,
                            gdpr_accepted: @user.tos_accepted?
                        )
                    end
                end
            end

            private

            # Returns true when the user account is being anonymized/deleted.
            # Decidim blanks the email and sets deleted_at during account removal.
            def account_being_deleted?
                @user.email.blank? || @user.deleted_at.present?
            end
        end
    end
end
