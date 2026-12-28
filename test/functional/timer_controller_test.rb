require "test_helper"

class TimerControllerTest < ActionController::TestCase
  test "offers tags, or a link to create the first one" do
    get :show
    assert_select "a[href=/tags/new]"
    Project.create!(:name => "Writing")
    get :show
    assert_select "option", "Writing"
    assert_select "input#pomodoro_session_description[size=40]"
  end

  test "stop is disabled until the script starts the timer" do
    Project.create!(:name => "Writing")
    get :show
    assert_select "#stop[disabled]"
    assert_select "#start[disabled]", 0
  end

  test "groups the latest sessions by the day they started" do
    # 02:10 UTC is 23:10 the day before in Brazil.
    [[25, "2026-12-28 02:35"], [5, "2026-12-27 15:05"], [15, "2026-12-27 02:00"]].each do |minutes, finished_at|
      session = PomodoroSession.new(:kind => "break", :minutes => minutes)
      session.finished_at = Time.utc(*finished_at.scan(/\d+/))
      session.save!
    end
    get :show
    days = css_select("#sessions h3").map { |heading| heading.children.join }
    assert_equal ["27-12-2026", "26-12-2026"], days
    items = css_select("#sessions li").map { |item| item.children.join.squish }
    assert_equal ["23:10 - 25 min break", "12:00 - 5 min break", "22:45 - 15 min break"], items
  end

  test "uses the configured lengths" do
    Project.create!(:name => "Writing")
    Setting.create!(:work_minutes => 50, :short_break_minutes => 7, :long_break_minutes => 20)
    get :show
    assert_select "#clock", "50:00"
    assert_select "#pomodoro_session_minutes[value=50]"
    assert_select "#modes input[data-kind=work][data-minutes=50][checked]"
    assert_select "#modes input[data-kind=break][data-minutes=7]"
    assert_select "#modes input[data-kind=break][data-minutes=20]"
  end
end
