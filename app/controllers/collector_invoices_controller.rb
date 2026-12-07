class CollectorInvoicesController < ApplicationController
  include CollectorAuth

  # GET /api/collector/invoices?month=2026-12
  def index
    period = parse_period(params[:month])
    rows = CollectorInvoice.rows(CollectorInvoice.where(period: period))
    billed = rows.sum { |r| r[:total] }
    collected = rows.sum { |r| r[:paid] }
    render json: {
      month: period.strftime("%Y-%m"),
      invoices: rows,
      summary: { count: rows.size, billed: billed, collected: collected, outstanding: billed - collected }
    }
  end

  # POST /api/collector/invoices   { customer_id, month }
  def create
    customer = CollectorCustomer.find_by(id: params[:customer_id])
    return render json: { error: "Customer not found" }, status: :not_found unless customer

    invoice, created = CollectorInvoice.generate_for(customer, period: parse_period(params[:month]))
    row = CollectorInvoice.rows(CollectorInvoice.where(id: invoice.id)).first
    render json: { invoice: row, created: created }, status: created ? :created : :ok
  end

  # POST /api/collector/invoices/bulk   { month }   one invoice per customer, existing ones are skipped
  def bulk
    period = parse_period(params[:month])
    created = skipped = 0
    CollectorCustomer.includes(:collector_building).find_each do |customer|
      _, was_created = CollectorInvoice.generate_for(customer, period: period)
      was_created ? created += 1 : skipped += 1
    end
    render json: { created: created, skipped: skipped }
  end

  # DELETE /api/collector/invoices/:id
  def destroy
    invoice = CollectorInvoice.find_by(id: params[:id])
    return render json: { error: "Not found" }, status: :not_found unless invoice

    invoice.destroy!
    head :no_content
  end

  private

  def parse_period(raw)
    today = CollectorInvoice.today
    match = raw.to_s.match(/\A(\d{4})-(\d{2})\z/)
    year, month = match ? [match[1].to_i, match[2].to_i] : [today.year, today.month]
    return Date.new(today.year, today.month, 1) unless month.between?(1, 12) && year.between?(2020, 2100)

    Date.new(year, month, 1)
  end
end