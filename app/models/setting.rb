# Timer lengths. There is one row, created the first time they are saved.
class Setting < ActiveRecord::Base
  LENGTHS = [:work_minutes, :short_break_minutes, :long_break_minutes]

  attr_accessible *LENGTHS

  validates *LENGTHS, :numericality => PomodoroSession::MINUTES

  def self.current
    first || new
  end
end
