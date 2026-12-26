# Shiplico Ruby SDK

[![CI](https://github.com/Shiplico/shiplico-sdk-ruby/actions/workflows/ci.yml/badge.svg)](https://github.com/Shiplico/shiplico-sdk-ruby/actions/workflows/ci.yml)
[![License](https://img.shields.io/github/license/Shiplico/shiplico-sdk-ruby)](LICENSE)

The Shiplico Ruby library calls the API of Shiplico from an application written in Ruby. It sends the orders of a shop, then reads their problems, their parcels and their tracking numbers. It also checks the signature of the webhooks.

The API cannot create a label: a person confirms each batch in Shiplico.

## Requirements

- Ruby 3.2 or later. The library has no dependency
- A Shiplico plan that includes the API: Pro, Business or Scale

With Ruby on Rails, use [shiplico-rails](https://github.com/Shiplico/shiplico-rails), which also receives the webhooks.

## Installation

```bash
bundle add shiplico
```

