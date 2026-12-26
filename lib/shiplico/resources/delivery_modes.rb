module Shiplico
  # What the buyer pays in a country, up to a weight. +max_weight+ is in grams and +amount+ is in cents.
  DeliveryPrice = Data.define(:country, :max_weight, :amount)

  # A way to deliver that the merchant offers at the checkout.
  #
  # +name+ goes in the field +delivery_mode:+ of the order. +description+ is the delay, or another text for the
  # buyer. The delivery is free from +free_from+, an amount of goods in cents.
  DeliveryMode = Data.define(:id, :name, :description, :carrier, :carrier_name, :service, :currency, :free_from, :prices) do
    # Gives what the buyer pays, in cents.
    #
    # @param country [String] such as "FR"
    # @param weight [Numeric] in grams
    # @param goods [Integer, nil] the amount of the goods, in cents. Without it, the delivery is never free
    # @param postal_code [String, nil] tells the French overseas territories apart when the country is France
    # @return [Integer, nil] nil when the mode does not go to this country, or when the cart is too heavy
    def price_for(country:, weight:, goods: nil, postal_code: nil)
      destination = DeliveryModes.territory(country.upcase, postal_code)
      price = prices.select { _1.country == destination && weight <= _1.max_weight }.min_by(&:max_weight)
      return if price.nil?

      free_from && goods && goods >= free_from ? 0 : price.amount
    end
  end

  class DeliveryModes
    TERRITORIES = {
      "97133" => "BL", "97150" => "MF", "971" => "GP", "972" => "MQ", "973" => "GF", "974" => "RE", "975" => "PM",
      "976" => "YT", "986" => "WF", "987" => "PF", "988" => "NC"
    }.freeze
    private_constant :TERRITORIES

    # A buyer can choose the country France for an overseas territory, which has its own prices.
    #
    # @api private
    def self.territory(country, postal_code)
      return country unless country == "FR"

      code = postal_code.to_s.delete(" ")
      TERRITORIES[code] || TERRITORIES[code[0, 3]] || country
    end

    # @api private
    def initialize(api)
      @api = api
    end

    # Gives the modes that the merchant offers at the checkout.
    #
    # Keep a copy of them, and read them again when the event delivery_modes.updated arrives.
    #
    # @return [Array<DeliveryMode>]
    def list
      @api.page("/delivery-modes", {}) { build(_1) }.items
    end

    private

    def build(data)
      prices = data["prices"].map { DeliveryPrice.new(*_1.values_at("country", "maxWeight", "amount")) }

      DeliveryMode.new(*data.values_at("id", "name", "description", "carrier", "carrierName", "service", "currency", "freeFrom"), prices)
    end
  end
end
