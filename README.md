# Dispute Review Queue

A Rails application for managing payment disputes with webhook ingestion, state machine management, and comprehensive reporting.

## Prerequisites
- Ruby 3.2+
- PostgreSQL 14+
- Redis 6+

## Quick Setup

```bash
# Clone and install dependencies
git clone <repository-url>
cd dispute_flow_app
bundle install

# Database setup
rails db:create
rails db:migrate
rails db:seed

# Start services
redis-server &
bundle exec sidekiq &
rails server
```

Visit `http://localhost:3000` - Default admin login created by seeds.

## Basic Configuration

### Database
```ruby
# config/database.yml
default: &default
  adapter: postgresql
  encoding: unicode
  pool: 5
  
development:
  <<: *default
  database: dispute_flow_app_development
  
production:
  <<: *default
  url: <%= ENV['DATABASE_URL'] %>
```

### Environment Variables
```bash
# Required for production
DATABASE_URL=postgresql://user:pass@localhost/dispute_flow_app_production
REDIS_URL=redis://localhost:6379/0
SECRET_KEY_BASE=your_secret_key

# Recommended for production security
WEBHOOK_SECRET=your_webhook_signing_secret
```

### User Roles
- **Admin**: Full system access
- **Manager**: Dispute management + reports  
- **Agent**: View disputes + basic actions

## API Endpoints

### Webhook Processing
```
POST /webhooks/disputes
{
  "event_type": "dispute.opened",
  "dispute_external_id": "dp_abc123", 
  "charge_external_id": "ch_xyz789",
  "amount_cents": 5000,
  "occurred_at": "2024-01-15T10:30:00Z"
}
```

### Reports
```
GET /reports/daily_volume.json
GET /reports/resolution_time.json  
```

---

For detailed architecture and flows, see [plan.md](plan.md)
