module Shiplico
  # A parcel and its tracking number.
  #
  # +order+ is the identifier of the order in the shop. +status+ is draft, requested, labelled, refused,
  # uncertain or cancelled. +carrier_name+ is the name to show to the buyer. +weight+ is in grams.
  # +tracking_url+ is the page of the carrier, and +tracking_page+ is the page of the shop, when it has one.
  Parcel = Data.define(:reference, :order, :status, :carrier, :carrier_name, :service, :weight, :tracking_number,
                       :tracking_url, :tracking_page, :is_return, :simulated, :labelled_at) do
    # The buyer sends this parcel back to the shop.
    alias_method :return?, :is_return
    # The label is a specimen: do not send its number to the buyer.
    alias_method :simulated?, :simulated
  end

  class Parcels
    # @api private
    def initialize(api)
      @api = api
    end

    def retrieve(reference)
      build(@api.request("GET", "/parcels/#{APIClient.escape(reference)}"))
    end

    # The dates are texts such as "2027-01-01", or Date and Time objects.
    #
    # @return [Page<Parcel>]
    def list(status: nil, tracking_number: nil, labelled_after: nil, labelled_before: nil, page: nil, items_per_page: nil)
      query = {
        "status" => status,
        "trackingNumber" => tracking_number,
        "labelledAt[after]" => date(labelled_after),
        "labelledAt[before]" => date(labelled_before),
        "page" => page,
        "itemsPerPage" => items_per_page
      }
      @api.page("/parcels", query) { build(_1) }
    end

    private

    def date(value) = value.respond_to?(:iso8601) ? value.iso8601 : value

    def build(data)
      Parcel.new(
        reference: data["reference"],
        order: APIClient.identifier(data["order"]),
        status: data["status"],
        carrier: data["carrier"],
        carrier_name: data["carrierName"],
        service: data["service"],
        weight: data["weight"],
        tracking_number: data["trackingNumber"],
        tracking_url: data["trackingUrl"],
        tracking_page: data["trackingPage"],
        is_return: data["isReturn"],
        simulated: data["simulated"],
        labelled_at: APIClient.time(data["labelledAt"])
      )
    end
  end
end
