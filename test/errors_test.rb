require "test_helper"

class ErrorsTest < ShiplicoTest
  {
    400 => Shiplico::InvalidRequestError, 401 => Shiplico::AuthenticationError, 403 => Shiplico::PermissionDeniedError,
    404 => Shiplico::NotFoundError, 409 => Shiplico::ConflictError, 422 => Shiplico::InvalidRequestError,
    429 => Shiplico::RateLimitError, 418 => Shiplico::APIError
  }.each do |status, error|
    define_method(:"test_the_status_#{status}_has_its_error") do
      stub_request(:get, "#{API}/orders/1").to_return(json({ detail: "Because." }, status:, headers: { "Retry-After" => "60" }))

      raised = assert_raises(error) { client.orders.retrieve("1") }

      assert_instance_of error, raised
      assert_equal "Because.", raised.message
      assert_equal status, raised.status
    end
  end

  def test_a_refused_field_is_named
    violation = { propertyPath: "reference", message: "This value should not be blank." }
    stub_request(:put, "#{API}/orders/1").to_return(json({ violations: [ violation ] }, status: 422))

    error = assert_raises(Shiplico::InvalidRequestError) { client.orders.upsert("1", reference: "") }

    assert_equal [ Shiplico::Violation.new("reference", "This value should not be blank.") ], error.violations
  end

  def test_an_error_can_be_a_text
    stub_request(:get, "#{API}/orders").to_return(status: 401, body: "Not privileged to request the resource.")

    error = assert_raises(Shiplico::AuthenticationError) { client.orders.list }
    assert_equal "The API answered with the status 401.", error.message
  end

  def test_it_tries_again_after_a_failure
    stub_request(:put, "#{API}/orders/1001").to_raise(Errno::ECONNREFUSED).then.to_return(status: 503).then.to_return(json(ORDER))

    assert_equal "1001", client.orders.upsert("1001", reference: "CMD-1001").id
    assert_equal [ 0.5, 1.0 ], @delays
  end

  def test_it_stops_after_the_last_attempt
    stub = stub_request(:get, "#{API}/orders/1001").to_timeout

    error = assert_raises(Shiplico::APIConnectionError) { client.orders.retrieve("1001") }
    assert_kind_of Timeout::Error, error.cause
    assert_requested(stub, times: 3)
  end

  def test_a_creation_is_not_sent_twice
    stub = stub_request(:post, "#{API}/webhook-endpoints").to_return(status: 500)

    assert_raises(Shiplico::APIError) { client.webhook_endpoints.create(url: "https://a.example.com", events: []) }
    assert_requested(stub, times: 1)
  end

  def test_it_waits_for_the_time_that_the_api_asks
    stub_request(:get, "#{API}/orders/1001").to_return(status: 429, headers: { "Retry-After" => "3" }).then.to_return(json(ORDER))

    client.orders.retrieve("1001")
    assert_equal [ 3 ], @delays
  end

  def test_it_does_not_hold_a_page_for_a_long_time
    stub_request(:get, "#{API}/orders/1001").to_return(status: 429, headers: { "Retry-After" => "42" })

    error = assert_raises(Shiplico::RateLimitError) { client.orders.retrieve("1001") }
    assert_equal 42, error.retry_after
    assert_empty @delays
  end

  def test_a_client_needs_a_key
    error = assert_raises(Shiplico::Error) { Shiplico::Client.new("") }
    assert_includes error.message, "SHIPLICO_KEY"
  end

  def test_the_key_stays_out_of_the_logs
    refute_includes client.inspect, "shiplico_test"
  end
end
