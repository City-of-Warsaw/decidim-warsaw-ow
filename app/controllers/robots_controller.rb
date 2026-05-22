# frozen_string_literal: true

class RobotsController < ApplicationController

  def index
    @host = request.base_url
    render formats: [:text], expires_in: 1.day, public: true
  end
end
