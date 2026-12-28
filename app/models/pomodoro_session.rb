class PomodoroSession < ActiveRecord::Base
  KINDS = %w(work break)
  MINUTES = { :only_integer => true, :greater_than => 0, :less_than_or_equal_to => 60 }

  attr_accessible :project_id, :description, :kind, :minutes

  belongs_to :project

  validates :kind, :inclusion => { :in => KINDS }
  validates :minutes, :numericality => MINUTES
  validates :description, :length => { :maximum => 255 }
  # Only on create: deleting a tag leaves its past sessions untagged.
  validates :project, :presence => true, :on => :create, :if => :work?

  before_validation :set_finished_at, :on => :create

  scope :work, where(:kind => "work")
  scope :newest_first, order("pomodoro_sessions.finished_at DESC")

  def self.latest
    newest_first.includes(:project).limit(5)
  end

  def self.finished_on(day)
    where(:finished_at => day.beginning_of_day..day.end_of_day)
  end

  def work?
    kind == "work"
  end

  # Not stored: the timer never pauses, so the length gives it.
  def started_at
    finished_at - minutes.minutes
  end

  private

  def set_finished_at
    self.finished_at ||= Time.zone.now
  end
end
