# Shiplico Ruby SDK

[![CI](https://github.com/Shiplico/shiplico-sdk-ruby/actions/workflows/ci.yml/badge.svg)](https://github.com/Shiplico/shiplico-sdk-ruby/actions/workflows/ci.yml)
[![License](https://img.shields.io/github/license/Shiplico/shiplico-sdk-ruby)](LICENSE)

The Shiplico Ruby library calls the API of Shiplico from an application written in Ruby. It covers the two parts of a delivery:

- **At the checkout**: it lists the carriers of the shop, with the delay and the price for each buyer.
- **After the payment**: it sends the orders, then reads their problems, their parcels and their tracking numbers.

It also finds the pickup points and checks the signature of the webhooks.

The API cannot create a label: a person confirms each batch in Shiplico.

## Requirements

- Ruby 3.2 or later. The library has no dependency
- A Shiplico plan that includes the API: Pro, Business or Scale

With Ruby on Rails, use [shiplico-rails](https://github.com/Shiplico/shiplico-rails), which also receives the webhooks.

## Installation

```bash
bundle add shiplico
```

## Getting started

Create a key under **API keys** in Shiplico.

```ruby
require "shiplico"

shiplico = Shiplico::Client.new(ENV["SHIPLICO_KEY"])

order = shiplico.orders.upsert(
  "1001",
  reference: "CMD-1001",
  delivery_mode: "Express",
  weight: "1.6",
  weight_unit: "kg",
  recipient: {
    name: "Alix Exemple",
    line1: "1 rue des Essais",
    postal_code: "76600",
    city: "Le Havre",
    country: "FR",
    email: "client@example.com"
  }
)

order.problems.each { |problem| puts "#{problem.field}: #{problem.action}" }
```

Keep the key on your server. It opens the whole shop, so it must never be in a web page or in a mobile application.

## Checkout

The merchant chooses the delivery modes, their countries and their prices under **Delivery modes** in Shiplico. Your checkout shows the ones that go to the buyer. The weight is in grams, and the amounts are in cents.

```ruby
shiplico.delivery_modes.list.each do |mode|
  price = mode.price_for(country: "CH", postal_code: "8001", weight: 800, goods: 4500)
  next if price.nil?

  # "Express delivery", "DHL Express", "1 to 2 working days", 2990
  puts [ mode.name, mode.carrier_name, mode.description, price ].join(" ")
end
```

`price_for` gives `nil` when the mode does not go to the country, or when the cart is too heavy. The price is 0 when the goods reach the amount of the free delivery. The postal code tells the French overseas territories apart, because each one has its own prices. Show only the modes in the currency of the cart.

Keep a copy of the list, so the checkout does not wait for the API. The [webhook](#webhooks) `delivery_modes.updated` tells you when to read it again. When the buyer pays, send the `name` of the mode in the field `delivery_mode:` of the order: Shiplico then knows the carrier and the service of the label.

The price does not include the customs duties of the destination country.

## Orders

`upsert` creates the order, or updates it if it exists. The first argument is the identifier of the order in your shop, without a slash. You can send the same order twice: the second call changes nothing.

```ruby
order = shiplico.orders.retrieve("1001")

shiplico.orders.list(status: "blocked").each { |order| puts order.reference }
```

An order that is in a batch, has a label or is excluded cannot change: `upsert` raises a `ConflictError`.

### Pickup points

When the buyer chose a service with a pickup point, find the points near their address. The weight is in grams.

```ruby
points = shiplico.pickup_points.list(
  delivery_mode: "Pickup point",
  country: "FR",
  postal_code: "76600",
  weight: 1600
)

shiplico.orders.upsert("1001", **order, pickup_point: points.first.id, pickup_network: points.first.network)
```

The delivery mode is the one of your shop. A delivery rule in Shiplico must link it to a service with a pickup point. Some carriers do not give the position of the points.

### Customs

A parcel that leaves the European Union needs a customs declaration. Send the articles of the order, and Shiplico makes the declaration. The prices are in cents, without the taxes. The weight is the one of one unit, in grams.

```ruby
shiplico.orders.upsert(
  "1002",
  reference: "CMD-1002",
  recipient: { country: "CH" }, # and the rest of the address
  currency: "EUR",
  shipping_price: 1290,
  articles: [
    {
      name: "Soap",
      quantity: 2,
      unit_price: 650,
      reference: "SOAP",
      weight: 100,
      hs_code: "340111",
      origin: "FR"
    }
  ]
)
```

`hs_code` and `origin` are optional. When they are missing, the merchant fills them in once for each `reference`. Shiplico does not keep the articles of the other orders.

## Parcels

```ruby
shiplico.parcels.list(status: "labelled", labelled_after: "2027-01-01").each do |parcel|
  puts "#{parcel.order} #{parcel.tracking_number}"
end
```

When `parcel.simulated?` is `true`, the label is a specimen: do not send its number to the buyer.

## Lists

`each` goes through all the pages and asks for them one by one. A page is `Enumerable`, so `map` and `first` also work. To read one page only, use its items:

```ruby
page = shiplico.orders.list(page: 2, items_per_page: 100)

puts page.total_items
page.items.each { |order| puts order.reference }
```

## Webhooks

Add an address under **Webhooks** in Shiplico, or with the API. The secret is given only once:

```ruby
endpoint = shiplico.webhook_endpoints.create(url: "https://www.my-shop.com/shiplico", events: ["label.created"])
save(endpoint.secret)
```

On the page that receives the messages, check the signature before you trust the content. With Sinatra:

```ruby
post "/shiplico" do
  event = Shiplico::Webhook.construct_event(request.body.read, request.env, ENV["SHIPLICO_WEBHOOK_SECRET"])
  puts event.data["trackingNumber"] if event.type == "label.created"
  status 204
rescue Shiplico::SignatureVerificationError
  halt 401
end
```

The same message can arrive twice. Its `event.id` stays the same, so save it and ignore the second one.

## Errors

Every error inherits from `Shiplico::Error`.

| Error | Cause |
| --- | --- |
| `InvalidRequestError` | A field is unknown, too long or badly written. `violations` names the fields |
| `AuthenticationError` | The key is missing, unknown or revoked |
| `PermissionDeniedError` | The plan of the shop does not include the API |
| `NotFoundError` | The shop has no such order, parcel or address |
| `ConflictError` | The order cannot change any more, or the shop has too many webhook addresses |
| `RateLimitError` | The shop made more than 600 calls in one minute. `retry_after` gives the seconds to wait |
| `APIError` | Another error of the API. It is also the parent of the errors above |
| `APIConnectionError` | The API did not answer |
| `SignatureVerificationError` | A webhook does not come from Shiplico, or it is too old |

## Configuration

```ruby
Shiplico::Client.new(key, locale: "fr", max_retries: 3, timeout: 10)
```

- `locale` is the language of the problems: `en` or `fr`.
- `max_retries` is the number of new attempts after a network failure, an error of the server or a 429 answer that asks for 10 seconds at most. The default is 2. The creation of a webhook address is not sent again after a failure, because it could make a duplicate.
- `timeout` is the time to wait for an answer, in seconds. The default is 30.

## Development

```bash
bundle install
bundle exec rake test
bundle exec rubocop
```

### Release

The commits follow [Conventional Commits](https://www.conventionalcommits.org/). To publish a version, merge `main` into `stable`:

```bash
git switch stable
git merge main
git push
```

GitHub runs the tests, chooses the number from the commits, writes the changelog and creates the release. It also publishes the gem on RubyGems.

## License

The library is available under the [MIT License](LICENSE).
