class CreateEvidences < ActiveRecord::Migration[7.2]
  def change
    create_table :evidences do |t|
      t.references :dispute, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :kind, null: false
      t.text :content
      t.string :file_path
      t.string :file_name
      t.string :file_content_type
      t.integer :file_size
      t.jsonb :metadata, default: {}
      t.text :description

      t.timestamps
    end
  end
end
