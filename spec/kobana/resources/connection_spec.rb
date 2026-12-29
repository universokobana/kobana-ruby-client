# frozen_string_literal: true

require "spec_helper"

# The :multipart middleware is required lazily by upload resources; load it here
# so build_multipart_connection can be exercised in isolation.
require "faraday/multipart"

RSpec.describe Kobana::Resources::Connection do
  # Any resource includes Connection; use a concrete one to reach the builders.
  let(:resource_class) { Kobana::Resources::Charge::Pix }

  let(:config) do
    Kobana::Configuration.new.tap do |c|
      c.api_token = "ANYTOKEN"
      c.environment = :sandbox
    end
  end

  def build_connection(cfg)
    resource_class.send(:build_connection, cfg)
  end

  def build_multipart_connection(cfg)
    resource_class.send(:build_multipart_connection, cfg)
  end

  describe "configuration changed after the first request" do
    let(:resource_class) { Class.new(Kobana::Resources::Charge::Pix) }
    let(:tokens) { %w[TOKEN_A TOKEN_B TOKEN_A] }

    around do |example|
      original = Kobana.configuration
      Kobana.configuration = config
      example.run
    ensure
      Kobana.configuration = original
    end

    def token_sent(connection)
      connection.headers["Authorization"]
    end

    %i[connection multipart_connection].each do |name|
      context "with #{name}" do
        subject(:connection) { resource_class.public_send(name) }

        before { resource_class.public_send(name) }

        it "is reused while nothing changes" do
          expect(resource_class.public_send(name)).to equal(connection)
        end

        it "sends each new token, and goes back to the first one" do
          sent = tokens.map do |token|
            Kobana.configure { |c| c.api_token = token }
            token_sent(resource_class.public_send(name))
          end

          expect(sent).to eq(tokens.map { |token| "Bearer #{token}" })
        end

        it "follows the environment, the API version and the timeouts" do
          Kobana.configure do |c|
            c.environment = :production
            c.api_version = :v1
            c.timeout = 7
          end

          expect(connection.url_prefix.to_s).to eq("https://api.kobana.com.br/v1")
          expect(connection.options.timeout).to eq(7)
        end

        it "follows a custom header changed in place" do
          Kobana.configuration.custom_headers["X-Account"] = "1"

          expect(connection.headers["X-Account"]).to eq("1")
        end
      end
    end

    it "follows a client reconfigured after its first request" do
      client = Kobana::Client.new(api_token: "TOKEN_A")
      client.charge.pix.connection
      client.configure { |c| c.api_token = "TOKEN_B" }

      expect(token_sent(client.charge.pix.connection)).to eq("Bearer TOKEN_B")
    end
  end

  describe "HTTP timeouts" do
    it "are nil by default (no behavior change)" do
      conn = build_connection(config)

      expect(conn.options.open_timeout).to be_nil
      expect(conn.options.timeout).to be_nil
    end

    it "are applied to the connection when configured" do
      config.open_timeout = 2
      config.timeout = 8

      conn = build_connection(config)

      expect(conn.options.open_timeout).to eq(2)
      expect(conn.options.timeout).to eq(8)
    end

    it "are applied to the multipart connection when configured" do
      config.open_timeout = 3
      config.timeout = 9

      conn = build_multipart_connection(config)

      expect(conn.options.open_timeout).to eq(3)
      expect(conn.options.timeout).to eq(9)
    end
  end
end
