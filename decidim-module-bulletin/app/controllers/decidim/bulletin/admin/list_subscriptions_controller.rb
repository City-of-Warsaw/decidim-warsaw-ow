module Decidim
  module Bulletin
    module Admin
      class ListSubscriptionsController < Decidim::Bulletin::Admin::ApplicationController
        include Decidim::Paginable
        layout "decidim/admin/bulletin"
        before_action :enforce_permission_to_admin_bulletin
        before_action :load_bulletin_list
        before_action :set_root_breadcrumb_item

          def index
            @items = Decidim::Bulletin::ListSubscription
              .where(bulletin_list_id:  @bulletin_list.id, unsubscribed_at: nil)
              .page(params[:page])
              .per(params[:per_page])
              .order(:id)
          end

          def new
            @form = form(Decidim::Bulletin::Admin::ListSubscriptionForm).instance
            add_breadcrumb_item t("add_subscription", scope: "decidim.admin.bulletin.lists.subscriptions.actions", list_name: @bulletin_list.name), decidim_admin_bulletin.new_bulletin_list_subscription_path
          end
          
          def create
            @form = form(Decidim::Bulletin::Admin::ListSubscriptionForm).from_params(params)
            
            if @form.user_type == 'bulk_import_option'
              # Handle bulk import
              Decidim::Bulletin::Admin::ListSubscriptions::BulkCreateListSubscriptionCommand.call(@form, @bulletin_list) do
                on(:ok) do |result|
                  message_parts = [build_bulk_success_message(result)]
                  
                  # Add warning about invalid emails if any
                  if result[:invalid_count] > 0
                    invalid_preview = result[:invalid_emails].first(5).join(", ")
                    invalid_preview += "..." if result[:invalid_count] > 5
                    message_parts << t("decidim.admin.bulletin.lists.subscriptions.bulk_create.invalid_emails", 
                                      count: result[:invalid_count],
                                      examples: invalid_preview)
                  end
                  
                  flash[:notice] = message_parts.join(" ")
                  redirect_to bulletin_list_subscriptions_path
                end

                on(:invalid) do
                  # Show detailed error messages for bulk import
                  error_messages = []
                  
                  if @form.errors[:bulk_emails_file].any?
                    error_messages << @form.errors[:bulk_emails_file].join(". ")
                  end
                  
                  if @form.errors[:bulk_emails_text].any?
                    error_messages << @form.errors[:bulk_emails_text].join(". ")
                  end
                  
                  if error_messages.empty?
                    error_messages << t("decidim.admin.bulletin.lists.subscriptions.create.invalid")
                  end
                  
                  flash.now[:alert] = error_messages.join(" ")
                  render :new and return
                end
              end
            else
              # Handle single subscription (existing logic)
              Decidim::Bulletin::Admin::ListSubscriptions::CreateListSubscriptionCommand.call(@form, @bulletin_list) do
                on(:ok) do
                  flash[:notice] = t("decidim.admin.bulletin.lists.subscriptions.create.success")
                  redirect_to bulletin_list_subscriptions_path
                end

                on(:invalid) do
                  flash.now[:alert] = t("decidim.admin.bulletin.lists.subscriptions.create.invalid")
                  render :new and return
                end
              end
            end
          end

          def export_csv
            enforce_permission_to_admin_bulletin
            
            # Get subscriptions to export
            subscriptions = Decidim::Bulletin::ListSubscription
              .where(bulletin_list_id: @bulletin_list.id, unsubscribed_at: nil)
              .order(:id)

            form = ExportBulletinListSubscriptionsForm.from_params(
              format: 'csv'
            )

            ExportBulletinListSubscriptions.call(@bulletin_list, subscriptions, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: "attachment"
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.admin.bulletin.lists.subscriptions.export")
                redirect_back(fallback_location: bulletin_list_subscriptions_path(@bulletin_list))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.admin.bulletin.lists.subscriptions.export")
                redirect_back(fallback_location: bulletin_list_subscriptions_path(@bulletin_list))
              end
            end
          end

          def export_xlsx
            enforce_permission_to_admin_bulletin
            
            # Get subscriptions to export
            subscriptions = Decidim::Bulletin::ListSubscription
              .where(bulletin_list_id: @bulletin_list.id, unsubscribed_at: nil)
              .order(:id)

            form = ExportBulletinListSubscriptionsForm.from_params(
              format: 'xlsx'
            )

            ExportBulletinListSubscriptions.call(@bulletin_list, subscriptions, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: "attachment"
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.admin.bulletin.lists.subscriptions.export")
                redirect_back(fallback_location: bulletin_list_subscriptions_path(@bulletin_list))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.admin.bulletin.lists.subscriptions.export")
                redirect_back(fallback_location: bulletin_list_subscriptions_path(@bulletin_list))
              end
            end
          end

          def destroy
            @model = find_subscription
            return unless @model
            
            Decidim::Bulletin::Admin::ListSubscriptions::DeleteListSubscriptionCommand.call(@model) do
              on(:ok) do
                flash[:notice] = t("decidim.admin.bulletin.lists.subscriptions.delete.success")
                redirect_to action: :index
              end
              
              on(:invalid) do |message|
                flash[:alert] = message || t("decidim.admin.bulletin.lists.subscriptions.delete.error")
                redirect_to action: :index
              end
            end
          end

          private
          
          def build_bulk_success_message(result)
            message_parts = []
            message_parts << t("decidim.admin.bulletin.lists.subscriptions.bulk_create.total_processed", count: result[:total_processed])
            message_parts << t("decidim.admin.bulletin.lists.subscriptions.bulk_create.successful", count: result[:successful]) if result[:successful] > 0
            message_parts << t("decidim.admin.bulletin.lists.subscriptions.bulk_create.duplicates", count: result[:duplicates]) if result[:duplicates] > 0
            message_parts << t("decidim.admin.bulletin.lists.subscriptions.bulk_create.errors", count: result[:errors]) if result[:errors] > 0
            
            message_parts.join(". ")
          end
          
          def find_subscription
            subscription = Decidim::Bulletin::ListSubscription.find_by(id: params[:id])
            if subscription.nil?
              flash[:alert] = t("decidim.admin.bulletin.lists.subscriptions.delete.not_found", id: params[:id])
              redirect_to action: :index
              return nil
            end
            subscription
          end
        
          def load_bulletin_list
            @bulletin_list ||= Decidim::Bulletin::List.find(params[:bulletin_list_id])
          end

          def set_root_breadcrumb_item
            add_breadcrumb_item t("lists", scope: "decidim.admin.bulletin.menu"), decidim_admin_bulletin.bulletin_lists_path
            add_breadcrumb_item t("page_title", scope: "decidim.admin.bulletin.lists.subscriptions", list_name: @bulletin_list.name), decidim_admin_bulletin.bulletin_list_subscriptions_path
          end
          
          def enforce_permission_to_admin_bulletin
            enforce_permission_to :manage, :bulletin
          end
        end
      end
    end
  end

