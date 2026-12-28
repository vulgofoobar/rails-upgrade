# A session now points straight at a project (shown as a "tag") and carries an
# optional description. Task titles are kept as descriptions.
class ReplaceTasksWithProjectTags < ActiveRecord::Migration
  def up
    add_column :pomodoro_sessions, :project_id, :integer
    add_column :pomodoro_sessions, :description, :string
    execute <<-SQL
      UPDATE pomodoro_sessions SET
        project_id  = (SELECT project_id FROM tasks WHERE tasks.id = pomodoro_sessions.task_id),
        description = (SELECT title FROM tasks WHERE tasks.id = pomodoro_sessions.task_id)
    SQL
    add_index :pomodoro_sessions, :project_id
    remove_index :pomodoro_sessions, :column => :task_id
    remove_column :pomodoro_sessions, :task_id

    add_attachment :projects, :image

    drop_table :taggings
    drop_table :tags
    drop_table :tasks
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
