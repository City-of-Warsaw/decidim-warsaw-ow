# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module UrlHelper

      def iframe_video?(url)
        vimeo_video?(url) || youtube_video?(url)
      end

      def vimeo_video?(url)
        regex = /(?:vimeo\.com\/(?:channels\/(?:\w+\/)?|groups\/([^\/]*)\/videos\/|album\/(\d+)\/video\/|video\/|)(\d+)(?:$|\/|\?))/
        regex.match?(url)
      end

      def youtube_video?(url)
        regex = /(?:youtube(?:-nocookie)?\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})/
        regex.match?(url)
      end

      def embed_video_url(url)
        return nil if url.blank?

        youtube_regex = /(?:youtube(?:-nocookie)?\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})/
        youtube_match = url.match(youtube_regex)

        if youtube_match
          video_id = youtube_match[1]
          return "https://www.youtube.com/embed/#{video_id}"
        end

        vimeo_regex = /(?:vimeo\.com\/(?:channels\/(?:\w+\/)?|groups\/([^\/]*)\/videos\/|album\/(\d+)\/video\/|video\/|)(\d+)(?:$|\/|\?))/
        vimeo_match = url.match(vimeo_regex)

        if vimeo_match
          video_id = vimeo_match[3]
          return "https://player.vimeo.com/video/#{video_id}"
        end

        nil
      end

    end
  end
end
