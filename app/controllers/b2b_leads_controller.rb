class B2bLeadsController < ApplicationController
  skip_before_action :verify_authenticity_token, only: [:create]
  
  def create
    @lead = B2bLead.new(lead_params)
    
    if @lead.save
      render json: { 
        success: true, 
        message: 'Thank you! We will contact you soon.' 
      }, status: :created
    else
      render json: { 
        success: false, 
        errors: @lead.errors.full_messages 
      }, status: :unprocessable_entity
    end
  end
  
  private
  
  def lead_params
    params.require(:b2b_lead).permit(
      :company_name,
      :contact_name,
      :email,
      :phone,
      :message,
      :industry,
      :company_size
    )
  end
end
