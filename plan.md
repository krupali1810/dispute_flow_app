# Dispute Flow App

## Project Overview
A comprehensive Rails application for managing payment disputes with webhook ingestion, state machine management, and detailed reporting capabilities.

## Application Flow

### 1. Webhook Ingestion Flow
```
External System → POST /webhooks/disputes → Validation → Processing → Database Storage
```

**Steps:**
1. **Webhook Received** - External payment processor sends dispute event
2. **Signature Validation** - HMAC verification for security (optional)
3. **Payload Validation** - Comprehensive data validation (required fields, formats, etc.)
4. **Idempotency Check** - Prevents duplicate processing using content-based hashing
5. **Dispute Processing** - Creates/updates disputes, charges, and audit records
6. **Response** - Returns success/error status to external system

### 2. Dispute Lifecycle State Machine
```
dispute.opened → dispute.updated → dispute.closed
     ↓              ↓               ↓
   [open] → [needs_evidence] → [awaiting_decision] → [won/lost]
```

**State Transitions:**
- **Open** - Initial state when dispute is created
- **Needs Evidence** - Additional documentation required
- **Awaiting Decision** - Under review by payment processor
- **Won/Lost** - Final resolution states

### 3. User Authentication & RBAC Flow
```
Login → Role Check → Route Authorization → Feature Access
```

**Role Hierarchy:**
- **Admin** - Full access (CRUD disputes, manage users, view all reports)
- **Manager** - Manage disputes, view reports, limited user access
- **Agent** - View disputes, add evidence, basic reporting (read-only)

### 4. Admin Interface Workflow
```
Queue View → Filter/Search → Case Details → Actions → Audit Trail
```

**User Journey:**
1. **Dispute Queue** - List of disputes with status filtering
2. **Case Details** - Individual dispute information and history
3. **Evidence Management** - Upload files and documentation
4. **Status Changes** - Manual state transitions with notes
5. **Audit Trail** - Complete history of all actions

### 5. Reporting & Analytics Flow
```
Date Selection → Data Processing → Statistics → Visualization/Export
```

**Report Types:**
- **Daily Volume** - Dispute counts and amounts by date
- **Resolution Time** - Statistical analysis of processing times

**Process:**
1. **User Input** - Date range selection in user timezone
2. **Service Processing** - Optimized database queries with memory grouping
3. **Data Transformation** - Format for display and charts
4. **Output Options** - HTML view or JSON export

### 6. Data Flow Architecture
```
┌─────────────┐    ┌──────────────┐    ┌─────────────┐    ┌──────────────┐
│  External   │───▶│   Webhooks   │───▶│   Models    │───▶│   Reports    │
│   System    │    │  Controller  │    │ & Services  │    │ & Analytics  │
└─────────────┘    └──────────────┘    └─────────────┘    └──────────────┘
                           │                     │                 │
                           ▼                     ▼                 ▼
                   ┌──────────────┐    ┌─────────────┐    ┌──────────────┐
                   │  Background  │    │  Database   │    │   Admin UI   │
                   │     Jobs     │    │ (PostgreSQL)│    │  Interface   │
                   └──────────────┘    └─────────────┘    └──────────────┘
```

### 7. Background Processing Flow
```
Webhook → Validation → Queue Job → Process → Database → Notification
```

**Sidekiq Integration:**
- **Webhook Processing** - Asynchronous dispute creation/updates
- **Report Generation** - Large dataset processing

### 8. Error Handling & Recovery Flow
```
Error Detected → Logging → Retry Logic → Dead Letter Queue → Manual Review
```

**Error Scenarios:**
- **Validation Failures** - Return 400 with error details
- **Processing Errors** - Retry with exponential backoff
- **External API Failures** - Queue for later processing
- **Data Integrity Issues** - Alert administrators

## Completed Features ✅

### 1. Core Infrastructure
- **Rails 8.x Application** with PostgreSQL database
- **Redis & Sidekiq** for background job processing
- **Session-based Authentication** with BCrypt
- **RBAC System** (Admin/Manager/Agent roles)
- **Timezone Support** for accurate reporting

### 2. Database Design
- **Users Table** - Authentication and role management
- **Charges Table** - External payment transactions
- **Disputes Table** - Core entity with status lifecycle
- **CaseActions Table** - Audit trail for all activities
- **Evidence Table** - File attachments for dispute resolution
- **Adjustments Table** - Financial adjustments (refunds, fees)

