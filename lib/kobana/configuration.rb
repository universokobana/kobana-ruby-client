# frozen_string_literal: true

module Kobana
  class Configuration
    # `open_timeout` and `timeout` are passed straight to Faraday (in seconds).
    # Both default to nil (no timeout) to preserve historical behavior; set them
    # to fail fast instead of blocking the caller when the API is slow/hanging.
    attr_accessor :api_token, :environment, :custom_headers, :debug, :api_version,
                  :open_timeout, :timeout

    def initialize
      @custom_headers = {}
      @environment = :sandbox
      # nil means "no global override" — each resource uses its own declared
      # api_version (see Resources::Base). Set this to force a version globally.
      @api_version = nil
    end

    # A copy that later changes to this configuration do not reach, not even
    # those made in place to the custom headers.
    def snapshot
      dup.tap { |copy| copy.custom_headers = custom_headers.dup }
    end

    def same_settings?(other)
      settings == other.settings
    end

    def inspect
      default_inspect = super
      default_inspect.gsub(/api_token="(.*)"/, "api_token=\"[REDACTED]\"")
    end

    protected

    def settings
      [api_token, environment&.to_sym, api_version&.to_sym, custom_headers, debug, open_timeout, timeout]
    end
  end
end
