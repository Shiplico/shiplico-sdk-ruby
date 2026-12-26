require "test_helper"

class DeliveryModesTest < ShiplicoTest
  MODE = {
    "id" => "01a2b37d-e983-759f-9665-cf30719afbec", "name" => "Express delivery", "description" => "1 working day",
    "carrier" => "ups", "carrierName" => "UPS", "service" => "ups_standard", "currency" => "EUR", "freeFrom" => 6000,
    "prices" => [
      { "country" => "FR", "maxWeight" => 30_000, "amount" => 1990 },
      { "country" => "FR", "maxWeight" => 1000, "amount" => 990 },
      { "country" => "RE", "maxWeight" => 1000, "amount" => 2490 }
    ]
  }.freeze

  def test_it_lists_the_delivery_modes
    modes = list(MODE, MODE.except("description", "freeFrom"))

    assert_equal [ "Express delivery", "UPS", 6000 ], [ modes[0].name, modes[0].carrier_name, modes[0].free_from ]
    assert_nil modes[1].description
    assert_nil modes[1].free_from
  end

  def test_it_gives_the_price_of_a_cart
    mode = list(MODE).first

    assert_equal 990, mode.price_for(country: "FR", weight: 1000, goods: 5999)
    assert_equal 1990, mode.price_for(country: "fr", weight: 1000.5)
    assert_equal 0, mode.price_for(country: "FR", weight: 100, goods: 6000)
    assert_nil mode.price_for(country: "FR", weight: 30_001)
    assert_nil mode.price_for(country: "CH", weight: 100, goods: 9000)
  end

  def test_an_overseas_territory_has_its_own_prices
    mode = list(MODE).first

    assert_equal 2490, mode.price_for(country: "FR", weight: 100, postal_code: "97400")
    assert_nil mode.price_for(country: "FR", weight: 100, postal_code: "97133")
  end

  private

  def list(*modes)
    stub_request(:get, "#{API}/delivery-modes").to_return(json({ member: modes, totalItems: modes.size }))
    client.delivery_modes.list
  end
end
