# The cached summary page lists tag names, so tag changes must expire it.
# Session changes expire it through SummaryJob.
class SummarySweeper < ActionController::Caching::Sweeper
  observe Project

  def after_save(project)
    expire_page(summary_path)
  end

  def after_destroy(project)
    expire_page(summary_path)
  end
end
