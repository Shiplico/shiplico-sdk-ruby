module Shiplico
  # Calls the API of Shiplico for one shop. Several threads can share one client.
  class Client
    API_URL = "https://api.shiplico.example"

    attr_reader :delivery_modes, :orders, :parcels, :pickup_points, :webhook_endpoints

    # @param api_key [String] the key of the shop. The default is the environment variable SHIPLICO_KEY
    # @param locale [String, nil] the language of the problems: "en" or "fr"
    # @param max_retries [Integer] the number of new attempts after a failure
    # @param timeout [Numeric] the time to wait for an answer, in seconds
    # @param base_url [String] another address of the API, for your tests
    def initialize(api_key = ENV["SHIPLICO_KEY"], locale: nil, max_retries: 2, timeout: 30, base_url: API_URL)
      raise Error, "Give an API key, or set SHIPLICO_KEY." if api_key.to_s.empty?

      api = APIClient.new(api_key:, base_url:, locale:, max_retries:, timeout:)
      @delivery_modes = DeliveryModes.new(api)
      @orders = Orders.new(api)
      @parcels = Parcels.new(api)
      @pickup_points = PickupPoints.new(api)
      @webhook_endpoints = WebhookEndpoints.new(api)
    end
  end
end
