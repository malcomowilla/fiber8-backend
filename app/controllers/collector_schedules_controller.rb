class CollectorSchedulesController < ApplicationController
  include CollectorAuth

  # GET /api/collector/schedules
  def index
    today = zone.today
    by_building = CollectorSchedule.where(active: true).group_by(&:collector_building_id)
    pickups = CollectorPickup.where(date: today).index_by(&:collector_building_id)

    buildings = CollectorBuilding.order(:name).map do |b|
      rows = by_building[b.id] || []
      { id: b.id, name: b.name, area: b.area, weekdays: rows.map(&:weekday).sort,
        startTime: rows.first&.start_time, note: rows.first&.note }
    end

    due = buildings.select { |b| b[:weekdays].include?(today.wday) }.map do |b|
      b.slice(:id, :name, :area, :startTime).merge(status: pickups[b[:id]]&.status || "pending")
    end

    render json: { today: today.to_s, dueToday: due, buildings: buildings }
  end

  # PUT /api/collector/schedules/:building_id  { weekdays: [1,4], start_time, note }
  def update
    building = CollectorBuilding.find_by(id: params[:building_id])
    return render json: { error: "Building not found" }, status: :not_found unless building

    days = Array(params[:weekdays]).map(&:to_i).select { |d| d.between?(0, 6) }.uniq
    CollectorSchedule.transaction do
      CollectorSchedule.where(collector_building_id: building.id).delete_all
      days.each do |d|
        CollectorSchedule.create!(collector_building: building, weekday: d,
                                  start_time: params[:start_time].presence, note: params[:note].presence)
      end
    end
    head :no_content
  end

  # POST /api/collector/pickups  { building_id, status: "done" | "missed" | "pending", note }
  def pickup
    building = CollectorBuilding.find_by(id: params[:building_id])
    return render json: { error: "Building not found" }, status: :not_found unless building

    record = CollectorPickup.find_or_initialize_by(collector_building_id: building.id, date: zone.today)
    record.update!(status: params[:status].to_s, note: params[:note].presence)
    head :no_content
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def zone = Time.find_zone(CollectorTransaction::ZONE)
end


