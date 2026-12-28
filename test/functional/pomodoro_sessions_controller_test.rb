require "test_helper"

class PomodoroSessionsControllerTest < ActionController::TestCase
  def setup
    @tag = Project.create!(:name => "=1+1")
    @valid = { :kind => "work", :minutes => "25", :project_id => @tag.id, :description => "@note" }
  end

  test "logs a session over ajax" do
    xhr :post, :create, :pomodoro_session => @valid, :format => :js
    assert_response :success
    assert_equal ["@note", @tag], PomodoroSession.first.instance_eval { [description, project] }
    assert_match Time.zone.now.strftime("%Y"), response.body
    assert_match "25 min work", response.body
  end

  test "rejects an invalid session" do
    xhr :post, :create, :pomodoro_session => @valid.merge(:project_id => ""), :format => :js
    assert_response :unprocessable_entity
    post :create, :pomodoro_session => @valid.merge(:minutes => "0")
    assert_redirected_to root_path
  end

  test "exports csv without formulas" do
    PomodoroSession.create!(@valid)
    get :index, :format => :csv
    assert_match "work,25,'=1+1,'@note", response.body
    get :index
    assert_response :success
  end
end
