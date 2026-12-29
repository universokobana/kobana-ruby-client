# frozen_string_literal: true

module Kobana
  module Resources
    module Connection
      BASE_URI = {
        v2: {
          sandbox: "https://api-sandbox.kobana.com.br/v2",
          production: "https://api.kobana.com.br/v2",
          development: "http://localhost:5000/api/v2"
        },
        v1: {
          sandbox: "https://api-sandbox.kobana.com.br/v1",
          production: "https://api.kobana.com.br/v1",
          development: "http://localhost:5000/api/v1"
        }
      }.freeze

      def self.included(base)
        base.extend(ClassMethods)
      end

      module ClassMethods
        def current_configuration
          client&.configuration || Kobana.configuration
        end

        def headers(config = current_configuration)
          {
            "Authorization" => "Bearer #{config.api_token}",
            "Content-Type" => "application/json"
          }.merge(config.custom_headers)
        end

        def connection
          config = current_configuration.snapshot
          # Don't cache connection when debugging to ensure logger works
          return build_connection(config) if config.debug

          cached = @connection
          return cached.last if reusable?(cached, config)

          build_connection(config).tap { |connection| @connection = [config, connection] }
        end

        private

        # The connection carries the token, headers, base URL and timeouts it was
        # built with, so it only serves while the configuration stays the same.
        # Only the last one is kept: one per token would pile up in memory.
        # Callers read the cache once, so a thread that replaces it in between
        # cannot hand them the connection of another token.
        def reusable?(cached, config)
          !cached.nil? && cached.first.same_settings?(config)
        end

        def build_connection(config)
          Faraday.new(url: base_url(config)) do |faraday|
            faraday.request :url_encoded
            faraday.request :json
            faraday.adapter Faraday.default_adapter
            faraday.headers = headers(config)
            apply_timeouts(faraday, config)
            faraday.response :logger, logger if config.debug
          end
        end

        # Applies Faraday connect/read timeouts from the configuration when set.
        # No-op when unset, so the default behavior (no timeout) is preserved.
        def apply_timeouts(faraday, config)
          faraday.options.open_timeout = config.open_timeout if config.open_timeout
          faraday.options.timeout = config.timeout if config.timeout
        end

        public

        def multipart_connection
          config = current_configuration.snapshot
          # Don't cache connection when debugging
          return build_multipart_connection(config) if config.debug

          cached = @multipart_connection
          return cached.last if reusable?(cached, config)

          build_multipart_connection(config).tap { |connection| @multipart_connection = [config, connection] }
        end

        def build_multipart_connection(config)
          Faraday.new(url: base_url(config)) do |faraday|
            faraday.request :multipart
            faraday.request :url_encoded
            faraday.adapter :net_http
            faraday.headers = headers(config).merge(
              "Content-Type" => "multipart/form-data"
            )
            apply_timeouts(faraday, config)
            faraday.response :logger, logger if config.debug
          end
        end

        def logger
          logger = Logger.new($stdout)
          logger.formatter = proc do |severity, datetime, _progname, msg|
            redacted_msg = msg.gsub(/(Bearer|Token)\s+[A-Za-z0-9\-_.]+/, '\1 [REDACTED]')
            "#{severity} #{datetime}: #{redacted_msg}\n"
          end
          logger
        end

        def request(method, url, params_or_body = nil, options = {})
          self.errors = []
          response = if options[:multipart]
                       multipart_connection.send(method, url, params_or_body)
                     else
                       connection.send(method, url, params_or_body)
                     end
          parse_response(response)
        end

        def parse_response(response)
          body_parsed = begin
            JSON.parse(response.body, symbolize_names: true)
          rescue JSON::ParserError
            response.body
          end

          if body_parsed.is_a?(String) || body_parsed.is_a?(Array) || !body_parsed.key?(:data)
            { status: response.status, data: body_parsed }
          else
            body_parsed
          end
        end

        def base_url(config = current_configuration)
          # Prioritize client configuration api_version over class api_version
          version = config.api_version&.to_sym || api_version&.to_sym
          BASE_URI[version][config.environment&.to_sym]
        end
      end
    end
  end
end
