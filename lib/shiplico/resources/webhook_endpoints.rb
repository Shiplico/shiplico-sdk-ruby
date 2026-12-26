module Shiplico
  # An address of your server that receives the events of the shop.
  #
  # Shiplico pauses the address after several failed attempts. Only the answer to the creation has the +secret+,
  # which checks the signature of the messages.
  WebhookEndpoint = Data.define(:id, :url, :events, :paused, :delivered_at, :failed_at, :secret) do
    alias_method :paused?, :paused

    # Keeps the secret out of the logs.
    def inspect = "#<#{self.class} id=#{id.inspect} url=#{url.inspect}>"
    alias_method :to_s, :inspect
  end

  class WebhookEndpoints
    # @api private
    def initialize(api)
      @api = api
    end

    # The answer holds the secret. The API does not give it again.
    def create(url:, events:)
      build(@api.request("POST", "/webhook-endpoints", body: { url:, events: }))
    end

    def retrieve(id)
      build(@api.request("GET", path(id)))
    end

    # Replaces the address and its events. A paused address starts again.
    def update(id, url:, events:)
      build(@api.request("PUT", path(id), body: { url:, events: }))
    end

    def delete(id)
      @api.request("DELETE", path(id))
      nil
    end

    # @return [Array<WebhookEndpoint>]
    def list
      @api.page("/webhook-endpoints") { build(_1) }.items
    end

    private

    def path(id) = "/webhook-endpoints/#{APIClient.escape(id)}"

    def build(data)
      WebhookEndpoint.new(
        id: data["id"],
        url: data["url"],
        events: data["events"],
        paused: data["paused"],
        delivered_at: APIClient.time(data["deliveredAt"]),
        failed_at: APIClient.time(data["failedAt"]),
        secret: data["secret"]
      )
    end
  end
end
