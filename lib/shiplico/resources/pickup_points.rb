module Shiplico
  # A place where the buyer can collect the parcel.
  #
  # +id+ and +network+ go in the fields +pickup_point:+ and +pickup_network:+ of the order. +latitude+ and
  # +longitude+ are nil when the carrier does not give them.
  PickupPoint = Data.define(:id, :network, :name, :address, :postal_code, :city, :latitude, :longitude)

  class PickupPoints
    # @api private
    def initialize(api)
      @api = api
    end

    # Finds the open points near an address.
    #
    # @param delivery_mode [String] the delivery mode of your shop. A delivery rule must link it to a service with a pickup point
    # @param country [String] such as "FR"
    # @param weight [Integer, nil] in grams
    # @return [Array<PickupPoint>]
    def list(delivery_mode:, country:, postal_code:, city: nil, weight: nil)
      @api.page("/pickup-points", { deliveryMode: delivery_mode, country:, postalCode: postal_code, city:, weight: }) { build(_1) }.items
    end

    private

    def build(data)
      PickupPoint.new(*data.values_at("id", "network", "name", "address", "postalCode", "city", "latitude", "longitude"))
    end
  end
end
