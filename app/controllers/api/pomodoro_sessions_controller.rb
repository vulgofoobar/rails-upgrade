# Unauthenticated on purpose: this is a single-user study app with no login.
class Api::PomodoroSessionsController < ApplicationController
  respond_to :json
  skip_before_filter :verify_authenticity_token

  def index
    respond_with PomodoroSession.newest_first
  end

  def show
    respond_with PomodoroSession.find(params[:id])
  end

  def create
    session = PomodoroSession.create(params[:pomodoro_session])
    respond_with session, :location => (session.persisted? ? api_pomodoro_session_url(session) : nil)
  end
end
