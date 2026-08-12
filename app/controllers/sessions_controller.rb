class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]

  def new; end

  def create
    user = User.find_by(email: params[:email].to_s)

    if user&.authenticate(params[:password].to_s)
      log_in(user)
      redirect_to root_path, notice: "Signed in."
    else
      flash.now[:alert] = "Incorrect email or password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    log_out
    redirect_to new_session_path, notice: "Signed out."
  end
end
