module Shiplico
  # What stops an order. The code never changes. The texts follow the locale of the client.
  Problem = Data.define(:code, :field, :expected, :action, :blocking) do
    alias_method :blocking?, :blocking
  end

  # An order of the shop. The API never returns the address of the buyer.
  #
  # +id+ is the identifier of the order in the shop. +status+ is pending, ready, blocked, processing,
  # labelled or excluded. +parcels+ has the references of the parcels.
  Order = Data.define(:id, :reference, :status, :problems, :parcels, :placed_at, :imported_at)

  class Orders
    # @api private
    def initialize(api)
      @api = api
    end

    # Creates the order, or updates it if it exists. Sending the same order twice changes nothing.
    #
    # @param id [String] the identifier of the order in the shop, without a slash
    # @param order [Hash] the fields of the API, such as +reference:+, +delivery_mode:+ and +recipient:+
    def upsert(id, **order)
      build(@api.request("PUT", path(id), body: APIClient.camelize(order)))
    end

    def retrieve(id)
      build(@api.request("GET", path(id)))
    end

    # @return [Page<Order>]
    def list(status: nil, reference: nil, page: nil, items_per_page: nil)
      @api.page("/orders", { status:, reference:, page:, itemsPerPage: items_per_page }) { build(_1) }
    end

    private

    def path(id) = "/orders/#{APIClient.escape(id)}"

    def build(data)
      Order.new(
        id: data["id"],
        reference: data["reference"],
        status: data["status"],
        problems: data["problems"].map { Problem.new(*_1.values_at("code", "field", "expected", "action", "blocking")) },
        parcels: data["parcels"].map { APIClient.identifier(_1) },
        placed_at: APIClient.time(data["placedAt"]),
        imported_at: APIClient.time(data["importedAt"])
      )
    end
  end
end
