class CreateCharges < ActiveRecord::Migration[7.2]
  def change
    create_table :charges do |t|
      t.string :external_id, null: false
      t.integer :amount_cents, null: false
      t.string :currency, default: 'USD'
      t.text :description
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :charges, :external_id, unique: true
    add_index :charges, :created_at
    add_index :charges, :amount_cents
  end
end
