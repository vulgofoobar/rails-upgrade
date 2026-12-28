class SummariesController < ApplicationController
  caches_page :show

  def show
    @summaries = DailySummary.last_week
    @minutes_by_tag = PomodoroSession.work.joins(:project).group("projects.name").sum(:minutes)
  end
end
