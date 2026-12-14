# frozen_string_literal: true

require "rails_helper"

# Decidim 0.32 renamed Decidim::MultipleAttachmentsMethods#document_cleanup! to #attachment_cleanup!.
# A command calling a cleanup method that no longer exists fails with NoMethodError (HTTP 500)
# whenever it saves, e.g. editing a Partner event. This guard checks every command that includes
# the module: each "*_cleanup!" method it calls must be defined on the command.
RSpec.describe "Attachment cleanup methods in commands" do
  let(:command_files) do
    Dir[Rails.root.join("decidim-volunteering_plat/app/commands/**/*.rb")].select do |file|
      File.read(file).include?("MultipleAttachmentsMethods")
    end
  end

  it "finds the commands that include MultipleAttachmentsMethods" do
    expect(command_files).not_to be_empty
  end

  it "only calls cleanup methods that exist" do
    missing = command_files.flat_map do |file|
      source = File.read(file)
      klass = source.scan(/^\s*(?:module|class) (\w+)/).flatten.join("::").then { |name| "Decidim::#{name.delete_prefix("Decidim::")}".constantize }
      source.scan(/^\s*(\w+_cleanup!)/).flatten.uniq.reject do |method|
        klass.method_defined?(method) || klass.private_method_defined?(method)
      end.map { |method| "#{klass}##{method}" }
    end

    expect(missing).to eq([])
  end
end
