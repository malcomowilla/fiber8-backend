class CollectorStatsController < ApplicationController
  include CollectorAuth

  # GET /api/collector/stats?year=2026
  def show
    zone = Time.find_zone(CollectorTransaction::ZONE)
    now = zone.now
    year = params[:year].to_i
    year = now.year unless year.between?(2020, 2100)
    payments = CollectorTransaction.where(kind: "payment", status: "completed")

    render json: {
      periods: {
        today: totals(payments.where(created_at: now.all_day)),
        yesterday: totals(payments.where(created_at: (now - 1.day).all_day)),
        thisMonth: totals(payments.where(created_at: now.all_month)),
        lastMonth: totals(payments.where(created_at: (now - 1.month).all_month)),
        thisYear: totals(payments.where(created_at: now.all_year))
      },
      daily: daily_series(payments, now),
      year: year,
      monthly: monthly_series(payments, zone, year),
      years: years_list(payments, now),
      buildings: building_series(payments, now.all_month)
    }
  end

  private

  # total = everything collected (M-Pesa + cash), mpesa goes to the wallet, cash does not
  def totals(scope)
    by_source = scope.group(:source).sum(:gross)
    mpesa = by_source["mpesa_paybill"].to_f
    other = by_source.except("mpesa_paybill").values.sum.to_f
    { total: mpesa + other, mpesa: mpesa, cash: other, fees: scope.sum(:fee).to_f, count: scope.count }
  end

  def daily_series(payments, now)
    from = (now - 29.days).beginning_of_day
    sums = payments.where(created_at: from..now.end_of_day)
                   .group("DATE(#{CollectorTransaction::LOCAL_TS})").sum(:gross)
                   .transform_keys(&:to_s)
    (0..29).map do |i|
      day = (from + i.days).to_date
      { date: day.to_s, label: day.strftime("%d %b"), value: sums[day.to_s].to_f }
    end
  end

  def monthly_series(payments, zone, year)
    sums = payments.where(created_at: zone.local(year, 1, 1).all_year)
                   .group("to_char(#{CollectorTransaction::LOCAL_TS}, 'YYYY-MM')").sum(:gross)
    (1..12).map do |m|
      { month: m, label: Date::ABBR_MONTHNAMES[m], value: sums[format("%04d-%02d", year, m)].to_f }
    end
  end

  def years_list(payments, now)
    found = payments.pluck(Arel.sql("DISTINCT EXTRACT(YEAR FROM #{CollectorTransaction::LOCAL_TS})::int"))
    (found + [now.year]).uniq.sort.reverse
  end

  def building_series(payments, range)
    sums = payments.where(created_at: range).group(:collector_building_id).sum(:gross)
    names = CollectorBuilding.where(id: sums.keys.compact).pluck(:id, :name).to_h
    sums.map { |id, value| { name: names[id] || "Unassigned / deleted", value: value.to_f } }
        .sort_by { |b| -b[:value] }
  end
end

