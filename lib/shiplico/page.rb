module Shiplico
  # One page of a list. +each+ goes through this page, then asks for the next ones.
  class Page
    include Enumerable

    # The items of this page only.
    attr_reader :items
    # The number of items in all the pages.
    attr_reader :total_items

    def initialize(items, total_items, &load_next)
      @items = items
      @total_items = total_items
      @load_next = load_next
    end

    def next_page
      @load_next&.call
    end

    def each(&block)
      return enum_for(:each) unless block

      page = self
      while page
        page.items.each(&block)
        page = page.next_page
      end
      self
    end
  end
end
