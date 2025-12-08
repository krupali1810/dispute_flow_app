class CreateDisputes < ActiveRecord::Migration[7.2]
  def change
    create_table :disputes do |t|
      t.references :charge, null: false, foreign_key: true
      t.string :external_id, null: false
      t.integer :status, default: 0
      t.integer :amount_cents, null: false
      t.string :currency, default: 'USD'
      t.datetime :opened_at, null: false
      t.datetime :closed_at
      t.text :reason
      t.jsonb :external_payload, default: {}
      t.string :idempotency_key, null: false
      t.datetime :last_external_update_at

      t.timestamps
    end

    add_index :disputes, :external_id, unique: true
    add_index :disputes, :status
  end
end
