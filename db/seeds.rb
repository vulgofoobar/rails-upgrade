# Sample data for trying the app: rake db:seed
# Does nothing if there are already sessions. Tags you already have are reused.
if PomodoroSession.exists?
  puts "Database already has sessions, skipping seeds."
else
  descriptions = {
    "Reading" => ["Rails 4.0 upgrade chapter", nil],
    "Rails upgrade" => ["List deprecated gems", "Set up the 3.2 app", nil],
    "Writing" => ["Draft the upgrade notes", nil],
    "Home" => ["Plan the week"]
  }
  tags = descriptions.keys.map { |name| Project.find_or_create_by_name(name) }

  # A week of history: each work session is followed by a short break.
  [3, 5, 2, 6, 4, 1, 3].each_with_index do |count, days_ago|
    count.times do |n|
      finished_at = days_ago.days.ago - (n * 30).minutes
      tag = tags[(days_ago + n) % tags.size]
      work = PomodoroSession.new(:kind => "work", :minutes => 25, :project_id => tag.id,
                                 :description => descriptions[tag.name][n % descriptions[tag.name].size])
      work.finished_at = finished_at - 5.minutes
      work.save!
      rest = PomodoroSession.new(:kind => "break", :minutes => 5)
      rest.finished_at = finished_at
      rest.save!
    end
  end

  # The observer queued a summary job per session; run them now.
  Delayed::Worker.new.work_off(Delayed::Job.count)
  puts "Seeded #{Project.count} tags and #{PomodoroSession.count} sessions."
end
