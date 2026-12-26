require "minitest/autorun"
require "webmock/minitest"

require "shiplico"

class ShiplicoTest < Minitest::Test
  API = "https://api.shiplico.com"
  ORDER = {
    "@id" => "/orders/1001",
    "id" => "1001",
    "reference" => "CMD-1001",
    "status" => "blocked",
    "problems" => [ { "code" => "phone_missing", "field" => "Phone", "expected" => "A number that works",
                     "action" => "Ask the buyer for the number.", "blocking" => true } ],
    "parcels" => [ "/parcels/K7M2PQ9XWA" ],
    "placedAt" => "2027-01-15T10:30:00+01:00",
    "importedAt" => "2027-01-15T10:31:00+01:00"
  }.freeze

  # A client that writes down its waits instead of sleeping.
  def client(**options)
    client = Shiplico::Client.new("shiplico_test", **options)
    api = client.orders.instance_variable_get(:@api)
    delays = @delays = []
    api.define_singleton_method(:sleep) { |delay| delays << delay }
    client
  end

  def json(body, status: 200, **options) = { status:, body: JSON.generate(body), **options }
end
