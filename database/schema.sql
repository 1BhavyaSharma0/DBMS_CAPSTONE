CREATE DATABASE IF NOT EXISTS spendwise CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE spendwise;

CREATE TABLE IF NOT EXISTS users (
  user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  phone VARCHAR(20) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS financial_profiles (
  profile_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL UNIQUE,
  monthly_income DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (monthly_income >= 0),
  monthly_savings_target DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (monthly_savings_target >= 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR',
  onboarding_completed BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_profile_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS categories (
  category_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NULL,
  name VARCHAR(60) NOT NULL,
  kind ENUM('expense','income','both') NOT NULL DEFAULT 'expense',
  icon VARCHAR(20) NOT NULL DEFAULT '◈',
  color CHAR(7) NOT NULL DEFAULT '#E89B62',
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_category_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  UNIQUE KEY uq_user_category (user_id, name),
  INDEX idx_category_kind (kind)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS transactions (
  transaction_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  category_id BIGINT UNSIGNED NULL,
  transaction_type ENUM('income','expense') NOT NULL,
  amount DECIMAL(12,2) NOT NULL CHECK (amount > 0),
  title VARCHAR(120) NOT NULL,
  description VARCHAR(500) NULL,
  payment_method ENUM('cash','upi','card','net_banking','wallet','other') NOT NULL DEFAULT 'upi',
  transaction_date DATE NOT NULL,
  is_recurring BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_tx_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_tx_category FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE SET NULL,
  INDEX idx_tx_user_date (user_id, transaction_date),
  INDEX idx_tx_user_type_date (user_id, transaction_type, transaction_date),
  INDEX idx_tx_category (category_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS budgets (
  budget_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  category_id BIGINT UNSIGNED NOT NULL,
  budget_month DATE NOT NULL COMMENT 'First day of the budget month',
  amount DECIMAL(12,2) NOT NULL CHECK (amount > 0),
  alert_threshold TINYINT UNSIGNED NOT NULL DEFAULT 80 CHECK (alert_threshold BETWEEN 1 AND 100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_budget_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_budget_category FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE,
  UNIQUE KEY uq_budget_user_category_month (user_id, category_id, budget_month),
  INDEX idx_budget_month (user_id, budget_month)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS savings_goals (
  goal_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  title VARCHAR(100) NOT NULL,
  target_amount DECIMAL(12,2) NOT NULL CHECK (target_amount > 0),
  current_amount DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
  target_date DATE NULL,
  status ENUM('active','completed','paused') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_goal_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  INDEX idx_goal_user_status (user_id,status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS goal_contributions (
  contribution_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  goal_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  amount DECIMAL(12,2) NOT NULL CHECK (amount > 0),
  contribution_date DATE NOT NULL,
  note VARCHAR(250) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_contribution_goal FOREIGN KEY (goal_id) REFERENCES savings_goals(goal_id) ON DELETE CASCADE,
  CONSTRAINT fk_contribution_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  INDEX idx_contribution_goal_date (goal_id, contribution_date)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS budget_alerts (
  alert_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  budget_id BIGINT UNSIGNED NOT NULL,
  alert_level ENUM('threshold','exceeded') NOT NULL,
  message VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT fk_alert_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_alert_budget FOREIGN KEY (budget_id) REFERENCES budgets(budget_id) ON DELETE CASCADE,
  INDEX idx_alert_user_read (user_id,is_read,created_at)
) ENGINE=InnoDB;

-- Seeded global categories are shared by every user. Custom categories belong to one user.
INSERT IGNORE INTO categories (user_id,name,kind,icon,color,is_default) VALUES
(NULL,'Food','expense','🍜','#E89B62',TRUE),
(NULL,'Housing','expense','⌂','#7895B2',TRUE),
(NULL,'Transport','expense','↗','#7FA89B',TRUE),
(NULL,'Shopping','expense','◇','#B28BB7',TRUE),
(NULL,'Entertainment','expense','♫','#D58A8A',TRUE),
(NULL,'Education','expense','▤','#8B9FCB',TRUE),
(NULL,'Healthcare','expense','+','#7BAA9C',TRUE),
(NULL,'Bills','expense','▧','#C4A36A',TRUE),
(NULL,'Other','expense','◈','#9AA3AD',TRUE),
(NULL,'Salary','income','＋','#7FA89B',TRUE),
(NULL,'Freelance','income','✦','#7895B2',TRUE),
(NULL,'Investment','income','↗','#B28BB7',TRUE),
(NULL,'Other income','income','◈','#9AA3AD',TRUE);

CREATE OR REPLACE VIEW v_monthly_user_summary AS
SELECT user_id, DATE_FORMAT(transaction_date,'%Y-%m-01') AS month_start,
 SUM(CASE WHEN transaction_type='income' THEN amount ELSE 0 END) AS total_income,
 SUM(CASE WHEN transaction_type='expense' THEN amount ELSE 0 END) AS total_expense,
 SUM(CASE WHEN transaction_type='income' THEN amount ELSE -amount END) AS net_cashflow
FROM transactions GROUP BY user_id, DATE_FORMAT(transaction_date,'%Y-%m-01');

CREATE OR REPLACE VIEW v_category_spending AS
SELECT t.user_id, t.category_id, c.name AS category_name,
 DATE_FORMAT(t.transaction_date,'%Y-%m-01') AS month_start, SUM(t.amount) AS total_spent,
 COUNT(*) AS transaction_count
FROM transactions t LEFT JOIN categories c ON c.category_id=t.category_id
WHERE t.transaction_type='expense'
GROUP BY t.user_id,t.category_id,c.name,DATE_FORMAT(t.transaction_date,'%Y-%m-01');

DELIMITER $$
CREATE PROCEDURE sp_user_monthly_summary(IN p_user_id BIGINT UNSIGNED, IN p_month DATE)
BEGIN
  SELECT COALESCE(SUM(CASE WHEN transaction_type='income' THEN amount END),0) AS income,
         COALESCE(SUM(CASE WHEN transaction_type='expense' THEN amount END),0) AS expenses,
         COALESCE(SUM(CASE WHEN transaction_type='income' THEN amount ELSE -amount END),0) AS balance
  FROM transactions WHERE user_id=p_user_id
    AND transaction_date >= DATE_FORMAT(p_month,'%Y-%m-01')
    AND transaction_date < DATE_ADD(DATE_FORMAT(p_month,'%Y-%m-01'),INTERVAL 1 MONTH);
END$$

CREATE TRIGGER trg_goal_contribution_after_insert
AFTER INSERT ON goal_contributions FOR EACH ROW
BEGIN
  UPDATE savings_goals SET current_amount=current_amount+NEW.amount,
    status=IF(current_amount>=target_amount,'completed',status)
  WHERE goal_id=NEW.goal_id AND user_id=NEW.user_id;
END$$
DELIMITER ;
