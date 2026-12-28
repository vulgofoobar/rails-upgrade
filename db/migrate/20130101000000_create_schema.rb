class CreateSchema < ActiveRecord::Migration
  def change
    create_table :projects do |t|
      t.string :name, :null => false
      t.timestamps
    end

    create_table :tasks do |t|
      t.references :project
      t.string :title, :null => false
      t.boolean :done, :null => false, :default => false
      t.attachment :attachment
      t.timestamps
    end
    add_index :tasks, :project_id

    create_table :tags do |t|
      t.string :name, :null => false
    end
    add_index :tags, :name, :unique => true

    create_table :taggings do |t|
      t.references :tag, :task
    end
    add_index :taggings, [:task_id, :tag_id], :unique => true

    create_table :pomodoro_sessions do |t|
      t.references :task
      t.string :kind, :null => false, :default => "work"
      t.integer :minutes, :null => false
      t.datetime :finished_at, :null => false
      t.timestamps
    end
    add_index :pomodoro_sessions, :task_id
    add_index :pomodoro_sessions, :finished_at

    create_table :daily_summaries do |t|
      t.date :day, :null => false
      t.integer :work_minutes, :null => false, :default => 0
      t.integer :sessions_count, :null => false, :default => 0
      t.timestamps
    end
    add_index :daily_summaries, :day, :unique => true
  end
end
