require "test_helper"

class Api::PomodoroSessionsControllerTest < ActionController::TestCase
  test "lists, shows and creates sessions" do
    tag = Project.create!(:name => "P")
    post :create, :pomodoro_session => { :kind => "work", :minutes => 25, :project_id => tag.id }, :format => :json
    assert_response :created
    get :index, :format => :json
    assert_equal [25], JSON.parse(response.body).map { |session| session["minutes"] }
    get :show, :id => PomodoroSession.first.id, :format => :json
    assert_response :success
    post :create, :pomodoro_session => { :kind => "work" }, :format => :json
    assert_response :unprocessable_entity
  end
end
