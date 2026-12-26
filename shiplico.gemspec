require_relative "lib/shiplico/version"

Gem::Specification.new do |spec|
  spec.name = "shiplico"
  spec.version = Shiplico::VERSION
  spec.summary = "Ruby library for the Shiplico API"
  spec.description = "Lists the carriers and the prices of a shop for its checkout, sends its orders to Shiplico, reads their parcels and tracking numbers, and checks the webhooks."
  spec.authors = [ "Shiplico" ]
  spec.homepage = "https://github.com/Shiplico/shiplico-sdk-ruby"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.files = Dir["lib/**/*.rb", "LICENSE", "README.md", "CHANGELOG.md"]
  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/releases",
    "rubygems_mfa_required" => "true"
  }
end
