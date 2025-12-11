class IndustryEmbedding < ApplicationRecord
  include Elasticsearch::Model
  include Elasticsearch::Model::Callbacks

  belongs_to :industry

  index_name "industry_embeddings"

  settings do
    mappings dynamic: false do
      indexes :term, type: :text
      indexes :industry_id, type: :integer
      indexes :industry_name, type: :text
      indexes :category, type: :keyword
      indexes :embedding, type: :dense_vector, dims: 1024
    end
  end

  def as_indexed_json(_options = {})
    {
      term: term,
      industry_id: industry_id,
      industry_name: industry_name,
      category: category,
      embedding: embedding
    }
  end
end
