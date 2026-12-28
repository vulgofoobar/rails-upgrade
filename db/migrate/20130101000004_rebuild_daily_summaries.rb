# The app moved from UTC to Brazilian time, so sessions can fall on another day.
class RebuildDailySummaries < ActiveRecord::Migration
  def up
    DailySummary.delete_all
    PomodoroSession.pluck(:finished_at).map { |time| time.in_time_zone.to_date }.uniq.each do |day|
      DailySummary.rebuild(day)
    end
  end

  def down
  end
end
