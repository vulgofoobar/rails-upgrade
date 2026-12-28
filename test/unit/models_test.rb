require "test_helper"

class ModelsTest < ActiveSupport::TestCase
  def setup
    @tag = Project.create!(:name => "Rails")
  end

  test "mass assignment of protected attributes raises" do
    assert_raise(ActiveModel::MassAssignmentSecurity::Error) do
      PomodoroSession.new(:finished_at => 1.year.ago)
    end
  end

  test "seeds reuse existing tags and run only once" do
    reading = Project.create!(:name => "Reading")
    capture_io { 2.times { Rails.application.load_seed } }
    assert_equal ["Home", "Rails", "Rails upgrade", "Reading", "Writing"], Project.alphabetical.map(&:name)
    assert_equal 48, PomodoroSession.count
    assert reading.pomodoro_sessions.any?
  end

  test "session values are bounded" do
    valid = { :kind => "work", :minutes => 25, :project_id => @tag.id }
    assert PomodoroSession.new(valid).valid?
    assert !PomodoroSession.new(valid.merge(:minutes => 61)).valid?
    assert !PomodoroSession.new(valid.merge(:kind => "nap")).valid?
    assert !PomodoroSession.new(valid.merge(:description => "x" * 256)).valid?
  end

  test "work needs a tag and a break does not" do
    assert !PomodoroSession.new(:kind => "work", :minutes => 25).valid?
    assert PomodoroSession.new(:kind => "break", :minutes => 5).valid?
  end

  test "tag names are unique and images are restricted" do
    assert !Project.new(:name => "rails").valid?
    project = Project.new(:name => "x")
    project.image_file_name = "x.html"
    project.image_content_type = "text/html"
    assert !project.valid?
  end

  test "deleting a tag keeps its sessions editable" do
    session = PomodoroSession.create!(:kind => "work", :minutes => 25, :project_id => @tag.id)
    @tag.destroy
    assert_nil session.reload.project_id
    assert session.valid?
  end

  test "start time is the finish time minus the length" do
    session = PomodoroSession.new(:kind => "break", :minutes => 25)
    session.finished_at = Time.zone.local(2026, 12, 28, 0, 10)
    assert_equal Time.zone.local(2026, 12, 27, 23, 45), session.started_at
  end

  test "the latest are the five newest" do
    6.times do |n|
      session = PomodoroSession.new(:kind => "break", :minutes => n + 1)
      session.finished_at = n.hours.ago
      session.save!
    end
    assert_equal [1, 2, 3, 4, 5], PomodoroSession.latest.map(&:minutes)
  end

  test "summary days follow the app's time zone" do
    session = PomodoroSession.new(:kind => "work", :minutes => 25, :project_id => @tag.id)
    session.finished_at = Time.utc(2026, 12, 28, 1, 0)
    session.save!
    assert_equal 25, DailySummary.rebuild(Date.new(2026, 12, 27)).work_minutes
    assert_equal 0, DailySummary.rebuild(Date.new(2026, 12, 28)).work_minutes
  end

  test "saving a session enqueues a job that rebuilds the summary" do
    PomodoroSession.create!(:kind => "work", :minutes => 25, :project_id => @tag.id)
    PomodoroSession.create!(:kind => "break", :minutes => 5)
    assert_equal 2, Delayed::Job.count
    assert_equal [2, 0], Delayed::Worker.new.work_off
    summary = DailySummary.find_by_day(Time.zone.now.to_date)
    assert_equal [1, 25], [summary.sessions_count, summary.work_minutes]
  end
end
