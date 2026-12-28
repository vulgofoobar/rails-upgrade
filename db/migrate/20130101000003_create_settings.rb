class CreateSettings < ActiveRecord::Migration
  def change
    create_table :settings do |t|
      t.integer :work_minutes, :null => false, :default => 25
      t.integer :short_break_minutes, :null => false, :default => 5
      t.integer :long_break_minutes, :null => false, :default => 15
      t.timestamps
    end
  end
end
