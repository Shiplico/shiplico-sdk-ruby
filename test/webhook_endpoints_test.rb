require "test_helper"

class WebhookEndpointsTest < ShiplicoTest
  ENDPOINT = { "id" => "e1", "url" => "https://shop.example.com", "events" => [ "label.created" ], "paused" => false }.freeze

  def test_only_the_creation_gives_the_secret
    stub_request(:post, "#{API}/webhook-endpoints").to_return(json(ENDPOINT.merge("secret" => "whsec_abc"), status: 201))
    stub_request(:get, "#{API}/webhook-endpoints").to_return(json({ member: [ ENDPOINT ], totalItems: 1 }))

    endpoint = client.webhook_endpoints.create(url: "https://shop.example.com", events: [ "label.created" ])

    assert_equal "whsec_abc", endpoint.secret
    refute_includes "#{endpoint.inspect} #{endpoint}", "whsec_abc"
    assert_nil client.webhook_endpoints.list.first.secret
  end

  def test_it_updates_and_deletes
    stub_request(:put, "#{API}/webhook-endpoints/e1").to_return(json(ENDPOINT))
    stub_request(:delete, "#{API}/webhook-endpoints/e1").to_return(status: 204)

    refute_predicate client.webhook_endpoints.update("e1", url: "https://shop.example.com", events: []), :paused?
    assert_nil client.webhook_endpoints.delete("e1")
  end
end
