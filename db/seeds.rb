# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Seeding database..."

# Create demo users
puts "Creating demo users..."

users_data = [
  {
    email: "admin@example.com",
    password: "admin@123",
    role: "admin",
    first_name: "Admin",
    last_name: "User",
    time_zone: "UTC"
  },
  {
    email: "manager@example.com",
    password: "manager@123",
    role: "manager",
    first_name: "Manager",
    last_name: "User",
    time_zone: "America/New_York"
  },
  {
    email: "agent@example.com",
    password: "agent@123",
    role: "agent",
    first_name: "Agent",
    last_name: "User",
    time_zone: "America/Los_Angeles"
  }
]

users_data.each do |user_attrs|
  user = User.find_or_create_by(email: user_attrs[:email]) do |u|
    u.assign_attributes(user_attrs)
  end

  if user.persisted?
    puts "  ✓ User #{user_attrs[:email]} (#{user_attrs[:role]})"
  else
    puts "  ✗ Failed to create #{user_attrs[:email]}: #{user.errors.full_messages.join(', ')}"
  end
end

# Create sample charges and disputes (only in development)
if Rails.env.development?
  puts "Creating sample data for development..."

  # Create sample charges
  charges = []
  5.times do |i|
    charge = Charge.find_or_create_by(external_id: "charge_#{i + 1}") do |c|
      c.amount_cents = rand(1000..50000)
      c.currency = "USD"
      c.description = "Sample charge #{i + 1}"
    end
    charges << charge
  end

  # Create sample disputes
  statuses = [ "open", "needs_evidence", "awaiting_decision", "won", "lost" ]

  charges.each_with_index do |charge, i|
    dispute = Dispute.find_or_create_by(external_id: "dispute_#{i + 1}") do |d|
      d.charge = charge
      d.status = statuses.sample
      d.amount_cents = charge.amount_cents
      d.currency = charge.currency
      d.opened_at = rand(30.days).seconds.ago
      d.closed_at = d.won? || d.lost? ? d.opened_at + rand(7.days).seconds : nil
      d.reason = "Sample dispute reason #{i + 1}"
      d.external_payload = { sample: true }
      d.idempotency_key = SecureRandom.hex(16)
      d.last_external_update_at = d.opened_at
    end

    if dispute.persisted?
      # Add initial case action
      CaseAction.find_or_create_by(
        dispute: dispute,
        action: "dispute_created"
      ) do |ca|
        ca.actor = "system"
        ca.details = { source: "seed_data" }
      end
    end
  end

  # Create 2 additional open disputes
  2.times do |i|
    charge_num = charges.count + i + 1
    charge = Charge.find_or_create_by(external_id: "charge_#{charge_num}") do |c|
      c.amount_cents = rand(5000..25000)
      c.currency = "USD"
      c.description = "Additional charge #{charge_num}"
    end

    dispute = Dispute.find_or_create_by(external_id: "dispute_#{charge_num}") do |d|
      d.charge = charge
      d.status = "open"
      d.amount_cents = charge.amount_cents
      d.currency = charge.currency
      d.opened_at = rand(7.days).seconds.ago
      d.reason = "Open dispute requiring review #{charge_num}"
      d.external_payload = { sample: true, priority: "high" }
      d.idempotency_key = SecureRandom.hex(16)
      d.last_external_update_at = d.opened_at
    end

    if dispute.persisted?
      CaseAction.find_or_create_by(
        dispute: dispute,
        action: "dispute_opened"
      ) do |ca|
        ca.actor = "system"
        ca.details = { source: "seed_data", status: "open" }
      end
    end
  end

  puts "  ✓ Created #{Charge.count} charges and #{Dispute.count} disputes (including 2 open disputes)"
end

puts "✅ Database seeding complete!"
puts ""
puts "Demo users created:"
puts "  • admin@example.com / admin@123 (Admin - Full access)"
puts "  • manager@example.com / manager@123 (Manager - Manage disputes, view reports)"
puts "  • agent@example.com / agent@123 (Agent - View disputes, add evidence)"
