require "test_helper"

class SettingsControllerTest < ActionController::TestCase
  test "shows defaults and keeps a single row" do
    get :show
    assert_select "input[name=_method][value=put]"
    assert_select "#setting_work_minutes[value=25]"
    [30, 40].each do |minutes|
      put :update, :setting => { :work_minutes => minutes, :short_break_minutes => 3, :long_break_minutes => 10 }
      assert_redirected_to root_path
    end
    assert_equal [[40, 3, 10]], Setting.all.map { |s| [s.work_minutes, s.short_break_minutes, s.long_break_minutes] }
  end

  test "rejects lengths a session could not be saved with" do
    ["0", "61", "", "1.5"].each do |minutes|
      put :update, :setting => { :short_break_minutes => minutes }
      assert_select ".alert"
    end
    assert_equal 0, Setting.count
  end
end
