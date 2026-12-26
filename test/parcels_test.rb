require "test_helper"

class ParcelsTest < ShiplicoTest
  PARCEL = {
    "reference" => "K7M2PQ9XWA", "order" => "/orders/A%2F1", "status" => "labelled", "carrier" => "colissimo",
    "carrierName" => "Colissimo", "service" => "home", "weight" => 1600, "trackingNumber" => "6A123",
    "isReturn" => false, "simulated" => true, "labelledAt" => "2027-01-15T10:30:00+01:00"
  }.freeze

  def test_it_reads_a_parcel
    stub_request(:get, "#{API}/parcels/K7M2PQ9XWA").to_return(json(PARCEL))

    parcel = client.parcels.retrieve("K7M2PQ9XWA")

    assert_equal "A/1", parcel.order
    assert_equal "Colissimo", parcel.carrier_name
    assert_equal "6A123", parcel.tracking_number
    assert_nil parcel.tracking_url
    assert_predicate parcel, :simulated?
    refute_predicate parcel, :return?
  end

  def test_it_filters_by_date
    stub_request(:get, "#{API}/parcels").with(query: { "labelledAt[after]" => "2027-01-01", "itemsPerPage" => "10" })
                                       .to_return(json({ member: [ PARCEL ], totalItems: 1 }))

    assert_equal 1, client.parcels.list(labelled_after: Date.new(2027, 1, 1), items_per_page: 10).count
  end
end
