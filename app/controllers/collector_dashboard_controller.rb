class CollectorDashboardController < ApplicationController
  include CollectorAuth

  def show
    payments = CollectorTransaction.where(kind: "payment", status: "completed")

    render json: {
      config: {
        company: ActsAsTenant.current_tenant.company_name,
        paybill: CollectorTransaction::PAYBILL,
        packPrice: CollectorTransaction::PACK_PRICE.to_f,
        feeRate: CollectorTransaction::FEE_RATE.to_f,
        minWithdrawal: CollectorTransaction::MIN_WITHDRAWAL.to_f,
        payoutPhone: current_collector.phone_number
      },
      buildings: CollectorBuilding.order(:name).map(&:as_row),
      customers: CollectorCustomer.order(:name).map(&:as_row),
      transactions: CollectorTransaction.order(created_at: :desc).limit(200).map(&:as_row),
      balance: CollectorTransaction.balance.to_f,
      stats: {
        collected: payments.where(source: "mpesa_paybill").sum(:gross).to_f,
        fees: payments.sum(:fee).to_f,
        cash: payments.where(source: "cash").sum(:gross).to_f,
        pending: CollectorTransaction.where(kind: "withdrawal", status: "pending").sum(:net).to_f
      }
    }
  end
end