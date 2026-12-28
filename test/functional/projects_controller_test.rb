require "test_helper"

class ProjectsControllerTest < ActionController::TestCase
  test "creates, shows, edits and deletes a tag" do
    get :new
    assert_response :success
    post :create, :project => { :name => "P" }
    project = Project.find_by_name("P")
    PomodoroSession.create!(:kind => "work", :minutes => 25, :project_id => project.id, :description => "one")
    get :index
    assert_select "li", /25 min/
    get :show, :id => project.id
    assert_select "li", /one/
    get :edit, :id => project.id
    assert_response :success
    put :update, :id => project.id, :project => { :name => "Q" }
    assert_equal "Q", project.reload.name
    delete :destroy, :id => project.id
    assert_equal 0, Project.count
  end

  test "stores an uploaded image and shows it" do
    png = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==".unpack("m").first
    file = Rails.root.join("tmp", "dot.png").to_s
    File.open(file, "wb") { |f| f.write(png) }
    post :create, :project => { :name => "P", :image => Rack::Test::UploadedFile.new(file, "image/png") }
    assert_redirected_to projects_path
    assert File.exist?(Project.first.image.path)
    get :index
    assert_select "li img"
  end

  test "re-renders invalid forms" do
    post :create, :project => { :name => "" }
    assert_select ".alert"
    project = Project.create!(:name => "P")
    put :update, :id => project.id, :project => { :name => "" }
    assert_select ".alert"
  end
end
