# encoding: UTF-8
# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# Note that this schema.rb definition is the authoritative source for your
# database schema. If you need to create the application database on another
# system, you should be using db:schema:load, not running all the migrations
# from scratch. The latter is a flawed and unsustainable approach (the more migrations
# you'll amass, the slower it'll run and the greater likelihood for issues).
#
# It's strongly recommended to check this file into your version control system.

ActiveRecord::Schema.define(:version => 20130101000004) do

  create_table "daily_summaries", :force => true do |t|
    t.date     "day",                           :null => false
    t.integer  "work_minutes",   :default => 0, :null => false
    t.integer  "sessions_count", :default => 0, :null => false
    t.datetime "created_at",                    :null => false
    t.datetime "updated_at",                    :null => false
  end

  add_index "daily_summaries", ["day"], :name => "index_daily_summaries_on_day", :unique => true

  create_table "delayed_jobs", :force => true do |t|
    t.integer  "priority",   :default => 0, :null => false
    t.integer  "attempts",   :default => 0, :null => false
    t.text     "handler",                   :null => false
    t.text     "last_error"
    t.datetime "run_at"
    t.datetime "locked_at"
    t.datetime "failed_at"
    t.string   "locked_by"
    t.string   "queue"
    t.datetime "created_at",                :null => false
    t.datetime "updated_at",                :null => false
  end

  add_index "delayed_jobs", ["priority", "run_at"], :name => "delayed_jobs_priority"

  create_table "pomodoro_sessions", :force => true do |t|
    t.string   "kind",        :default => "work", :null => false
    t.integer  "minutes",                         :null => false
    t.datetime "finished_at",                     :null => false
    t.datetime "created_at",                      :null => false
    t.datetime "updated_at",                      :null => false
    t.integer  "project_id"
    t.string   "description"
  end

  add_index "pomodoro_sessions", ["finished_at"], :name => "index_pomodoro_sessions_on_finished_at"
  add_index "pomodoro_sessions", ["project_id"], :name => "index_pomodoro_sessions_on_project_id"

  create_table "projects", :force => true do |t|
    t.string   "name",               :null => false
    t.datetime "created_at",         :null => false
    t.datetime "updated_at",         :null => false
    t.string   "image_file_name"
    t.string   "image_content_type"
    t.integer  "image_file_size"
    t.datetime "image_updated_at"
  end

  create_table "settings", :force => true do |t|
    t.integer  "work_minutes",        :default => 25, :null => false
    t.integer  "short_break_minutes", :default => 5,  :null => false
    t.integer  "long_break_minutes",  :default => 15, :null => false
    t.datetime "created_at",                          :null => false
    t.datetime "updated_at",                          :null => false
  end

end
