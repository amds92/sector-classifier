# frozen_string_literal: true

module Importers
  class IndustryImport
    def initialize(batch_size: 5_000)
      @batch_size = batch_size
    end

    def call(rows_enum, project)
      totals = { created: 0, updated: 0, linked: 0 }
      buffer = []
      rows_enum.each do |row|
        normalized = normalize_row(row)
        next if normalized["name"].blank?

        buffer << normalized
        if buffer.size >= @batch_size
          stats = upsert_batch(buffer, project)
          totals = merge_totals(totals, stats)
          buffer.clear
        end
      end

      if buffer.any?
        stats = upsert_batch(buffer, project)
        totals = merge_totals(totals, stats)
      end

      totals
    end

    private

    def merge_totals(a, b)
      {
        created: a[:created] + b[:created],
        updated: a[:updated] + b[:updated],
        linked: a[:linked] + b[:linked]
      }
    end

    def normalize_row(row)
      raw = row.to_h.transform_keys(&:to_s)
      h = {
        "name" => raw["name"].to_s.strip,
        "code" => raw["code"],
        "description" => raw["description"],
        "external_id" => raw["external_id"] || raw["industryId"],
        "category" => raw["category"],
        "search_terms" => raw["search_terms"] || raw["searchTerms"] || []
      }
      h["code"] ||= h["external_id"]
      h
    end

    def upsert_batch(rows, project)
      now = Time.current
      keyed = {}
      rows.each do |row|
        name = row["name"]
        next if name.blank?
        key = row["external_id"].presence || name.downcase
        keyed[key] ||= row.merge("name" => name, "created_at" => now, "updated_at" => now)
      end

      payload = keyed.values
      return { created: 0, updated: 0, linked: 0 } if payload.empty?

      result = Industry.upsert_all(payload, unique_by: :index_industries_on_lower_name, record_timestamps: false)
      created = if result.respond_to?(:rows) && result.rows.present?
                  result.rows.count { |row| row.is_a?(Hash) ? row["action"] == "INSERT" : false }
                else
                  0
                end
      updated = payload.size - created

      keys = keyed.keys
      id_map = Industry.where("LOWER(name) IN (?) OR external_id IN (?)", keys, keys)
                       .pluck(Arel.sql("COALESCE(external_id, LOWER(name))"), :id).to_h
      join_payload = id_map.values.map do |ind_id|
        { project_id: project.id, industry_id: ind_id, created_at: now, updated_at: now }
      end
      ProjectIndustry.insert_all(join_payload, unique_by: :index_project_industries_on_project_id_and_industry_id) if join_payload.any?

      { created:, updated:, linked: join_payload.size }
    end
  end
end
