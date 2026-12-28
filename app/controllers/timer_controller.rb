class TimerController < ApplicationController
  def show
    @setting = Setting.current
    @projects = Project.alphabetical
    @sessions = PomodoroSession.latest
  end
end