### 3. Business Logic
- **State Machine** - Dispute lifecycle (open → needs_evidence → awaiting_decision → won/lost)
- **Money Math** - Cents-based storage for precise financial calculations
- **Audit Trails** - Complete history of all dispute actions
- **Idempotency** - Webhook duplicate prevention

### 4. Webhook Processing
- **POST /webhooks/disputes** endpoint
- **Signature Validation** for security
- **Comprehensive Payload Validation**
- **Out-of-order Event Handling**
- **Idempotency Protection** with Redis caching

### 5. Admin Interface
- **Dispute Queue** - Filterable list with status management
- **Case Details** - Individual dispute management
- **Evidence Management** - File uploads and tracking
- **Manual State Transitions** - Admin controls

### 6. Reporting System
- **Daily Volume Reports** - Dispute counts and amounts by date
- **Resolution Time Analysis** - Min/max/average resolution times
- **Timezone-aware Filtering** - User-specific timezone handling
- **JSON Export** - Chart-friendly data endpoints

### 7. Service Layer Architecture
- **Reports::DailyVolumeService** - Optimized daily analytics
- **Reports::DisputeResolutionTimeService** - Statistical analysis
- **Webhooks::DisputeProcessorService** - Event processing
- **Webhooks::ValidationService** - Payload validation
- **Webhooks::IdempotencyService** - Duplicate prevention

### 8. Performance Optimizations
- **Single Query Approach** - Eliminated N+1 query problems
- **Optimized SELECT** - Fetch only required columns
- **Database Indexes** - Proper indexing strategy
- **Result Limiting** - Pagination to prevent large datasets
- **Eager Loading** - Includes() to prevent additional queries

## Technical Architecture

### Backend Stack
- **Ruby on Rails 8.x** - Core framework
- **PostgreSQL** - Primary database with JSONB support
- **Redis** - Caching and session storage
- **Sidekiq** - Background job processing

### Frontend
- **Embedded CSS** - Responsive design without external dependencies
- **ERB Templates** - Server-side rendering
- **Form Helpers** - Rails form utilities

### Security Features
- **CSRF Protection** - Rails built-in token validation
- **Session Security** - Secure, httpOnly cookies
- **Webhook Validation** - HMAC signature verification
- **SQL Injection Protection** - Active Record parameter binding
- **Mass Assignment Protection** - Strong parameters

## Key Design Decisions

### 1. **Cents-based Money Storage**
- All amounts stored as integers in cents
- Prevents floating-point precision issues
- Easy conversion to dollars for display

### 2. **JSONB for Flexible Data**
- External webhook payloads stored as JSONB
- Allows schema evolution without migrations
- Efficient querying with PostgreSQL JSONB operators

### 3. **Service Object Pattern**
- Business logic extracted from controllers
- Improved testability and reusability
- Clear separation of concerns

### 4. **Timezone-aware Reporting**
- All date calculations in user timezone
- Proper boundary handling for daily/weekly grouping
- Consistent user experience across timezones

### 5. **Performance-first Query Strategy**
- Single query + memory grouping over N+1 queries
- Selective column fetching
- Proper database indexing

## Future Enhancement Opportunities

### Performance & Scalability
- **Database Connection Pooling** for high concurrency
- **Read Replicas** for reporting queries
- **Background Report Generation** for large datasets
- **Counter Caches** for frequently accessed counts

### Monitoring & Observability
- **Application Performance Monitoring** (APM)
- **Structured Logging** with correlation IDs
- **Health Check Endpoints** for infrastructure monitoring
- **Error Tracking** with stack trace analysis

### User Experience
- **Real-time Updates** with WebSockets/ActionCable
- **Advanced Filtering** with search and date ranges
- **Bulk Operations** for multiple disputes
- **CSV/Excel Export** for comprehensive reports

### Integration & API
- **REST API** for external integrations
- **GraphQL Endpoint** for flexible data fetching
- **Webhook Subscriptions** for external notifications
- **Rate Limiting** for API protection

### Testing & Quality
- **Comprehensive Test Suite** (RSpec/Minitest)
- **Integration Tests** for webhook flows
- **Performance Benchmarks** for critical paths
- **Code Coverage** monitoring

## Project Status: ✅ Complete

All core requirements have been implemented:
- ✅ Webhook ingestion with idempotency
- ✅ State machine management
- ✅ Admin UI with RBAC
- ✅ Comprehensive reporting
- ✅ Performance optimizations
- ✅ Service layer architecture
- ✅ Complete documentation

The application is production-ready with proper error handling, security measures, and performance optimizations in place.