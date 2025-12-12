class B2bLeadMailer < ApplicationMailer
  default from: 'noreply@sector-classifier.com'
  
  def new_lead_notification(lead)
    @lead = lead
    
    mail(
      to: 'sales@competencedata.de',
      subject: "New B2B Lead: #{lead.company_name}"
    )
  end
end
