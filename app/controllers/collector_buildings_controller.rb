class CollectorBuildingsController < ApplicationController
  include CollectorAuth
  before_action :find_building, only: %i[update destroy]

  # POST /api/collector/buildings
  def create
    building = CollectorBuilding.new(building_params)
    if building.save
      render json: building.as_row, status: :created
    else
      render json: { errors: building.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # PATCH /api/collector/buildings/:id
  def update
    if @building.update(building_params)
      render json: @building.as_row
    else
      render json: { errors: @building.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # DELETE /api/collector/buildings/:id
  def destroy
    if @building.destroy
      head :no_content
    else
      render json: { error: "Move or delete this building's customers first." }, status: :unprocessable_entity
    end
  end

  private

  def building_params
    params.permit(:name, :area, :units)
  end

  def find_building
    @building = CollectorBuilding.find_by(id: params[:id]) # only finds this account's buildings
    render json: { error: "Not found" }, status: :not_found unless @building
  end
end