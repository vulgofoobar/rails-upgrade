class SettingsController < ApplicationController
  before_filter :find_setting

  def show
  end

  def update
    if @setting.update_attributes(params[:setting])
      redirect_to root_path, :notice => "Settings saved."
    else
      render :show
    end
  end

  private

  def find_setting
    @setting = Setting.current
  end
end
