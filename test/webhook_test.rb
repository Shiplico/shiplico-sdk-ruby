require "test_helper"

class WebhookTest < ShiplicoTest
  SECRET = "whsec_MfKQ9r8GKYqrTwjUPD8ILPZIo2LaLaSw"
  PAYLOAD = '{"type":"label.created","timestamp":"2026-12-25T09:30:00+00:00","data":{"order":{"id":"1001"},"name":"Zoé"}}'

  def test_it_reads_a_signed_message
    event = Shiplico::Webhook.construct_event(PAYLOAD, headers, SECRET)

    assert_equal "msg_1", event.id
    assert_equal "label.created", event.type
    assert_equal "1001", event.data.dig("order", "id")
    assert_equal Time.utc(2026, 12, 25, 9, 30), event.timestamp
  end

  def test_it_reads_the_headers_of_rack
    rack = headers.transform_keys { "HTTP_#{_1.upcase.tr("-", "_")}" }

    assert_equal "msg_1", Shiplico::Webhook.construct_event(PAYLOAD, rack, SECRET).id
  end

  def test_it_reads_the_example_of_the_specification
    example = { "webhook-id" => "msg_p5jXN8AQM9LWM0D4loKWxJek", "webhook-timestamp" => "1614265330",
                "webhook-signature" => "v1,g0hM9SsE+OTPJTGt/tmIKtSyZlE3uFJELVlNIOLJ1OE=" }

    error = assert_raises(Shiplico::SignatureVerificationError) do
      Shiplico::Webhook.construct_event('{"test": 2432232314}', example, SECRET)
    end
    assert_equal "The message is too old.", error.message
  end

  def test_one_valid_signature_is_enough
    signed = headers.merge("webhook-signature" => "v1,b3RoZXI= #{headers["webhook-signature"]}")

    assert_equal "msg_1", Shiplico::Webhook.construct_event(PAYLOAD, signed, SECRET).id
  end

  def test_it_refuses_the_rest
    now = Time.now.to_i
    {
      "another body" => [ '{"type":"label.refused"}', headers, SECRET ],
      "another identifier" => [ PAYLOAD, headers.merge("webhook-id" => "msg_2"), SECRET ],
      "another secret" => [ PAYLOAD, headers, "whsec_c2VjcmV0" ],
      "an empty secret" => [ PAYLOAD, headers(key: ""), "" ],
      "a badly copied secret" => [ PAYLOAD, headers, "whsec_é" ],
      "no signature" => [ PAYLOAD, headers.merge("webhook-signature" => ""), SECRET ],
      "no header" => [ PAYLOAD, {}, SECRET ],
      "an old message" => [ PAYLOAD, headers(time: now - 301), SECRET ],
      "a message of the future" => [ PAYLOAD, headers(time: now + 310), SECRET ]
    }.each do |name, arguments|
      assert_raises(Shiplico::SignatureVerificationError, name) { Shiplico::Webhook.construct_event(*arguments) }
    end
  end

  private

  def headers(key: SECRET.delete_prefix("whsec_").unpack1("m0"), time: Time.now.to_i)
    signature = [ OpenSSL::HMAC.digest("SHA256", key, "msg_1.#{time}.#{PAYLOAD}") ].pack("m0")

    { "webhook-id" => "msg_1", "webhook-timestamp" => time.to_s, "webhook-signature" => "v1,#{signature}" }
  end
end
