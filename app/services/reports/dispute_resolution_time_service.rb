class Reports::DisputeResolutionTimeService
  attr_reader :user, :from_date, :to_date, :weekly_data, :overall_stats

  def initialize(user:, from_date: nil, to_date: nil)
    @user = user
    @from_date = parse_date_in_timezone(from_date) || default_from_date
    @to_date = parse_date_in_timezone(to_date) || default_to_date
  end

  def call
    generate_weekly_data
    calculate_overall_stats
    self
  end

  def to_hash
    {
      weekly_data: @weekly_data,
      overall_stats: @overall_stats,
      timezone: @user.time_zone,
      from_date: @from_date,
      to_date: @to_date
    }
  end

  private

  def generate_weekly_data
    @weekly_data = []
    user_tz = Time.find_zone(@user.time_zone)

    # Get closed disputes in the date range with optimized query
    closed_disputes = Dispute.where(status: [ :won, :lost ])
                            .where(closed_at: @from_date.utc..@to_date.utc)
                            .where.not(opened_at: nil, closed_at: nil)
                            .select(:opened_at, :closed_at, :amount_cents)
                            .order(:closed_at)
                            .to_a

    current_week_start = @from_date.beginning_of_week

    while current_week_start <= @to_date.beginning_of_week
      week_end = current_week_start.end_of_week

      week_disputes = closed_disputes.select do |dispute|
        dispute_closed_at = dispute.closed_at.in_time_zone(user_tz)
        dispute_closed_at >= current_week_start && dispute_closed_at <= week_end
      end

      week_data = build_week_data(current_week_start, week_end, week_disputes)
      @weekly_data << week_data

      current_week_start += 1.week
    end
  end

  def build_week_data(week_start, week_end, disputes)
    if disputes.any?
      durations = disputes.map do |dispute|
        ((dispute.closed_at - dispute.opened_at) / 1.day).round
      end.sort

      count = durations.length

      {
        week_start: week_start.to_date,
        week_end: week_end.to_date,
        week_label: "#{week_start.strftime('%b %d')} - #{week_end.strftime('%b %d, %Y')}",
        count: count,
        min_days: durations.first,
        max_days: durations.last,
        average_days: (durations.sum / count.to_f).round,
        total_amount_cents: disputes.sum(&:amount_cents),
        total_amount_dollars: disputes.sum(&:amount_cents) / 100.0
      }
    else
      {
        week_start: week_start.to_date,
        week_end: week_end.to_date,
        week_label: "#{week_start.strftime('%b %d')} - #{week_end.strftime('%b %d, %Y')}",
        count: 0,
        min_days: nil,
        max_days: nil,
        average_days: nil,
        total_amount_cents: 0,
        total_amount_dollars: 0.0
      }
    end
  end

  def calculate_overall_stats
    closed_disputes = Dispute.where(status: [ :won, :lost ])
                            .where(closed_at: @from_date.utc..@to_date.utc)
                            .where.not(opened_at: nil, closed_at: nil)
                            .select(:opened_at, :closed_at)

    all_durations = closed_disputes.map { |d| ((d.closed_at - d.opened_at) / 1.day).round }.sort

    @overall_stats = if all_durations.any?
      count = all_durations.length

      {
        total_disputes: count,
        average_days: (all_durations.sum / count.to_f).round,
        min_days: all_durations.first,
        max_days: all_durations.last
      }
    else
      {
        total_disputes: 0,
        average_days: 0,
        min_days: 0,
        max_days: 0
      }
    end
  end

  def parse_date_in_timezone(date_string)
    return nil if date_string.blank?

    begin
      Date.parse(date_string).in_time_zone(@user.time_zone)
    rescue ArgumentError
      nil
    end
  end

  def default_from_date
    12.weeks.ago.in_time_zone(@user.time_zone).beginning_of_week
  end

  def default_to_date
    Time.current.in_time_zone(@user.time_zone).end_of_week
  end
end
