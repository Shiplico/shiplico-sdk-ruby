require "json"
require "openssl"
require "time"

module Shiplico
  # A message that Shiplico sent to your server.
  #
  # +id+ stays the same when Shiplico sends the message again. +type+ is label.created, label.refused,
  # label.cancelled, return.created, batch.completed, delivery_modes.updated or ping. +data+ is a Hash with the
  # names of the API.
  WebhookEvent = Data.define(:id, :type, :timestamp, :data)

  # Checks and reads the messages of Shiplico.
  #
  # @see https://github.com/standard-webhooks/standard-webhooks/blob/main/spec/standard-webhooks.md
  module Webhook
    DEFAULT_TOLERANCE = 300

    # @param payload [String] the body exactly as you received it
    # @param headers [Hash, #to_h] the headers of the request, or the environment of Rack
    # @param secret [String] starts with "whsec_"
    # @param tolerance [Integer] the age of the oldest message to accept, in seconds
    # @raise [SignatureVerificationError]
    def self.construct_event(payload, headers, secret, tolerance: DEFAULT_TOLERANCE)
      id, timestamp, signatures = read(headers)
      if id.empty? || signatures.empty? || !timestamp.match?(/\A\d+\z/)
        raise SignatureVerificationError, "A header of the signature is missing."
      end

      expected = "v1,#{sign("#{id}.#{timestamp}.".b + payload.b, secret)}"
      unless signatures.split(" ").any? { OpenSSL.secure_compare(expected, _1) }
        raise SignatureVerificationError, "The signature does not match the message."
      end
      raise SignatureVerificationError, "The message is too old." if (Time.now.to_i - timestamp.to_i).abs > tolerance

      message = JSON.parse(payload)
      WebhookEvent.new(id:, type: message["type"], timestamp: Time.iso8601(message["timestamp"]), data: message["data"])
    end

    def self.read(headers)
      # Rack writes "Webhook-Id" as "HTTP_WEBHOOK_ID".
      names = headers.to_h.to_h { |name, value| [ name.to_s.downcase.tr("_", "-").delete_prefix("http-"), value ] }

      %w[webhook-id webhook-timestamp webhook-signature].map { Array(names[_1]).first.to_s }
    end
    private_class_method :read

    def self.sign(message, secret)
      key = begin
        secret.to_s.delete_prefix("whsec_").unpack1("m0")
      rescue ArgumentError
        ""
      end
      # Anyone can sign with an empty secret.
      raise SignatureVerificationError, "The secret is empty or badly copied." if key.empty?

      [ OpenSSL::HMAC.digest("SHA256", key, message) ].pack("m0")
    end
    private_class_method :sign
  end
end
