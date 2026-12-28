require "test_helper"

class SummariesControllerTest < ActionController::TestCase
  test "shows the last seven days and the work minutes of each tag" do
    8.times { |n| DailySummary.create!(:day => Date.new(2026, 12, 20 + n), :work_minutes => 25, :sessions_count => 1) }
    tag = Project.create!(:name => "Writing")
    [["work", 25], ["work", 10], ["break", 5]].each do |kind, minutes|
      PomodoroSession.create!(:kind => kind, :minutes => minutes, :project_id => tag.id)
    end
    get :show
    days = css_select("td:first-child").map { |cell| cell.children.join }
    assert_equal (21..27).map { |day| "2026-12-#{day}" }.reverse, days
    assert_select "li", "Writing: 35 min"
  end
end
