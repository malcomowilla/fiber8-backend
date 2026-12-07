class CollectorDashboardController < ApplicationController
  include CollectorAuth

  def show
    zone = Time.find_zone(CollectorTransaction::ZONE)
    month = zone.now.all_month
    payments = CollectorTransaction.where(kind: "payment", status: "completed")

    month_paid = payments.where(created_at: month).group(:collector_customer_id).sum(:gross)
    last_paid = payments.group(:collector_customer_id).maximum(:created_at)
    building_total = payments.group(:collector_building_id).sum(:gross)
    building_month = payments.where(created_at: month).group(:collector_building_id).sum(:gross)

    # bags currently with each customer = issued minus returned
    bag_sums = CollectorBagMovement.where(kind: %w[issued returned])
                                   .group(:collector_customer_id, :kind).sum(:quantity)
    bags_with = Hash.new(0)
    bag_sums.each { |(cid, kind), qty| bags_with[cid] += (kind == "issued" ? qty : -qty) }

    # a customer is "paid" for the month once they have paid at least their monthly fee this month
    customers = CollectorCustomer.order(:name).map do |c|
      paid = month_paid[c.id].to_f
      fee = c.fee.to_f
      c.as_row.merge(
        paidThisMonth: paid,
        payStatus: paid >= fee ? "paid" : (paid.positive? ? "partial" : "unpaid"),
        shortBy: [fee - paid, 0].max,
        lastPaidAt: last_paid[c.id]&.in_time_zone(zone)&.strftime("%d %b %Y"),
        bagsIssued: [bags_with[c.id], 0].max
      )
    end

    buildings = CollectorBuilding.order(:name).map do |b|
      mine = customers.select { |c| c[:buildingId] == b.id }
      b.as_row.merge(
        customers: mine.size,
        paidCustomers: mine.count { |c| c[:payStatus] == "paid" },
        partialCustomers: mine.count { |c| c[:payStatus] == "partial" },
        unpaidCustomers: mine.count { |c| c[:payStatus] == "unpaid" },
        total: building_total[b.id].to_f,
        month: building_month[b.id].to_f
      )
    end

    render json: {
      config: {
        company: ActsAsTenant.current_tenant.company_name,
        paybill: CollectorTransaction::PAYBILL,
        monthlyFee: CollectorTransaction::MONTHLY_FEE.to_f,
        feeRate: CollectorTransaction::FEE_RATE.to_f,
        minWithdrawal: CollectorTransaction::MIN_WITHDRAWAL.to_f,
        payoutPhone: current_collector.phone_number
      },
      buildings: buildings,
      customers: customers,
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