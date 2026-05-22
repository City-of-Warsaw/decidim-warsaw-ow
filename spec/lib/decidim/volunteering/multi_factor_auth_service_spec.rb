# frozen_string_literal: true

require "spec_helper"

# Load the service class
require_relative "../../../../decidim-volunteering_plat/app/services/decidim/volunteering/multi_factor_auth_service"

module Decidim
  module Volunteering
    RSpec.describe MultiFactorAuthService, type: :service do
      describe "#sanitize_user_agent" do
        let(:service) { MultiFactorAuthService.new(nil) }

        context "with safe User-Agent strings" do
          it "preserves normal User-Agent (except semicolons for security)" do
            agent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
            result = service.send(:sanitize_user_agent, agent)
            # Semicolons are removed for security even from safe agents
            expect(result).to eq("Mozilla/5.0 (Windows NT 10.0 Win64 x64) AppleWebKit/537.36")
          end

          it "preserves Chrome User-Agent (except semicolons for security)" do
            agent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Chrome/91.0.4472.124"
            result = service.send(:sanitize_user_agent, agent)
            # Semicolons are removed for security even from safe agents
            expect(result).to eq("Mozilla/5.0 (Macintosh Intel Mac OS X 10_15_7) Chrome/91.0.4472.124")
          end
        end

        context "with SQL injection attempts" do
          it "removes single quotes" do
            agent = "Mozilla/5.0' OR '1'='1"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include("'")
            expect(result).to eq("Mozilla/5.0 OR 1=1")
          end

          it "removes double quotes" do
            agent = 'Mozilla"5.0'
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include('"')
          end

          it "removes semicolons" do
            agent = "Mozilla/5.0; DROP TABLE users; --"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include(";")
            expect(result).to eq("Mozilla/5.0 DROP TABLE users --")
          end

          it "removes PG_SLEEP payload characters" do
            agent = "1')) AND 7203=(SELECT 7203 FROM PG_SLEEP(3))--+"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include("'")
            expect(result).not_to include('"')
            expect(result).not_to include(";")
          end

          it "removes UNION SELECT payload characters" do
            agent = "Mozilla/5.0' UNION SELECT * FROM pg_shadow--"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include("'")
          end
        end

        context "with control characters" do
          it "removes null bytes" do
            agent = "Mozilla\x00/5.0"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include("\x00")
            expect(result).to eq("Mozilla/5.0")
          end

          it "removes newlines" do
            agent = "Mozilla/5.0\nmalicious"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include("\n")
          end

          it "removes tabs" do
            agent = "Mozilla/5.0\tmalicious"
            result = service.send(:sanitize_user_agent, agent)
            expect(result).not_to include("\t")
          end
        end

        context "with edge cases" do
          it "returns 'unknown' for nil" do
            expect(service.send(:sanitize_user_agent, nil)).to eq("unknown")
          end

          it "returns 'unknown' for empty string" do
            expect(service.send(:sanitize_user_agent, "")).to eq("unknown")
          end

          it "returns 'unknown' for whitespace only" do
            expect(service.send(:sanitize_user_agent, "   ")).to eq("unknown")
          end

          it "truncates very long strings" do
            long_agent = "A" * 300
            result = service.send(:sanitize_user_agent, long_agent)
            expect(result.length).to be <= 200
          end

          it "strips leading/trailing whitespace" do
            agent = "  Mozilla/5.0  "
            expect(service.send(:sanitize_user_agent, agent)).to eq("Mozilla/5.0")
          end
        end
      end
    end
  end
end
