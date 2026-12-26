require "test_helper"

class OrdersTest < ShiplicoTest
  def test_it_sends_an_order_with_the_names_of_the_api
    stub_request(:put, "#{API}/orders/A%2F1").to_return(json(ORDER))

    order = client(locale: "fr").orders.upsert("A/1", reference: "CMD-1001", weight_unit: "kg",
                                               recipient: { line1: "1 rue des Essais", postal_code: "76600" })

    assert_requested(:put, "#{API}/orders/A%2F1",
                     headers: { "Authorization" => "Bearer shiplico_test", "Accept-Language" => "fr",
                                "Content-Type" => "application/ld+json", "User-Agent" => "shiplico-sdk-ruby/#{Shiplico::VERSION}" },
                     body: { reference: "CMD-1001", weightUnit: "kg",
                             recipient: { line1: "1 rue des Essais", postalCode: "76600" } })
    assert_equal "blocked", order.status
    assert_equal [ "K7M2PQ9XWA" ], order.parcels
    assert_equal Time.utc(2027, 1, 15, 9, 30), order.placed_at
    assert_equal "phone_missing", order.problems.first.code
    assert_predicate order.problems.first, :blocking?
  end

  def test_it_writes_the_names_inside_a_list
    stub_request(:put, "#{API}/orders/1").to_return(json(ORDER))

    client.orders.upsert("1", reference: "CMD-1", items: [ { origin_country: "FR" } ])

    assert_requested(:put, "#{API}/orders/1", body: { reference: "CMD-1", items: [ { originCountry: "FR" } ] })
  end

  def test_a_list_goes_through_all_the_pages
    stub_request(:get, "#{API}/orders?status=blocked")
      .to_return(json({ member: [ ORDER ], totalItems: 2, view: { next: "/orders?status=blocked&page=2" } }))
    stub_request(:get, "#{API}/orders?status=blocked&page=2")
      .to_return(json({ member: [ ORDER.merge("id" => "1002") ], totalItems: 2 }))

    page = client.orders.list(status: "blocked")

    assert_equal 2, page.total_items
    assert_equal 1, page.items.size
    assert_equal %w[1001 1002], page.map(&:id)
  end

  def test_the_next_page_waits_until_it_is_needed
    stub_request(:get, "#{API}/orders").to_return(json({ member: [ ORDER ], totalItems: 2, view: { next: "/orders?page=2" } }))

    assert_equal "1001", client.orders.list.first.id
    assert_not_requested(:get, "#{API}/orders?page=2")
  end
end
