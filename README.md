# SpendWise — Personal Finance & Spending Behaviour Management System

A full-stack DBMS major project built with React, Express, Node.js and MySQL 8. It supports account creation, financial profiles, income/expense tracking, category budgets, savings goals, contribution history, dashboard analytics and explainable spending insights.

## Stack
- Frontend: React 18, Vite, Recharts, Lucide icons
- Backend: Node.js, Express, JWT, bcrypt
- Database: MySQL 8 / InnoDB

## 1. Database setup
1. Open MySQL Workbench and connect to your local MySQL Server.
2. Open `database/schema.sql` in a query tab.
3. Execute the complete script (lightning icon). It creates `spendwise`, normalized tables, indexes, foreign keys, two views, a stored procedure, a trigger and default categories.
4. Confirm with:

```sql
USE spendwise;
SHOW TABLES;
SELECT * FROM categories;
```

The schema can be run again safely for the tables and default category rows; MySQL's `CREATE TABLE IF NOT EXISTS` preserves existing data. For a clean reset during development only, manually drop the `spendwise` database first. **Do not drop it if you have data you need.**

## 2. Backend setup
Open a terminal in `SpendWise_Full/server`:

```powershell
npm install
Copy-Item .env.example .env
```

Open `.env`. For the local Workbench connection described during setup, the values are:

```env
PORT=5000
CLIENT_URL=http://localhost:5173
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=root
DB_NAME=spendwise
JWT_SECRET=replace_this_with_a_random_secret_of_at_least_32_characters
```

`DB_PASSWORD=root` is correct only if `root` is the password that successfully connects in Workbench. Keep `.env` private; do not commit it or share it. Replace the JWT secret with a long random value before deployment.

Start the API:

```powershell
npm run dev
```

Expected: `SpendWise API running on http://localhost:5000`

Check the database connection by opening `http://localhost:5000/api/health`. Expected JSON: `{"status":"ok","database":"connected"}`. If the database is disconnected, check `.env`, confirm the MySQL service is running, and restart the API after changing `.env`.

## 3. Frontend setup
Open a second terminal in `SpendWise_Full/client`:

```powershell
npm install
npm run dev
```

Open `http://localhost:5173`.

## 4. Main user journey
1. Register or sign in.
2. Add a transaction (income or expense). The app includes shared default categories.
3. Visit Profile & settings to add monthly income and a savings target.
4. Create monthly budgets by category.
5. Create savings goals and add contributions.
6. Use Overview and Insights to review cash flow, category spending and rule-based observations.

## Database design / DBMS coverage
- `users` 1:1 `financial_profiles`
- `users` 1:M `transactions`, `budgets`, `savings_goals`, `budget_alerts`
- `categories` 1:M `transactions` and `budgets`
- `savings_goals` 1:M `goal_contributions`
- Foreign keys with appropriate `CASCADE` / `SET NULL` behavior
- `DECIMAL(12,2)` for monetary values; checks for positive amounts and valid thresholds
- Composite indexes for user/date and user/month access patterns
- `v_monthly_user_summary` and `v_category_spending`
- `sp_user_monthly_summary` stored procedure
- `trg_goal_contribution_after_insert` trigger to update goal progress automatically
- Transactional registration: user and financial profile are inserted in one database transaction
- Password hashing with bcrypt and user-scoped authenticated endpoints

## API overview
- `POST /api/auth/register`, `POST /api/auth/login`
- `GET /api/profile`, `PUT /api/profile`
- `GET /api/categories`, `POST /api/categories`
- `GET/POST /api/transactions`, `PUT/DELETE /api/transactions/:id`
- `GET/POST /api/budgets`, `DELETE /api/budgets/:id`
- `GET/POST /api/goals`, `POST /api/goals/:id/contributions`, `DELETE /api/goals/:id`
- `GET /api/dashboard?month=YYYY-MM`
- `GET /api/insights`
- `GET /api/health`

All financial routes require `Authorization: Bearer <token>`.

## Notes / current scope
- Insights are deterministic rule-based observations, not an ML model or financial advice.
- The app records transactions entered by the user; it does not connect to bank accounts or UPI providers.
- Budget alert thresholds are stored with each budget. Live alert delivery / notification center and scheduled recurring transaction generation are planned extensions, not claimed as implemented.
- Use a local development database and synthetic data for demonstrations. Before production, add rate limiting, email verification, password reset, stronger validation, audit logging, backups, HTTPS and deployment secrets management.
