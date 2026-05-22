module Decidim
    module Bulletin
        module Admin
            class ListSubscriptionForm < Decidim::Form
                attribute :user_type 
                attribute :user_id, Integer  # Change from :user to :user_id
                attribute :email, String
                
                # Bulk import attributes
                attribute :bulk_emails_text, String
                attribute :bulk_emails_file
                
                validate :validate_email
                validate :validate_bulk_import
                
                def user_types
                    return { 
                        existing_user_option: "existing_user_option", 
                        external_user_option: "external_user_option", 
                        bulk_import_option: "bulk_import_option" 
                    }
                end

                def user
                    @user ||= User.find_by(id: user_id)
                end

                def validate_email
                    if user_type == 'existing_user_option' && !user
                        errors.add(:user_id, I18n.t('user_required_when_existing_user_option_selected', scope: "decidim.admin.bulletin.lists.subscriptions.form"))
                    elsif user_type == 'external_user_option'
                        if !email || email.strip == ''
                            errors.add(:email, I18n.t('email_required_when_external_user_option_selected', scope: "decidim.admin.bulletin.lists.subscriptions.form"))
                        elsif !valid_email_format?(email)
                            errors.add(:email, I18n.t('email_invalid_format', scope: "decidim.admin.bulletin.lists.subscriptions.form"))
                        end
                    end
                end
                
                def validate_bulk_import
                    return unless user_type == 'bulk_import_option'
                    
                    # Email validation will be done in command to provide better error messages
                end
                
                def extract_emails_from_bulk
                    emails = []
                    
                    # Extract from text input
                    if bulk_emails_text.present?
                        # Split by commas and newlines only (not spaces)
                        text_emails = bulk_emails_text.split(/[,\n\r]+/).map(&:strip).reject(&:blank?)
                        emails.concat(text_emails)
                    end
                    
                    # Extract from CSV file
                    if bulk_emails_file.present? && bulk_emails_file.respond_to?(:path)
                        csv_emails = parse_csv_file(bulk_emails_file)
                        emails.concat(csv_emails)
                    end
                    
                    # Remove duplicates and validate format
                    emails.uniq.select { |email| valid_email_format?(email) }
                end
                
                def extract_emails_with_validation
                    all_emails = []
                    csv_error = nil
                    
                    # Extract from text input
                    if bulk_emails_text.present?
                        # Split by commas and newlines only (not spaces)
                        text_emails = bulk_emails_text.split(/[,\n\r]+/).map(&:strip).reject(&:blank?)
                        all_emails.concat(text_emails)
                    end
                    
                    # Extract from CSV file
                    if bulk_emails_file.present? && bulk_emails_file.respond_to?(:path)
                        result = parse_csv_file(bulk_emails_file)
                        all_emails.concat(result[:emails])
                        csv_error = result[:error]
                    end
                    
                    # Remove duplicates
                    all_emails = all_emails.uniq
                    
                    # Separate valid and invalid emails
                    valid_emails = []
                    invalid_emails = []
                    
                    all_emails.each do |email|
                        if valid_email_format?(email)
                            valid_emails << email
                        else
                            invalid_emails << email
                        end
                    end
                    
                    { valid: valid_emails, invalid: invalid_emails, csv_error: csv_error }
                end
                
                private
                
                def parse_csv_file(file)
                    require 'csv'
                    emails = []
                    error_message = nil
                    
                    begin
                        # Try to detect encoding and parse CSV with multiple encoding attempts
                        # Supported encodings:
                        # - UTF-8: Standard modern encoding
                        # - CP1250: ANSI for Central/Eastern Europe (Polish, Czech, Slovak, Hungarian, etc.)
                        # - Windows-1252: Western European Windows encoding
                        # - ISO-8859-1 (Latin-1): Western European standard
                        # - ISO-8859-2 (Latin-2): Central/Eastern European standard
                        encodings_to_try = ['UTF-8', 'CP1250', 'Windows-1252', 'ISO-8859-1', 'ISO-8859-2']
                        
                        parsed = false
                        last_error = nil
                        
                        encodings_to_try.each do |encoding|
                            begin
                                # First, read the file content with the specified encoding and convert to UTF-8
                                file_content = File.read(file.path, encoding: "#{encoding}:UTF-8", 
                                                        invalid: :replace, undef: :replace, replace: '')
                                
                                # Then parse the UTF-8 content as CSV
                                CSV.parse(file_content, headers: false) do |row|
                                    # Try to find email in any column
                                    row.each do |cell|
                                        next if cell.blank?
                                        
                                        # Extract ALL potential emails (including with international characters)
                                        # This liberal regex catches anything that looks like email
                                        # Validation will be done later in valid_email_format?
                                        email_match = cell.to_s.match(/[^\s,]+@[^\s,]+/)
                                        if email_match
                                            emails << email_match[0]
                                        end
                                    end
                                end
                                
                                parsed = true
                                Rails.logger.info "Successfully parsed CSV with #{encoding} encoding"
                                break  # Successfully parsed, exit the encoding loop
                                
                            rescue Encoding::InvalidByteSequenceError, Encoding::UndefinedConversionError => e
                                # Try next encoding
                                last_error = e
                                Rails.logger.debug "Failed to parse with #{encoding}: #{e.message}"
                                emails = []  # Clear any partial results
                                next
                            rescue CSV::MalformedCSVError => e
                                # CSV structure error - try next encoding as it might be encoding-related
                                last_error = e
                                Rails.logger.debug "CSV error with #{encoding}: #{e.message}"
                                emails = []  # Clear any partial results
                                next
                            end
                        end
                        
                        unless parsed
                            error_message = I18n.t('csv_encoding_error', scope: "decidim.admin.bulletin.lists.subscriptions.form")
                            Rails.logger.error "Error parsing CSV file: Could not detect valid encoding. Last error: #{last_error&.message}"
                        end
                        
                    rescue => e
                        error_message = I18n.t('csv_parse_error', scope: "decidim.admin.bulletin.lists.subscriptions.form", error: e.message)
                        Rails.logger.error "Error parsing CSV file: #{e.message}"
                        Rails.logger.error e.backtrace.join("\n")
                    end
                    
                    { emails: emails, error: error_message }
                end
                
                def valid_email_format?(email)
                    return false if email.blank?
                    # Use ASCII-only validation to be consistent with Decidim user registration
                    # Standard email format: local-part@domain with ASCII characters only
                    email_regex = /\A[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}\z/
                    email.match?(email_regex)
                end
            end
        end
    end
end