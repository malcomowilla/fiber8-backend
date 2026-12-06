class CollectorWalletController < ApplicationController
  include CollectorAuth

  # POST /api/collector/withdrawals   { amount (blank = everything), password }
  # Creates a pending withdrawal and holds the money. It stays pending until it is paid out.
  def withdraw
    unless current_collector.authenticate(params[:password].to_s)
      return render json: { error: "Wrong password." }, status: :unprocessable_entity
    end

    tx = CollectorTransaction.request_withdrawal(
      amount: params[:amount], phone: current_collector.phone_number, ip: request.remote_ip
    )
    render json: tx.as_row, status: :created
  rescue CollectorTransaction::InvalidAmount => e
    render json: { error: e.message }, status: :unprocessable_entity
  end
end