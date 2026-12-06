require "csv"

class CollectorReportsController < ApplicationController
  include CollectorAuth

  # GET /api/collector/reports?period=month&month=2026-12            -> JSON summary
  # GET /api/collector/reports?period=year&year=2026                 -> JSON summary
  # GET /api/collector/reports.csv?...&kind=ledger | summary         -> CSV download for the accountant
  def show
    @zone = Time.find_zone(CollectorTransaction::ZONE)
    resolve_period
    range = @from..@to
    @payments = CollectorTransaction.where(kind: "payment", status: "completed", created_at: range)
    @withdrawals = CollectorTransaction.where(kind: "withdrawal", created_at: range)

    if params[:format] == "csv"
      kind = params[:kind] == "summary" ? "summary" : "ledger"
      csv = kind == "summary" ? summary_csv(build_summary) : ledger_csv
      send_data "\uFEFF" + csv, filename: "takacollect-#{@slug}-#{kind}.csv", type: "text/csv; charset=utf-8"
    else
      render json: build_summary
    end
  end

  private

  def resolve_period
    now = @zone.now
    if params[:period] == "year"
      year = params[:year].to_i
      year = now.year unless year.between?(2020, 2100)
      @from = @zone.local(year, 1, 1)
      @to = @from.end_of_year
      @title = "Year #{year}"
      @slug = year.to_s
      @yearly = true
    else
      match = params[:month].to_s.match(/\A(\d{4})-(\d{2})\z/)
      year, month = match ? [match[1].to_i, match[2].to_i] : [now.year, now.month]
      year, month = now.year, now.month unless month.between?(1, 12) && year.between?(2020, 2100)
      @from = @zone.local(year, month, 1)
      @to = @from.end_of_month
      @title = @from.strftime("%B %Y")
      @slug = @from.strftime("%Y-%m")
      @yearly = false
    end
  end

  def build_summary
    rows = @payments.pluck(:collector_building_id, :collector_customer_id, :source, :gross, :fee, :net, :created_at)
    names = CollectorBuilding.pluck(:id, :name).to_h

    by_building = rows.group_by(&:first).map do |building_id, rs|
      agg(rs).merge(building: names[building_id] || "Unassigned / deleted")
    end.sort_by { |b| -b[:gross] }

    by_month = if @yearly
      grouped = rows.group_by { |r| r[6].in_time_zone(CollectorTransaction::ZONE).month }
      (1..12).map { |m| agg(grouped[m] || []).merge(month: Date::MONTHNAMES[m]) }
    end

    before = CollectorTransaction.where("created_at < ?", @from)
    opening = before.where(kind: "payment", status: "completed").sum(:net) -
              before.where(kind: "withdrawal", status: %w[pending completed]).sum(:net)
    totals = agg(rows)
    withdrawn_paid = @withdrawals.where(status: "completed").sum(:net)
    withdrawn_pending = @withdrawals.where(status: "pending").sum(:net)

    {
      title: @title,
      period: @yearly ? "year" : "month",
      from: @from.strftime("%d %b %Y"), to: @to.strftime("%d %b %Y"),
      company: ActsAsTenant.current_tenant.company_name,
      paybill: CollectorTransaction::PAYBILL,
      generatedAt: @zone.now.strftime("%d %b %Y %H:%M"),
      summary: totals.merge(
        opening: opening.to_f,
        withdrawnPaid: withdrawn_paid.to_f,
        withdrawnPending: withdrawn_pending.to_f,
        closing: (opening + totals[:net] - withdrawn_paid - withdrawn_pending).to_f
      ),
      byBuilding: by_building,
      byMonth: by_month,
      withdrawals: @withdrawals.order(:created_at).map(&:as_row)
    }
  end

  def agg(rs)
    total = rs.sum { |r| r[3] }
    mpesa = rs.select { |r| r[2] == "mpesa_paybill" }.sum { |r| r[3] }
    {
      payments: rs.size, customers: rs.map { |r| r[1] }.compact.uniq.size,
      mpesa: mpesa.to_f, cash: (total - mpesa).to_f, gross: total.to_f,
      fees: rs.sum { |r| r[4] }.to_f, net: rs.sum { |r| r[5] }.to_f
    }
  end

  SOURCE_LABEL = { "mpesa_paybill" => "M-Pesa paybill", "cash" => "Cash", "manual" => "Manual" }.freeze

  # every payment and withdrawal in the period, one row each
  def ledger_csv
    CSV.generate do |csv|
      csv << ["Date", "Time", "Type", "Status", "Source", "Reference", "Customer", "Account code", "Building",
              "Unit", "Packs", "Gross (KSh)", "Fee (KSh)", "Net (KSh)", "Wallet effect (KSh)"]
      CollectorTransaction.where(created_at: @from..@to).order(:created_at).each do |t|
        local = t.created_at.in_time_zone(CollectorTransaction::ZONE)
        effect =
          if t.kind == "payment" && t.status == "completed" then t.net
          elsif t.kind == "withdrawal" && %w[pending completed].include?(t.status) then -t.net
          else 0
          end
        payment = t.kind == "payment"
        csv << [
          local.strftime("%Y-%m-%d"), local.strftime("%H:%M"), t.kind.capitalize, t.status.capitalize,
          safe(payment ? SOURCE_LABEL[t.source] : "M-Pesa payout"), safe(t.reference),
          safe(t.customer_name), safe(t.account_code), safe(t.building_name), safe(t.unit),
          payment ? t.packs_added : nil, payment ? t.gross.to_f : nil, payment ? t.fee.to_f : nil,
          t.net.to_f, effect.to_f
        ]
      end
    end
  end

  def summary_csv(report)
    s = report[:summary]
    CSV.generate do |csv|
      csv << ["TakaCollect report", report[:title]]
      csv << ["Company", safe(report[:company])]
      csv << ["Period", "#{report[:from]} to #{report[:to]}"]
      csv << ["Generated", report[:generatedAt]]
      csv << []
      csv << ["Wallet reconciliation", "KSh"]
      csv << ["Opening wallet balance", s[:opening]]
      csv << ["M-Pesa payments received (gross)", s[:mpesa]]
      csv << ["Less platform fees", -s[:fees]]
      csv << ["Net credited to wallet", s[:net]]
      csv << ["Less withdrawals paid", -s[:withdrawnPaid]]
      csv << ["Less withdrawals pending", -s[:withdrawnPending]]
      csv << ["Closing wallet balance", s[:closing]]
      csv << ["Memo: cash recorded (not in wallet)", s[:cash]]
      csv << ["Memo: total collected (M-Pesa + cash)", s[:gross]]
      csv << []
      csv << ["By building"]
      csv << ["Building", "Customers who paid", "Payments", "M-Pesa (KSh)", "Cash (KSh)", "Total (KSh)", "Fees (KSh)", "Net (KSh)"]
      report[:byBuilding].each do |b|
        csv << [safe(b[:building]), b[:customers], b[:payments], b[:mpesa], b[:cash], b[:gross], b[:fees], b[:net]]
      end
      if report[:byMonth]
        csv << []
        csv << ["By month"]
        csv << ["Month", "Payments", "M-Pesa (KSh)", "Cash (KSh)", "Total (KSh)", "Fees (KSh)", "Net (KSh)"]
        report[:byMonth].each do |m|
          csv << [m[:month], m[:payments], m[:mpesa], m[:cash], m[:gross], m[:fees], m[:net]]
        end
      end
    end
  end

  # stops Excel from running text such as =HYPERLINK(...) typed into a customer name
  def safe(value)
    text = value.to_s
    text.match?(/\A[=+\-@\t\r]/) ? "'#{text}" : text
  end
end