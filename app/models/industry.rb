class Industry < ApplicationRecord
  has_many :project_industries, dependent: :destroy
  has_many :projects, through: :project_industries
  has_many :classification_requests, dependent: :nullify

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :external_id, uniqueness: true, allow_nil: true

  before_save :ensure_embedding

  def ensure_embedding
    self.embedding = Classifier::EmbeddingGenerator.new.embed([name, description, code, category, search_terms].compact.join(" ")) if embedding.blank?
  end
end
