require "csv"

class PomodoroSessionsController < ApplicationController
  def index
    @sessions = PomodoroSession.newest_first.includes(:project)
    respond_to do |format|
      format.html
      format.csv { send_data to_csv(@sessions), :type => "text/csv", :filename => "sessions.csv" }
    end
  end

  def create
    @session = PomodoroSession.new(params[:pomodoro_session])
    respond_to do |format|
      if @session.save
        format.js
        format.html { redirect_to root_path }
      else
        format.js { head :unprocessable_entity }
        format.html { redirect_to root_path, :alert => @session.errors.full_messages.to_sentence }
      end
    end
  end

  private

  def to_csv(sessions)
    CSV.generate do |csv|
      csv << %w(finished_at kind minutes tag description)
      sessions.each do |session|
        csv << [session.finished_at.utc.iso8601, session.kind, session.minutes,
                spreadsheet_safe(session.project.try(:name)), spreadsheet_safe(session.description)]
      end
    end
  end

  # Stops spreadsheets from running user text as a formula.
  def spreadsheet_safe(text)
    text.to_s =~ /\A[=+\-@\t\r]/ ? "'#{text}" : text
  end
end
