# frozen_string_literal: true

module Kobana
  module Resources
    module Charge
      class BankBillet < Base
        self.primary_key = :id
        self.api_version = :v1
        self.resource_endpoint = "bank_billets"

        # rubocop:disable-next Naming/PredicateMethod
        def cancel
          response = request(:put, "#{uri}/cancel")
          case response[:status]
          when 204
            true
          else
            false
          end
        end
      end
    end
  end
end
