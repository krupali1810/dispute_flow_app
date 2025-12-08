class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :authenticate_user!
  before_action :set_current_user_time_zone

  protected

  def authenticate_user!
    redirect_to login_path unless current_user
  end

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = User.active.find(session[:user_id]) if session[:user_id]
  rescue ActiveRecord::RecordNotFound
    session[:user_id] = nil
    @current_user = nil
  end

  def current_user=(user)
    session[:user_id] = user&.id
    @current_user = user
  end

  def logged_in?
    current_user.present?
  end

  def require_admin!
    redirect_to root_path, alert: "Access denied." unless current_user&.admin?
  end

  def require_reviewer_or_admin!
    redirect_to root_path, alert: "Access denied." unless current_user&.reviewer? || current_user&.admin?
  end

  def require_any_access!
    redirect_to root_path, alert: "Access denied." unless current_user&.read_only? || current_user&.reviewer? || current_user&.admin?
  end

  helper_method :current_user, :logged_in?

  private

  def set_current_user_time_zone
    Time.zone = current_user&.time_zone || "UTC"
  end
end
