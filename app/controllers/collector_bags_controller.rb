class CollectorBagsController < ApplicationController
  include CollectorAuth
  LOW_STOCK = 20

  # GET /api/collector/bags
  def index
    zone = Time.find_zone(CollectorTransaction::ZONE)
    month = CollectorBagMovement.where(created_at: zone.now.all_month)
    balance = CollectorBagMovement.balance
    render json: {
      balance: balance,
      lowStock: balance <= LOW_STOCK,
      issuedThisMonth: month.where(kind: "issued").sum(:quantity),
      stockedThisMonth: month.where(kind: "stock_in").sum(:quantity),
      movements: CollectorBagMovement.includes(:collector_customer, :collector_building)
                                     .order(created_at: :desc).limit(100).map(&:as_row)
    }
  end

  # POST /api/collector/bags  { kind, quantity, customer_id?, note? }
  def create
    move = CollectorBagMovement.new(kind: params[:kind], quantity: params[:quantity].to_i, note: params[:note].presence)

    if %w[issued returned].include?(move.kind)
      customer = CollectorCustomer.find_by(id: params[:customer_id])
      return render json: { error: "Pick a customer" }, status: :unprocessable_entity unless customer
      move.collector_customer = customer
      move.collector_building_id = customer.collector_building_id
    end

    unless move.valid?
      return render json: { error: move.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end

    balance = CollectorBagMovement.balance
    if balance + move.effect < 0
      return render json: { error: "Only #{balance} bag(s) in stock" }, status: :unprocessable_entity
    end

    move.save!
    render json: move.as_row, status: :created
  end
end