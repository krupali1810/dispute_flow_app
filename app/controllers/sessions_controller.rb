class SessionsController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :new, :create ]

  def new
    redirect_to root_path if logged_in?
  end

  def create
    user = User.active.find_by(email: params[:email]&.downcase&.strip)

    if user&.authenticate(params[:password])
      self.current_user = user
      redirect_to root_path, notice: "Successfully logged in!"
    else
      flash.now[:alert] = "Invalid email or password"
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    self.current_user = nil
    redirect_to login_path, notice: "Successfully logged out!"
  end
end
