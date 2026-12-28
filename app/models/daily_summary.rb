class DailySummary < ActiveRecord::Base
  attr_accessible :day, :work_minutes, :sessions_count

  validates :day, :presence => true, :uniqueness => true

  scope :last_week, order("day DESC").limit(7)

  def self.rebuild(day)
    sessions = PomodoroSession.work.finished_on(day)
    summary = find_or_initialize_by_day(day)
    summary.update_attributes!(:work_minutes => sessions.sum(:minutes), :sessions_count => sessions.count)
    summary
  end
end
