class PomodoroSessionObserver < ActiveRecord::Observer
  def after_save(session)
    Delayed::Job.enqueue(SummaryJob.new(session.finished_at.to_date))
  end
end
