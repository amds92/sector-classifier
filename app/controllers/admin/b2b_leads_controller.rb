module Admin
  class B2bLeadsController < Admin::BaseController
    before_action :set_lead, only: [:show, :edit, :update, :destroy]
    
    def index
      @leads = B2bLead.recent
      @leads = @leads.by_status(params[:status]) if params[:status].present?
      @leads = if @leads.respond_to?(:page)
        @leads.page(params[:page]).per(20)
      else
        @leads.limit(200)
      end
      
      @stats = {
        total: B2bLead.count,
        new: B2bLead.new_leads.count,
        contacted: B2bLead.contacted.count,
        this_month: B2bLead.where('created_at >= ?', Time.current.beginning_of_month).count
      }
    end
    
    def show
    end
    
    def edit
    end
    
    def update
      if @lead.update(lead_params)
        redirect_to admin_b2b_lead_path(@lead), notice: 'Lead updated successfully.'
      else
        render :edit
      end
    end
    
    def destroy
      @lead.destroy
      redirect_to admin_b2b_leads_path, notice: 'Lead deleted successfully.'
    end
    
    private
    
    def set_lead
      @lead = B2bLead.find(params[:id])
    end
    
    def lead_params
      params.require(:b2b_lead).permit(:status, :notes)
    end
  end
end
