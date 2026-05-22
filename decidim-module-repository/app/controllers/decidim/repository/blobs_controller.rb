# frozen_string_literal: true

module Decidim
  module Repository
    class BlobsController < ApplicationController

      include ActiveStorage::SetBlob

      def show
        redirect_to @blob.url(disposition: "inline")
      end
    end
  end
end
