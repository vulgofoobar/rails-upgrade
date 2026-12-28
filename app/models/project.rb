# Shown to the user as a "tag": the label chosen when starting a session.
class Project < ActiveRecord::Base
  attr_accessible :name, :image

  has_many :pomodoro_sessions, :dependent => :nullify
  has_many :work_sessions, :class_name => "PomodoroSession", :conditions => { :kind => "work" }

  has_attached_file :image
  validates_attachment_content_type :image, :content_type => %r{\Aimage/(png|jpe?g|gif)\z}
  validates_attachment_size :image, :less_than => 5.megabytes

  validates :name, :presence => true, :uniqueness => { :case_sensitive => false }

  scope :alphabetical, order("projects.name")
end
