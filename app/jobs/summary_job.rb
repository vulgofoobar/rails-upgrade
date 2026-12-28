class SummaryJob < Struct.new(:day)
  def perform
    DailySummary.rebuild(day)
    ActionController::Base.expire_page(Rails.application.routes.url_helpers.summary_path)
  end
end
