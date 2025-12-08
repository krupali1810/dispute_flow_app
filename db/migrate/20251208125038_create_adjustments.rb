class CreateAdjustments < ActiveRecord::Migration[7.2]
  def change
    create_table :adjustments do |t|
      t.references :dispute, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :amount_cents, null: false
      t.string :currency, default: 'USD'
      t.string :reason, null: false
      t.string :adjustment_type, null: false
      t.text :description
      t.jsonb :metadata, default: {}
      t.datetime :processed_at

      t.timestamps
    end

    add_index :adjustments, :adjustment_type
  end
end
