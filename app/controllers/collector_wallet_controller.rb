class CollectorWalletController < ApplicationController
  include CollectorAuth

  MAX_PASSWORD_TRIES = 5

  # POST /api/collector/withdrawals   { amount (blank = everything available), password }
  # Holds the money as a pending withdrawal, then sends the M-Pesa payout.
  # The payout always goes to the phone number on the collector's own account.
  def withdraw
    tries_key = "collector_wd_pw:#{current_collector.id}"
    if Rails.cache.read(tries_key).to_i >= MAX_PASSWORD_TRIES
      return render json: { error: "Too many wrong passwords. Try again in 15 minutes." }, status: :too_many_requests
    end

    unless current_collector.authenticate(params[:password].to_s)
      Rails.cache.write(tries_key, Rails.cache.read(tries_key).to_i + 1, expires_in: 15.minutes)
      return render json: { error: "Wrong password." }, status: :unprocessable_entity
    end
    Rails.cache.delete(tries_key)

    tx = CollectorTransaction.request_withdrawal(
      amount: params[:amount], phone: current_collector.phone_number, ip: request.remote_ip
    )
    result = CollectorPayoutService.call(tx, callback_base: request.base_url.sub(/\Ahttp:/, "https:"))

    case result.state
    when :accepted
      render json: tx.as_row.merge(message: "Withdrawal sent. It will reach your M-Pesa shortly."), status: :created
    when :rejected
      CollectorTransaction.fail_withdrawal!(tx, result.error)
      render json: { error: result.error }, status: :unprocessable_entity
    else
      tx.update_columns(failure_reason: "No answer from M-Pesa. Check your M-Pesa messages before trying again.")
      render json: tx.as_row.merge(message: "We are confirming your withdrawal with M-Pesa. Check back in a few minutes."),
             status: :accepted
    end
  rescue CollectorTransaction::InvalidAmount => e
    render json: { error: e.message }, status: :unprocessable_entity
  end
end