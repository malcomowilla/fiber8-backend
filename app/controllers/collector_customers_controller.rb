class CollectorCustomersController < ApplicationController
  include CollectorAuth
  before_action :find_customer, only: %i[update destroy pay]

  # POST /api/collector/customers
  def create
    customer = CollectorCustomer.new(customer_params)
    if customer.save
      render json: customer.as_row, status: :created
    else
      render json: { errors: customer.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/collector/customers/:id
  def update
    if @customer.update(customer_params)
      render json: @customer.as_row
    else
      render json: { errors: @customer.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/collector/customers/:id  (past transactions stay in the wallet history)
  def destroy
    @customer.destroy!
    head :no_content
  end

  # POST /api/collector/customers/:id/pay   { amount }   cash received by the collector.
  # Updates the customer's bags only. Paybill payments arrive through the M-Pesa callback instead.
  def pay
    tx = CollectorTransaction.record_payment(
      @customer, amount: params[:amount].presence || CollectorTransaction::PACK_PRICE, source: "cash"
    )
    render json: tx.as_row, status: :created
  rescue CollectorTransaction::InvalidAmount => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def customer_params
    params.permit(:name, :phone, :unit, :collector_building_id)
  end

  def find_customer
    @customer = CollectorCustomer.find_by(id: params[:id]) # only finds this account's customers
    render json: { error: "Not found" }, status: :not_found unless @customer
  end
end