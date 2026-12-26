require "json"
require "net/http"
require "time"
require "uri"

module Shiplico
  # Sends the calls, and tries again when a second call is safe.
  #
  # @api private
  class APIClient
    # A web page cannot wait longer than this for the API, in seconds.
    MAX_DELAY = 10
    NETWORK_ERRORS = [ SystemCallError, SocketError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError,
                      Net::HTTPBadResponse ].freeze

    def initialize(api_key:, base_url:, locale:, max_retries:, timeout:)
      @base_url = base_url.chomp("/")
      @max_retries = max_retries
      @timeout = timeout
      @headers = {
        "Accept" => "application/ld+json",
        "Authorization" => "Bearer #{api_key}",
        "User-Agent" => "shiplico-sdk-ruby/#{VERSION}"
      }
      @headers["Accept-Language"] = locale if locale
    end

    def inspect = "#<#{self.class} #{@base_url}>"

    def request(method, path, body: nil)
      attempt = 0
      loop do
        status = nil
        failure = nil
        begin
          response = call(method, path, body)
          status = response.code.to_i
          return response.body.to_s.empty? ? nil : JSON.parse(response.body) if status < 300

          error = APIError.from_response(status, response.body, seconds(response))
        rescue *NETWORK_ERRORS => failure
          error = APIConnectionError.new("The API cannot be reached: #{failure.message}")
        end

        delay = attempt < @max_retries ? retry_delay(method, status, error, attempt) : nil
        raise error, cause: failure unless delay

        sleep(delay)
        attempt += 1
      end
    end

    def page(path, query = {}, &map)
      query = query.compact
      answer = request("GET", query.empty? ? path : "#{path}?#{URI.encode_www_form(query)}")
      next_path = answer.dig("view", "next")
      load_next = next_path && -> { page(next_path, &map) }

      Page.new(answer["member"].map(&map), answer["totalItems"], &load_next)
    end

    # Writes the names like the API: +delivery_mode+ becomes +deliveryMode+.
    def self.camelize(value)
      return value.map { camelize(_1) } if value.is_a?(Array)
      return value unless value.is_a?(Hash)

      value.to_h { |name, item| [ name.to_s.gsub(/_([a-z0-9])/) { $1.upcase }, camelize(item) ] }
    end

    # The API links its resources by their address, such as "/orders/1001".
    def self.identifier(path) = URI.decode_uri_component(path.rpartition("/").last)

    def self.escape(id) = URI.encode_uri_component(id.to_s)

    def self.time(value) = value && Time.iso8601(value)

    private

    def call(method, path, body)
      uri = URI.parse(@base_url + path)
      request = Net::HTTPGenericRequest.new(method, !body.nil?, true, uri, @headers)
      if body
        request["Content-Type"] = "application/ld+json"
        request.body = JSON.generate(body)
      end

      options = { use_ssl: uri.scheme == "https", open_timeout: @timeout, read_timeout: @timeout, write_timeout: @timeout,
                  max_retries: 0 }
      Net::HTTP.start(uri.host, uri.port, **options) { |http| http.request(request) }
    end

    # The seconds to wait before another attempt, or nil when it is useless or not safe.
    def retry_delay(method, status, error, attempt)
      if status == 429
        delay = error.retry_after || 1
        return delay <= MAX_DELAY ? delay : nil
      end

      # A creation can succeed without an answer, so a second one would make a duplicate.
      0.5 * 2**attempt if method != "POST" && (status.nil? || status >= 500)
    end

    def seconds(response)
      value = response["Retry-After"]
      value.to_i if value&.match?(/\A\d+\z/)
    end
  end
  private_constant :APIClient
end
