class CreateCaseActions < ActiveRecord::Migration[7.2]
  def change
    create_table :case_actions do |t|
      t.references :dispute, null: false, foreign_key: true
      t.references :user, null: true, foreign_key: true
      t.string :actor, null: false
      t.string :action, null: false
      t.text :note
      t.jsonb :details, default: {}
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end
  end
end
