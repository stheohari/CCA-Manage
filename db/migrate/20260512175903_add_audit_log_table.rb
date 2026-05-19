class AddAuditLogTable < ActiveRecord::Migration[8.0]
  def change
    enable_extension 'plpgsql'
    create_table :audit_log do |t|
      t.timestamp :occurred_at
      t.text :description
      t.string :actor_name
      t.string :actor_type
      t.bigint :actor_id
      t.string :action
      t.string :importance
      t.jsonb :effects
      t.jsonb :data
      t.timestamps
    end
  end
end
