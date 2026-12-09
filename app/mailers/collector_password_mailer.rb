class CollectorPasswordMailer < ApplicationMailer
  def reset_code(user, code)
    @user = user
    @code = code
    mail(to: user.email, 
    from: 'support@owitech.co.ke',
    subject: "Your TakaCollect password reset code",
    category: 'Password Reset'

    
    
    )
  end
end