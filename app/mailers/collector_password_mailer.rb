class CollectorPasswordMailer < ApplicationMailer
  def reset_code(user, code)
    @user = user
    @code = code
    mail(to: user.email, subject: "Your TakaCollect password reset code")
  end
end