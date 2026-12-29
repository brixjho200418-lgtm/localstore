# LocalStore v0.1.0

A starter multi-vendor marketplace for the Philippines. Includes a Next.js storefront, Supabase authentication, seller store registration, an admin foundation, and an initial PostgreSQL schema with Row Level Security.

## Requirements
- Node.js 20.9+
- A Supabase project
- npm

## 1. Install
```bash
npm install
```

## 2. Configure Supabase
1. Create a project at https://supabase.com.
2. Open **Project Settings → API**.
3. Copy the Project URL and the publishable/anon key.
4. Copy `.env.example` to `.env.local`.
5. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`.

Never put the Supabase `service_role` key in a `NEXT_PUBLIC_` variable or browser code.

## 3. Create database
In Supabase, open **SQL Editor**, create a new query, and run the complete file:
`supabase/migrations/0001_localstore.sql`

This creates profiles, stores, products, orders, payment foundations, shipment foundations, moderation tables, the 5% commission setting, and RLS policies.

## 4. Configure authentication
In Supabase **Authentication → URL Configuration**:
- Site URL for local development: `http://localhost:3000`
- Add redirect URLs for `http://localhost:3000/**`
- For production, add your verified domain and HTTPS redirect URLs.

Email confirmation can be enabled or disabled in Supabase Auth settings. If enabled, users must confirm their email before signing in.

## 5. Run locally
```bash
npm run dev
```
Open http://localhost:3000.

## 6. Create the first administrator
1. Register an account through `/login`.
2. Confirm the email if confirmation is enabled.
3. In Supabase SQL Editor, run:
```sql
update public.profiles
set role = 'admin'
where email = 'YOUR_ADMIN_EMAIL';
```
4. Sign in using that account and open `/admin`.

Do not make the role column editable from the client. The initial SQL intentionally assigns all new users the `customer` role and promotes users to `seller` only when they create a store.

## Included routes
- `/` — customer storefront; displays live active listings when Supabase is configured, otherwise sample demo products.
- `/login` — email/password signup and login.
- `/seller` — create a seller store after signing in.
- `/admin` — restricted admin dashboard foundation.

## Important limitations before public launch
This is a runnable foundation, not a complete transactional marketplace. The cart currently demonstrates UI state only. It does not create real orders or collect money. Before accepting transactions, implement:
- Server-side checkout using trusted product prices and stock locks.
- Atomic order creation and stock reservation in a database transaction/RPC.
- Payment gateway integration and verified server-side webhooks.
- Marketplace split payments/payouts with provider approval and reconciliation.
- Seller identity/business verification and payout onboarding.
- Courier integrations and shipment events.
- Product image upload with file validation and storage policies.
- Admin workflows, audit logging, dispute/refund processes.
- Automated listing moderation, abuse controls and seller suspension.
- Tests, monitoring, backups, privacy policy, terms and compliance review.

The current RLS policies provide a starting point. Before production, review and test every policy, particularly order creation and order-item insertion. Move all trusted checkout, commission calculation, payment confirmation and stock changes into server-side functions or database transactions. Never trust client-submitted totals or commission values.

## Commission model
The database starts with a 5% setting (`marketplace_settings.commission_rate`). For a successful eligible sale, the intended calculation is:

`commission = eligible_item_subtotal × 0.05`

Shipping, discounts, refunds, tax handling and the exact commission base must be defined in the seller agreement and implemented in the trusted checkout/settlement service. Do not calculate or collect commission solely in client-side code.

## Domain
`localstore.ph` is a proposed domain only. Check registration availability and acquire it through an accredited registrar before configuring DNS and production hosting.
