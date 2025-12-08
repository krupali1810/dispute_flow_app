class ReportsController < ApplicationController
  include Pagy::Backend
  before_action :require_any_access!

  def index
    # Reports dashboard
  end

  def daily_volume
    from_param = params[:from]
    to_param = params[:to]

    service = Reports::DailyVolumeService.new(
      user: current_user,
      from_date: from_param,
      to_date: to_param
    )

    service.call

    @from_date = service.from_date
    @to_date = service.to_date
    @summary = service.summary

    # Paginate daily data (most recent first)
    @pagy, @daily_data = pagy_array(service.daily_data.reverse, items: 20)

    respond_to do |format|
      format.html
      format.json { render json: { daily_data: service.daily_data, summary: @summary, timezone: current_user.time_zone } }
    end
  end

  def resolution_time
    from_param = params[:from]
    to_param = params[:to]

    service = Reports::DisputeResolutionTimeService.new(
      user: current_user,
      from_date: from_param,
      to_date: to_param
    )

    service.call

    @from_date = service.from_date
    @to_date = service.to_date
    @weekly_data = service.weekly_data
    @overall_stats = service.overall_stats

    respond_to do |format|
      format.html
      format.json { render json: { weekly_data: @weekly_data, overall_stats: @overall_stats, timezone: current_user.time_zone } }
    end
  end
end
