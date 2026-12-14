# frozen_string_literal: true

require "spec_helper"
require "stringio"
require "active_support"
require "active_support/logger"
require "active_support/tagged_logging"
require_relative "../../lib/multi_io"

RSpec.describe MultiIO do
  let(:stdout) { StringIO.new }
  let(:file) { StringIO.new }
  let(:logger) do
    base = ActiveSupport::Logger.new(described_class.new(stdout, file))
    base.formatter = Logger::Formatter.new
    ActiveSupport::TaggedLogging.new(base)
  end

  it "writes the same line to every target" do
    logger.info("Started GET /")

    expect(stdout.string).to include("Started GET /")
    expect(stdout.string).to eq(file.string)
  end

  # Regression for WUM-2759: dotenv clones Rails.logger with a "dotenv" tag during boot.
  it "keeps request tags on every target after the logger is cloned with its own tag" do
    ActiveSupport::TaggedLogging.new(logger).tagged("dotenv")

    logger.tagged("1-6ad1fe18-78b2674620eaccec01152499") { logger.info("Started GET /") }

    [stdout, file].each do |io|
      expect(io.string).to include("[1-6ad1fe18-78b2674620eaccec01152499] Started GET /")
      expect(io.string).not_to include("dotenv")
    end
  end

  it "closes every target" do
    described_class.new(stdout, file).close

    expect([stdout, file]).to all(be_closed)
  end
end
