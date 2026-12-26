require "json"

module Shiplico
  # Every error of this library.
  class Error < StandardError; end

  # The API did not answer. For a call that writes, the API may have done the work.
  class APIConnectionError < Error; end

  # The message does not come from Shiplico, or it is too old.
  class SignatureVerificationError < Error; end

  # A field that the API refuses.
  Violation = Data.define(:property_path, :message)

  # The API refused the call.
  class APIError < Error
    # The fields to correct.
    attr_reader :violations
    # The seconds to wait before the next call.
    attr_reader :retry_after
    attr_reader :status

    def initialize(message, status:, violations: [], retry_after: nil)
      super(message)
      @status = status
      @violations = violations
      @retry_after = retry_after
    end

    # @api private
    def self.from_response(status, body, retry_after)
      # The answer to a wrong key is a text, and a proxy answers with HTML.
      error = begin
        JSON.parse(body.to_s)
      rescue JSON::ParserError
        nil
      end
      error = {} unless error.is_a?(Hash)

      ERRORS.fetch(status, APIError).new(
        error["detail"] || "The API answered with the status #{status}.",
        status:,
        violations: error.fetch("violations", []).map { Violation.new(_1["propertyPath"], _1["message"]) },
        retry_after:
      )
    end
  end

  # A field is unknown, too long or badly written. See the violations.
  class InvalidRequestError < APIError; end

  # The key is missing, unknown or revoked.
  class AuthenticationError < APIError; end

  # The plan of the shop does not include the API.
  class PermissionDeniedError < APIError; end

  # The shop has no such order, parcel or address.
  class NotFoundError < APIError; end

  # The order is in a batch, has a label or is excluded, or the shop has too many webhook addresses.
  class ConflictError < APIError; end

  # The shop made too many calls. Wait for the number of seconds given by +retry_after+.
  class RateLimitError < APIError; end

  ERRORS = {
    400 => InvalidRequestError,
    401 => AuthenticationError,
    403 => PermissionDeniedError,
    404 => NotFoundError,
    406 => InvalidRequestError,
    409 => ConflictError,
    415 => InvalidRequestError,
    422 => InvalidRequestError,
    429 => RateLimitError
  }.freeze
  private_constant :ERRORS
end
