class AddClickupFolderToAutomationConfigs < ActiveRecord::Migration[8.0]
  def change
    change_table :automation_configs, bulk: true do |t|
      t.column :clickup_folder_id, :string
      t.column :clickup_folder_name, :string
    end
  end
end
