require "test_helper"

class PickupPointsTest < ShiplicoTest
  POINT = {
    "id" => "066974", "network" => "mondial_relay", "name" => "Corner Shop", "address" => "8 Test Street",
    "postalCode" => "76600", "city" => "Le Havre", "latitude" => 49.49
  }.freeze

  def test_it_finds_the_points_near_an_address
    stub_request(:get, "#{API}/pickup-points")
      .with(query: { "deliveryMode" => "Pickup point", "country" => "FR", "postalCode" => "76600", "weight" => "1600" })
      .to_return(json({ member: [ POINT ], totalItems: 1 }))

    point = client.pickup_points.list(delivery_mode: "Pickup point", country: "FR", postal_code: "76600", weight: 1600).first

    assert_equal "066974", point.id
    assert_equal "mondial_relay", point.network
    assert_equal "76600", point.postal_code
    assert_in_delta 49.49, point.latitude
    assert_nil point.longitude
  end
end
