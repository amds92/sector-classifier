# frozen_string_literal: true

class Api::V1::HealthController < ApplicationController
  def show
    render json: { status: "ok", time: Time.current }
  end
end
