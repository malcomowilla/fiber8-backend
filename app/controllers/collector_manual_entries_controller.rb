class CollectorManualEntriesController < ApplicationController
  include CollectorAuth

  # GET /api/collector/entries
  def index
    render json: CollectorManualEntry.order(entry_date: :desc, id: :desc).limit(200).map(&:as_row)
  end

  # POST /api/collector/entries   { kind, category, amount, entry_date, description }
  def create
    entry = CollectorManualEntry.new(entry_params)
    if entry.save
      render json: entry.as_row, status: :created
    else
      render json: { errors: entry.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/collector/entries/:id
  def destroy
    entry = CollectorManualEntry.find_by(id: params[:id])
    return render json: { error: "Not found" }, status: :not_found unless entry

    entry.destroy!
    head :no_content
  end

  private

  def entry_params
    params.permit(:kind, :category, :amount, :entry_date, :description)
  end
end