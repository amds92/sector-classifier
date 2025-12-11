# frozen_string_literal: true

require "csv"
require "json"

module Importers
  class IndustryFile
    def initialize(path)
      @path = path
      @ext = File.extname(path).downcase
    end

    def each_row
      return enum_for(:each_row) unless block_given?

      case @ext
      when ".json"
        data = JSON.parse(File.read(@path))
        Array(data).each do |item|
          yield stringify_keys(item)
        end
      else # csv fallback
        CSV.foreach(@path, headers: true) do |row|
          yield row.to_h
        end
      end
    end

    private

    def stringify_keys(hash)
      hash.to_h.transform_keys(&:to_s)
    end
  end
end
