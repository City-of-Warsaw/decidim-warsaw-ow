# frozen_string_literal: true

module Decidim
  module Volunteering
    # WUM-2819: Decidim 0.32 renamed document_cleanup! to attachment_cleanup! and made it remove every attachment the
    # form does not keep. Event and offer forms keep only documents, while gallery photos hang on the same association,
    # so attachment_cleanup! deleted the gallery. This keeps the pre-0.32 behaviour: only documents are cleaned up.
    module DocumentCleanup
      def document_cleanup!
        attachments_attached_to.documents.each { |document| document.destroy! unless keep_ids.include?(document.id) }
        attachments_attached_to.reload
        attachments_attached_to.instance_variable_set(:@documents, nil)
      end
    end
  end
end
