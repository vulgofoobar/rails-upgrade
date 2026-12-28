require "test_helper"

class CachingTest < ActionDispatch::IntegrationTest
  test "summary page is cached until a tag or session changes" do
    cached = File.join(ActionController::Base.page_cache_directory, "summary.html")

    get "/summary"
    assert File.exist?(cached)
    post "/tags", :project => { :name => "new" }
    assert !File.exist?(cached)

    %w(/pomodoro_sessions /api/pomodoro_sessions.json).each do |path|
      get "/summary"
      assert File.exist?(cached)
      post path, :pomodoro_session => { :kind => "work", :minutes => "25", :project_id => Project.first.id }
      Delayed::Worker.new.work_off
      assert !File.exist?(cached)
    end
    get "/summary"
    assert_select "li", "new: 50 min"
  end

  test "cached history refreshes when a tag is renamed or deleted" do
    tag = Project.create!(:name => "old")
    PomodoroSession.create!(:kind => "work", :minutes => 25, :project_id => tag.id)
    # Cache keys have one-second resolution in Rails 3.2, so backdate first.
    tag.update_column(:updated_at, 1.minute.ago)
    get "/pomodoro_sessions"
    assert_select "em", "old"
    put "/tags/#{tag.id}", :project => { :name => "new" }
    get "/pomodoro_sessions"
    assert_select "em", "new"
    delete "/tags/#{tag.id}"
    get "/pomodoro_sessions"
    assert_select "em", 0
  end
end
