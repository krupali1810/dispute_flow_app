class Reports::DailyVolumeService
  attr_reader :user, :from_date, :to_date, :daily_data, :summary

  def initialize(user:, from_date: nil, to_date: nil)
    @user = user
    @from_date = parse_date_in_timezone(from_date) || default_from_date
    @to_date = parse_date_in_timezone(to_date) || default_to_date
  end

  def call
    generate_daily_data
    calculate_summary
    self
  end

  def to_hash
    {
      daily_data: @daily_data,
      summary: @summary,
      timezone: @user.time_zone,
      from_date: @from_date,
      to_date: @to_date
    }
  end

  private

  def generate_daily_data
    @daily_data = []
    user_tz = Time.find_zone(@user.time_zone)

    # Fetch all disputes in the date range with a single optimized query
    range_start = @from_date.beginning_of_day.utc
    range_end = @to_date.end_of_day.utc

    # Select only needed columns to reduce memory usage
    all_disputes = Dispute.where(opened_at: range_start..range_end)
                          .select(:opened_at, :amount_cents)
                          .order(:opened_at)
                          .to_a

    # Group disputes by date in memory
    disputes_by_date = all_disputes.group_by do |dispute|
      dispute.opened_at.in_time_zone(user_tz).to_date
    end

    current_date = @from_date.to_date

    while current_date <= @to_date.to_date
      day_disputes = disputes_by_date[current_date] || []
      total_amount_cents = day_disputes.sum(&:amount_cents)
      count = day_disputes.size

      @daily_data << {
        date: current_date,
        date_string: current_date.strftime("%Y-%m-%d"),
        formatted_date: current_date.strftime("%b %d, %Y"),
        count: count,
        total_amount_cents: total_amount_cents,
        total_amount_dollars: total_amount_cents / 100.0,
        average_amount_cents: count > 0 ? (total_amount_cents / count) : 0,
        average_amount_dollars: count > 0 ? (total_amount_cents / count / 100.0) : 0.0
      }

      current_date += 1.day
    end
  end

  def calculate_summary
    @summary = {
      total_disputes: @daily_data.sum { |d| d[:count] },
      total_amount_cents: @daily_data.sum { |d| d[:total_amount_cents] },
      total_amount_dollars: @daily_data.sum { |d| d[:total_amount_dollars] },
      average_daily_count: @daily_data.size > 0 ? (@daily_data.sum { |d| d[:count] } / @daily_data.size.to_f).round(1) : 0,
      average_daily_amount_dollars: @daily_data.size > 0 ? (@daily_data.sum { |d| d[:total_amount_dollars] } / @daily_data.size.to_f).round(2) : 0.0
    }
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
    30.days.ago.in_time_zone(@user.time_zone).beginning_of_day
  end

  def default_to_date
    Time.current.in_time_zone(@user.time_zone).end_of_day
  end
end
