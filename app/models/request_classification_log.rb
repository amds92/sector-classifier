class RequestClassificationLog < ApplicationRecord
  belongs_to :project
  belongs_to :api_key, optional: true

  validates :request_text, presence: true
end
