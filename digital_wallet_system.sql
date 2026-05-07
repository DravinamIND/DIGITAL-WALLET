-- ============================================================
--  DIGITAL WALLET SYSTEM FOR COLLEGE PAYMENTS
--  Database Management Systems Project
--  Members: Nitin 1024170235, Dravinam Indravanshi 1024170244
--  Academic Year: 2025-26
-- ============================================================
--  Covers: DDL · DML · Views · Stored Procedures · Functions
--          Triggers · Cursors · Transaction Control (ACID)
--          Exception Handling · Normalization (BCNF)
-- ============================================================


-- ============================================================
-- SECTION 1 : SCHEMA CREATION  (DDL)
-- ============================================================

-- Drop in reverse FK order so re-runs are clean
DROP TABLE IF EXISTS AuditLogs;
DROP TABLE IF EXISTS TransactionRules;
DROP TABLE IF EXISTS Transactions;
DROP TABLE IF EXISTS TransactionTypes;
DROP TABLE IF EXISTS Wallets;
DROP TABLE IF EXISTS Users;
DROP TABLE IF EXISTS Roles;

-- -----------------------------------------------------------
-- 1.1  Roles  (Strong Entity)
-- -----------------------------------------------------------
CREATE TABLE Roles (
    RoleID   INT            NOT NULL AUTO_INCREMENT,
    RoleName VARCHAR(50)    NOT NULL,
    CONSTRAINT pk_Roles       PRIMARY KEY (RoleID),
    CONSTRAINT uq_RoleName    UNIQUE      (RoleName),
    CONSTRAINT chk_RoleName   CHECK       (RoleName IN ('Student','Staff','Admin'))
);

-- -----------------------------------------------------------
-- 1.2  Users  (Strong Entity)
-- -----------------------------------------------------------
CREATE TABLE Users (
    UserID           INT           NOT NULL AUTO_INCREMENT,
    FirstName        VARCHAR(100)  NOT NULL,
    LastName         VARCHAR(100)  NOT NULL,
    Email            VARCHAR(255)  NOT NULL,
    PasswordHash     VARCHAR(255)  NOT NULL,
    UserRoleID       INT           NOT NULL,
    RegistrationDate DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status           VARCHAR(20)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_Users        PRIMARY KEY (UserID),
    CONSTRAINT uq_Email        UNIQUE      (Email),
    CONSTRAINT fk_Users_Roles  FOREIGN KEY (UserRoleID) REFERENCES Roles(RoleID),
    CONSTRAINT chk_UserStatus  CHECK       (Status IN ('Active','Inactive'))
);

-- -----------------------------------------------------------
-- 1.3  Wallets  (Strong Entity – 1:1 with Users)
-- -----------------------------------------------------------
CREATE TABLE Wallets (
    WalletID        INT             NOT NULL AUTO_INCREMENT,
    UserID          INT             NOT NULL,
    Balance         DECIMAL(15,2)   NOT NULL DEFAULT 0.00,
    CreationDate    DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    LastUpdatedDate DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP
                                    ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_Wallets          PRIMARY KEY (WalletID),
    CONSTRAINT uq_Wallet_User      UNIQUE      (UserID),          -- enforces 1:1
    CONSTRAINT fk_Wallets_Users    FOREIGN KEY (UserID)  REFERENCES Users(UserID),
    CONSTRAINT chk_Balance         CHECK       (Balance >= 0)
);

-- -----------------------------------------------------------
-- 1.4  TransactionTypes  (Strong Entity – lookup / dimension)
-- -----------------------------------------------------------
CREATE TABLE TransactionTypes (
    TypeID   INT           NOT NULL AUTO_INCREMENT,
    TypeName VARCHAR(100)  NOT NULL,
    CONSTRAINT pk_TxTypes   PRIMARY KEY (TypeID),
    CONSTRAINT uq_TypeName  UNIQUE      (TypeName)
);

-- -----------------------------------------------------------
-- 1.5  Transactions  (Strong Entity)
-- -----------------------------------------------------------
CREATE TABLE Transactions (
    TransactionID        INT            NOT NULL AUTO_INCREMENT,
    WalletID             INT            NOT NULL,
    TypeID               INT            NOT NULL,
    Amount               DECIMAL(15,2)  NOT NULL,
    TransactionTimestamp DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Description          VARCHAR(500),
    Status               VARCHAR(20)    NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_Transactions         PRIMARY KEY (TransactionID),
    CONSTRAINT fk_Tx_Wallets           FOREIGN KEY (WalletID) REFERENCES Wallets(WalletID),
    CONSTRAINT fk_Tx_Types             FOREIGN KEY (TypeID)   REFERENCES TransactionTypes(TypeID),
    CONSTRAINT chk_Amount              CHECK       (Amount > 0),
    CONSTRAINT chk_TxStatus            CHECK       (Status IN ('Success','Failure','Pending'))
);

-- -----------------------------------------------------------
-- 1.6  AuditLogs  (Strong Entity – immutable append-only log)
-- -----------------------------------------------------------
CREATE TABLE AuditLogs (
    LogID            INT           NOT NULL AUTO_INCREMENT,
    UserID           INT,                                   -- nullable: system events
    TransactionID    INT,                                   -- nullable: pre-tx events
    EventTimestamp   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    EventType        VARCHAR(100)  NOT NULL,
    Details          TEXT,
    Outcome          VARCHAR(20)   NOT NULL,
    CONSTRAINT pk_AuditLogs        PRIMARY KEY (LogID),
    CONSTRAINT fk_AL_Users         FOREIGN KEY (UserID)        REFERENCES Users(UserID),
    CONSTRAINT fk_AL_Transactions  FOREIGN KEY (TransactionID) REFERENCES Transactions(TransactionID),
    CONSTRAINT chk_Outcome         CHECK       (Outcome IN ('Success','Failure','Info'))
);

-- -----------------------------------------------------------
-- 1.7  TransactionRules  (Strong Entity – configurable limits)
-- -----------------------------------------------------------
CREATE TABLE TransactionRules (
    RuleID           INT            NOT NULL AUTO_INCREMENT,
    RuleName         VARCHAR(100)   NOT NULL,
    RuleValue        DECIMAL(15,2)  NOT NULL,
    AppliesToRoleID  INT,                                   -- NULL = applies to all
    Status           VARCHAR(20)    NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_Rules         PRIMARY KEY (RuleID),
    CONSTRAINT uq_RuleName      UNIQUE      (RuleName),
    CONSTRAINT fk_Rules_Roles   FOREIGN KEY (AppliesToRoleID) REFERENCES Roles(RoleID),
    CONSTRAINT chk_RuleStatus   CHECK       (Status IN ('Active','Inactive')),
    CONSTRAINT chk_RuleValue    CHECK       (RuleValue > 0)
);


-- ============================================================
-- SECTION 2 : INITIAL SEED DATA  (DML – INSERT)
-- ============================================================

-- 2.1  Roles
INSERT INTO Roles (RoleName) VALUES ('Student'), ('Staff'), ('Admin');

-- 2.2  Transaction Types
INSERT INTO TransactionTypes (TypeName) VALUES
    ('Add Money'),
    ('Fee Payment'),
    ('Canteen'),
    ('Library Fine'),
    ('Event Payment'),
    ('Refund');

-- 2.3  Transaction Rules
--      Rule names are unique; AppliesToRoleID=NULL means all roles.
INSERT INTO TransactionRules (RuleName, RuleValue, AppliesToRoleID, Status) VALUES
    ('Daily Limit',       5000.00,  NULL, 'Active'),   -- max spend per day
    ('Monthly Limit',    20000.00,  NULL, 'Active'),   -- max spend per month
    ('Min Balance',        100.00,  NULL, 'Active'),   -- wallet floor after deduction
    ('Max Single Topup', 10000.00,  NULL, 'Active');   -- cap on a single Add Money

-- 2.4  Sample Users  (passwords are SHA2 hashes for demo)
INSERT INTO Users (FirstName, LastName, Email, PasswordHash, UserRoleID) VALUES
    ('Ayush',   'Vaibhav', 'ayush@college.edu',   SHA2('pass@123', 256), 1),  -- Student
    ('Barleen', 'Kaur',    'barleen@college.edu',  SHA2('pass@123', 256), 1),  -- Student
    ('Kunjal',  'Syal',    'kunjal@college.edu',   SHA2('pass@123', 256), 1),  -- Student
    ('Prof',    'Sharma',  'sharma@college.edu',   SHA2('admin@123',256), 3),  -- Admin
    ('Ravi',    'Kumar',   'ravi@college.edu',     SHA2('staff@123',256), 2);  -- Staff

-- 2.5  Create wallets for every user (automated below via procedure)
-- Wallets are provisioned by stored procedure CreateWallet called after user insert.


-- ============================================================
-- SECTION 3 : STORED PROCEDURES
-- ============================================================

DELIMITER $$

-- -----------------------------------------------------------
-- 3.1  CreateWallet – provision a wallet for a new user
-- -----------------------------------------------------------
CREATE PROCEDURE CreateWallet(IN p_UserID INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Wallet Creation', 'Failed to create wallet.', 'Failure');
    END;

    START TRANSACTION;
        INSERT INTO Wallets(UserID, Balance)
        VALUES(p_UserID, 0.00);

        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Wallet Creation', 'Wallet provisioned successfully.', 'Success');
    COMMIT;
END$$

-- -----------------------------------------------------------
-- 3.2  AddMoney – top-up a user's wallet
-- -----------------------------------------------------------
CREATE PROCEDURE AddMoney(
    IN p_UserID  INT,
    IN p_Amount  DECIMAL(15,2)
)
BEGIN
    DECLARE v_WalletID      INT;
    DECLARE v_MaxTopup      DECIMAL(15,2);
    DECLARE v_TxID          INT;
    DECLARE v_AddTypeID     INT;
    DECLARE v_ErrMsg        VARCHAR(255) DEFAULT '';

    -- Exit handler: rolls back and logs any SQL exception
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Add Money', CONCAT('Exception during top-up. Amount: ', p_Amount), 'Failure');
    END;

    -- ── Validate amount is positive
    IF p_Amount <= 0 THEN
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Add Money', 'Invalid amount (<= 0).', 'Failure');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be positive.';
    END IF;

    -- ── Fetch wallet
    SELECT WalletID INTO v_WalletID
    FROM Wallets WHERE UserID = p_UserID;

    IF v_WalletID IS NULL THEN
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Add Money', 'Wallet not found.', 'Failure');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Wallet not found for user.';
    END IF;

    -- ── Check Max Single Topup rule
    SELECT RuleValue INTO v_MaxTopup
    FROM TransactionRules
    WHERE RuleName = 'Max Single Topup' AND Status = 'Active'
    LIMIT 1;

    IF v_MaxTopup IS NOT NULL AND p_Amount > v_MaxTopup THEN
        SET v_ErrMsg = CONCAT('Top-up ₹', p_Amount, ' exceeds single-topup limit ₹', v_MaxTopup);
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Add Money', v_ErrMsg, 'Failure');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Exceeds maximum single top-up limit.';
    END IF;

    -- ── Resolve TypeID for 'Add Money'
    SELECT TypeID INTO v_AddTypeID FROM TransactionTypes WHERE TypeName = 'Add Money';

    START TRANSACTION;

        -- Record transaction with Pending status
        INSERT INTO Transactions(WalletID, TypeID, Amount, Description, Status)
        VALUES(v_WalletID, v_AddTypeID, p_Amount, 'Wallet top-up', 'Pending');

        SET v_TxID = LAST_INSERT_ID();

        -- Credit the wallet
        UPDATE Wallets
        SET Balance = Balance + p_Amount,
            LastUpdatedDate = NOW()
        WHERE WalletID = v_WalletID;

        -- Mark transaction Success
        UPDATE Transactions SET Status = 'Success' WHERE TransactionID = v_TxID;

        -- Audit entry
        INSERT INTO AuditLogs(UserID, TransactionID, EventType, Details, Outcome)
        VALUES(p_UserID, v_TxID, 'Add Money',
               CONCAT('Credited ₹', p_Amount, ' to WalletID ', v_WalletID), 'Success');

    COMMIT;

    SELECT CONCAT('✓ Wallet credited with ₹', p_Amount) AS Result;
END$$

-- -----------------------------------------------------------
-- 3.3  DeductMoney – debit wallet for a payment
-- -----------------------------------------------------------
CREATE PROCEDURE DeductMoney(
    IN p_UserID      INT,
    IN p_Amount      DECIMAL(15,2),
    IN p_TypeName    VARCHAR(100),
    IN p_Description VARCHAR(500)
)
BEGIN
    DECLARE v_WalletID      INT;
    DECLARE v_TypeID        INT;
    DECLARE v_Balance       DECIMAL(15,2);
    DECLARE v_MinBal        DECIMAL(15,2);
    DECLARE v_DailyLimit    DECIMAL(15,2);
    DECLARE v_MonthlyLimit  DECIMAL(15,2);
    DECLARE v_DailySpent    DECIMAL(15,2) DEFAULT 0;
    DECLARE v_MonthlySpent  DECIMAL(15,2) DEFAULT 0;
    DECLARE v_TxID          INT;
    DECLARE v_ErrMsg        VARCHAR(255);
    DECLARE v_RoleID        INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Deduct Money',
               CONCAT('Unhandled exception. Amount: ₹', p_Amount), 'Failure');
    END;

    -- ── Basic validation
    IF p_Amount <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be positive.';
    END IF;

    -- ── Fetch wallet & balance
    SELECT WalletID, Balance INTO v_WalletID, v_Balance
    FROM Wallets WHERE UserID = p_UserID;

    IF v_WalletID IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Wallet not found.';
    END IF;

    -- ── Fetch user role (for role-specific rules, extensible)
    SELECT UserRoleID INTO v_RoleID FROM Users WHERE UserID = p_UserID;

    -- ── Fetch rules (Active only)
    SELECT RuleValue INTO v_MinBal       FROM TransactionRules WHERE RuleName='Min Balance'    AND Status='Active' LIMIT 1;
    SELECT RuleValue INTO v_DailyLimit   FROM TransactionRules WHERE RuleName='Daily Limit'    AND Status='Active' LIMIT 1;
    SELECT RuleValue INTO v_MonthlyLimit FROM TransactionRules WHERE RuleName='Monthly Limit'  AND Status='Active' LIMIT 1;

    -- ── Compute today's spend (deductions only, Success txns)
    SELECT COALESCE(SUM(t.Amount),0) INTO v_DailySpent
    FROM Transactions t
    JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
    WHERE t.WalletID = v_WalletID
      AND t.Status   = 'Success'
      AND tt.TypeName <> 'Add Money'
      AND DATE(t.TransactionTimestamp) = CURDATE();

    -- ── Compute this month's spend
    SELECT COALESCE(SUM(t.Amount),0) INTO v_MonthlySpent
    FROM Transactions t
    JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
    WHERE t.WalletID = v_WalletID
      AND t.Status   = 'Success'
      AND tt.TypeName <> 'Add Money'
      AND YEAR(t.TransactionTimestamp)  = YEAR(NOW())
      AND MONTH(t.TransactionTimestamp) = MONTH(NOW());

    -- ── RULE: Minimum Balance
    IF (v_Balance - p_Amount) < v_MinBal THEN
        SET v_ErrMsg = CONCAT('Insufficient balance. Current: ₹', v_Balance,
                              ', Min required: ₹', v_MinBal);
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Deduct Money', v_ErrMsg, 'Failure');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction violates minimum balance rule.';
    END IF;

    -- ── RULE: Daily Limit
    IF (v_DailySpent + p_Amount) > v_DailyLimit THEN
        SET v_ErrMsg = CONCAT('Daily limit exceeded. Spent today: ₹', v_DailySpent,
                              ', Limit: ₹', v_DailyLimit);
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Deduct Money', v_ErrMsg, 'Failure');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction exceeds daily spending limit.';
    END IF;

    -- ── RULE: Monthly Limit
    IF (v_MonthlySpent + p_Amount) > v_MonthlyLimit THEN
        SET v_ErrMsg = CONCAT('Monthly limit exceeded. Spent this month: ₹', v_MonthlySpent,
                              ', Limit: ₹', v_MonthlyLimit);
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_UserID, 'Deduct Money', v_ErrMsg, 'Failure');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction exceeds monthly spending limit.';
    END IF;

    -- ── Resolve TypeID
    SELECT TypeID INTO v_TypeID FROM TransactionTypes WHERE TypeName = p_TypeName;
    IF v_TypeID IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown transaction type.';
    END IF;

    START TRANSACTION;

        -- Record with Pending status
        INSERT INTO Transactions(WalletID, TypeID, Amount, Description, Status)
        VALUES(v_WalletID, v_TypeID, p_Amount, p_Description, 'Pending');

        SET v_TxID = LAST_INSERT_ID();

        -- SAVEPOINT after insert so we can rollback just the balance update if needed
        SAVEPOINT sp_after_tx_insert;

        -- Debit the wallet
        UPDATE Wallets
        SET Balance = Balance - p_Amount,
            LastUpdatedDate = NOW()
        WHERE WalletID = v_WalletID;

        -- Mark Success
        UPDATE Transactions SET Status = 'Success' WHERE TransactionID = v_TxID;

        INSERT INTO AuditLogs(UserID, TransactionID, EventType, Details, Outcome)
        VALUES(p_UserID, v_TxID, 'Deduct Money',
               CONCAT('Debited ₹', p_Amount, ' [', p_TypeName, '] — ', p_Description), 'Success');

    COMMIT;

    SELECT CONCAT('✓ Debited ₹', p_Amount, ' for ', p_TypeName) AS Result;
END$$

-- -----------------------------------------------------------
-- 3.4  GetTransactionHistory – filtered history for a user
-- -----------------------------------------------------------
CREATE PROCEDURE GetTransactionHistory(
    IN p_UserID   INT,
    IN p_FromDate DATE,
    IN p_ToDate   DATE
)
BEGIN
    SELECT
        t.TransactionID,
        tt.TypeName,
        t.Amount,
        t.Status,
        t.TransactionTimestamp,
        t.Description
    FROM Transactions t
    JOIN Wallets          w  ON w.WalletID = t.WalletID
    JOIN TransactionTypes tt ON tt.TypeID  = t.TypeID
    WHERE w.UserID = p_UserID
      AND DATE(t.TransactionTimestamp) BETWEEN p_FromDate AND p_ToDate
    ORDER BY t.TransactionTimestamp DESC;
END$$

-- -----------------------------------------------------------
-- 3.5  GetAuditLog – admin procedure to review audit entries
-- -----------------------------------------------------------
CREATE PROCEDURE GetAuditLog(
    IN p_UserID  INT,       -- NULL = all users
    IN p_Outcome VARCHAR(20) -- NULL = all outcomes
)
BEGIN
    SELECT
        al.LogID,
        CONCAT(u.FirstName,' ',u.LastName) AS UserName,
        al.TransactionID,
        al.EventTimestamp,
        al.EventType,
        al.Details,
        al.Outcome
    FROM AuditLogs al
    LEFT JOIN Users u ON u.UserID = al.UserID
    WHERE (p_UserID  IS NULL OR al.UserID  = p_UserID)
      AND (p_Outcome IS NULL OR al.Outcome = p_Outcome)
    ORDER BY al.EventTimestamp DESC;
END$$

-- -----------------------------------------------------------
-- 3.6  MonthlySpendingReport – cursor-driven report per user
-- -----------------------------------------------------------
CREATE PROCEDURE MonthlySpendingReport(
    IN p_Year  INT,
    IN p_Month INT
)
BEGIN
    DECLARE v_Done      INT DEFAULT 0;
    DECLARE v_UserID    INT;
    DECLARE v_FName     VARCHAR(100);
    DECLARE v_LName     VARCHAR(100);
    DECLARE v_Total     DECIMAL(15,2);

    -- CURSOR: iterate over every user who had transactions that month
    DECLARE cur_users CURSOR FOR
        SELECT DISTINCT u.UserID, u.FirstName, u.LastName
        FROM Users u
        JOIN Wallets w       ON w.UserID  = u.UserID
        JOIN Transactions t  ON t.WalletID = w.WalletID
        JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
        WHERE t.Status = 'Success'
          AND tt.TypeName <> 'Add Money'
          AND YEAR(t.TransactionTimestamp)  = p_Year
          AND MONTH(t.TransactionTimestamp) = p_Month;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_Done = 1;

    -- Temp table to hold report rows
    DROP TEMPORARY TABLE IF EXISTS tmp_report;
    CREATE TEMPORARY TABLE tmp_report (
        UserID    INT,
        FullName  VARCHAR(200),
        TotalSpent DECIMAL(15,2)
    );

    OPEN cur_users;
    read_loop: LOOP
        FETCH cur_users INTO v_UserID, v_FName, v_LName;
        IF v_Done = 1 THEN LEAVE read_loop; END IF;

        -- Aggregate spend for this user in the given month
        SELECT COALESCE(SUM(t.Amount),0) INTO v_Total
        FROM Transactions t
        JOIN Wallets w       ON w.WalletID  = t.WalletID
        JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
        WHERE w.UserID = v_UserID
          AND t.Status = 'Success'
          AND tt.TypeName <> 'Add Money'
          AND YEAR(t.TransactionTimestamp)  = p_Year
          AND MONTH(t.TransactionTimestamp) = p_Month;

        INSERT INTO tmp_report VALUES(v_UserID, CONCAT(v_FName,' ',v_LName), v_Total);
    END LOOP;
    CLOSE cur_users;

    SELECT * FROM tmp_report ORDER BY TotalSpent DESC;
    DROP TEMPORARY TABLE IF EXISTS tmp_report;
END$$

-- -----------------------------------------------------------
-- 3.7  UpdateTransactionRule – admin modifies a rule value
-- -----------------------------------------------------------
CREATE PROCEDURE UpdateTransactionRule(
    IN p_AdminUserID INT,
    IN p_RuleName    VARCHAR(100),
    IN p_NewValue    DECIMAL(15,2)
)
BEGIN
    DECLARE v_OldValue DECIMAL(15,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_AdminUserID, 'Rule Update', CONCAT('Failed to update rule: ', p_RuleName), 'Failure');
    END;

    SELECT RuleValue INTO v_OldValue FROM TransactionRules WHERE RuleName = p_RuleName;

    START TRANSACTION;
        UPDATE TransactionRules
        SET RuleValue = p_NewValue
        WHERE RuleName = p_RuleName;

        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(p_AdminUserID, 'Rule Update',
               CONCAT('Rule "', p_RuleName, '" changed from ₹', v_OldValue,' to ₹', p_NewValue), 'Success');
    COMMIT;

    SELECT CONCAT('✓ Rule "', p_RuleName, '" updated to ₹', p_NewValue) AS Result;
END$$

DELIMITER ;


-- ============================================================
-- SECTION 4 : FUNCTIONS
-- ============================================================

DELIMITER $$

-- -----------------------------------------------------------
-- 4.1  GetWalletBalance(p_UserID) → DECIMAL
-- -----------------------------------------------------------
CREATE FUNCTION GetWalletBalance(p_UserID INT)
RETURNS DECIMAL(15,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Balance DECIMAL(15,2) DEFAULT 0.00;
    SELECT Balance INTO v_Balance FROM Wallets WHERE UserID = p_UserID;
    RETURN COALESCE(v_Balance, 0.00);
END$$

-- -----------------------------------------------------------
-- 4.2  CheckDailyLimit(p_UserID, p_Amount) → BOOLEAN (TINYINT)
--      Returns 1 if the transaction is WITHIN limit, 0 if EXCEEDED
-- -----------------------------------------------------------
CREATE FUNCTION CheckDailyLimit(p_UserID INT, p_Amount DECIMAL(15,2))
RETURNS TINYINT(1)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_DailyLimit  DECIMAL(15,2) DEFAULT 0;
    DECLARE v_DailySpent  DECIMAL(15,2) DEFAULT 0;
    DECLARE v_WalletID    INT;

    SELECT WalletID INTO v_WalletID FROM Wallets WHERE UserID = p_UserID;

    SELECT COALESCE(SUM(t.Amount),0) INTO v_DailySpent
    FROM Transactions t
    JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
    WHERE t.WalletID = v_WalletID
      AND t.Status   = 'Success'
      AND tt.TypeName <> 'Add Money'
      AND DATE(t.TransactionTimestamp) = CURDATE();

    SELECT RuleValue INTO v_DailyLimit
    FROM TransactionRules WHERE RuleName='Daily Limit' AND Status='Active' LIMIT 1;

    RETURN IF((v_DailySpent + p_Amount) <= v_DailyLimit, 1, 0);
END$$

-- -----------------------------------------------------------
-- 4.3  CheckMonthlyLimit(p_UserID, p_Amount) → BOOLEAN
-- -----------------------------------------------------------
CREATE FUNCTION CheckMonthlyLimit(p_UserID INT, p_Amount DECIMAL(15,2))
RETURNS TINYINT(1)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_MonthlyLimit DECIMAL(15,2) DEFAULT 0;
    DECLARE v_MonthlySpent DECIMAL(15,2) DEFAULT 0;
    DECLARE v_WalletID     INT;

    SELECT WalletID INTO v_WalletID FROM Wallets WHERE UserID = p_UserID;

    SELECT COALESCE(SUM(t.Amount),0) INTO v_MonthlySpent
    FROM Transactions t
    JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
    WHERE t.WalletID = v_WalletID
      AND t.Status   = 'Success'
      AND tt.TypeName <> 'Add Money'
      AND YEAR(t.TransactionTimestamp)  = YEAR(NOW())
      AND MONTH(t.TransactionTimestamp) = MONTH(NOW());

    SELECT RuleValue INTO v_MonthlyLimit
    FROM TransactionRules WHERE RuleName='Monthly Limit' AND Status='Active' LIMIT 1;

    RETURN IF((v_MonthlySpent + p_Amount) <= v_MonthlyLimit, 1, 0);
END$$

-- -----------------------------------------------------------
-- 4.4  IsWalletActive(p_UserID) → BOOLEAN
-- -----------------------------------------------------------
CREATE FUNCTION IsWalletActive(p_UserID INT)
RETURNS TINYINT(1)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Status VARCHAR(20);
    SELECT Status INTO v_Status FROM Users WHERE UserID = p_UserID;
    RETURN IF(v_Status = 'Active', 1, 0);
END$$

DELIMITER ;


-- ============================================================
-- SECTION 5 : TRIGGERS
-- ============================================================

DELIMITER $$

-- -----------------------------------------------------------
-- 5.1  trg_BeforeTransactionInsert
--      Fires BEFORE every INSERT on Transactions.
--      Validates: balance ≥ min-balance, daily limit, monthly limit.
--      Blocks the INSERT (via SIGNAL) if any rule is violated.
-- -----------------------------------------------------------
CREATE TRIGGER trg_BeforeTransactionInsert
BEFORE INSERT ON Transactions
FOR EACH ROW
BEGIN
    DECLARE v_UserID       INT;
    DECLARE v_Balance      DECIMAL(15,2);
    DECLARE v_MinBal       DECIMAL(15,2);
    DECLARE v_DailyLimit   DECIMAL(15,2);
    DECLARE v_MonthlyLimit DECIMAL(15,2);
    DECLARE v_DailySpent   DECIMAL(15,2) DEFAULT 0;
    DECLARE v_MonthlySpent DECIMAL(15,2) DEFAULT 0;
    DECLARE v_TypeName     VARCHAR(100);

    -- Only validate debit transactions (not 'Add Money')
    SELECT TypeName INTO v_TypeName FROM TransactionTypes WHERE TypeID = NEW.TypeID;
    IF v_TypeName = 'Add Money' THEN
        LEAVE trg_BeforeTransactionInsert;   -- skip checks for top-ups
    END IF;

    -- Fetch owner and balance
    SELECT UserID, Balance INTO v_UserID, v_Balance
    FROM Wallets WHERE WalletID = NEW.WalletID;

    -- Fetch active rules
    SELECT RuleValue INTO v_MinBal       FROM TransactionRules WHERE RuleName='Min Balance'    AND Status='Active' LIMIT 1;
    SELECT RuleValue INTO v_DailyLimit   FROM TransactionRules WHERE RuleName='Daily Limit'    AND Status='Active' LIMIT 1;
    SELECT RuleValue INTO v_MonthlyLimit FROM TransactionRules WHERE RuleName='Monthly Limit'  AND Status='Active' LIMIT 1;

    -- Today's spend
    SELECT COALESCE(SUM(t.Amount),0) INTO v_DailySpent
    FROM Transactions t
    JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
    WHERE t.WalletID = NEW.WalletID
      AND t.Status   = 'Success'
      AND tt.TypeName <> 'Add Money'
      AND DATE(t.TransactionTimestamp) = CURDATE();

    -- This month's spend
    SELECT COALESCE(SUM(t.Amount),0) INTO v_MonthlySpent
    FROM Transactions t
    JOIN TransactionTypes tt ON tt.TypeID = t.TypeID
    WHERE t.WalletID = NEW.WalletID
      AND t.Status   = 'Success'
      AND tt.TypeName <> 'Add Money'
      AND YEAR(t.TransactionTimestamp)  = YEAR(NOW())
      AND MONTH(t.TransactionTimestamp) = MONTH(NOW());

    -- ── Rule 1: Minimum Balance
    IF (v_Balance - NEW.Amount) < v_MinBal THEN
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(v_UserID, 'Transaction Validation',
               CONCAT('BLOCKED – Min balance violation. Balance=₹', v_Balance,
                      ', MinBal=₹', v_MinBal, ', Amount=₹', NEW.Amount), 'Failure');
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction blocked: minimum balance constraint violated.';
    END IF;

    -- ── Rule 2: Daily Limit
    IF (v_DailySpent + NEW.Amount) > v_DailyLimit THEN
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(v_UserID, 'Transaction Validation',
               CONCAT('BLOCKED – Daily limit exceeded. Spent=₹', v_DailySpent,
                      ', Limit=₹', v_DailyLimit, ', Amount=₹', NEW.Amount), 'Failure');
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction blocked: daily spending limit exceeded.';
    END IF;

    -- ── Rule 3: Monthly Limit
    IF (v_MonthlySpent + NEW.Amount) > v_MonthlyLimit THEN
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(v_UserID, 'Transaction Validation',
               CONCAT('BLOCKED – Monthly limit exceeded. Spent=₹', v_MonthlySpent,
                      ', Limit=₹', v_MonthlyLimit, ', Amount=₹', NEW.Amount), 'Failure');
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction blocked: monthly spending limit exceeded.';
    END IF;
END$$

-- -----------------------------------------------------------
-- 5.2  trg_AfterWalletUpdate
--      Fires AFTER every UPDATE on Wallets.
--      Logs balance changes to AuditLogs (immutable record).
-- -----------------------------------------------------------
CREATE TRIGGER trg_AfterWalletUpdate
AFTER UPDATE ON Wallets
FOR EACH ROW
BEGIN
    IF OLD.Balance <> NEW.Balance THEN
        INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
        VALUES(
            NEW.UserID,
            'Wallet Balance Update',
            CONCAT('Balance changed from ₹', OLD.Balance, ' to ₹', NEW.Balance,
                   ' (Δ ₹', (NEW.Balance - OLD.Balance), ')'),
            'Info'
        );
    END IF;
END$$

-- -----------------------------------------------------------
-- 5.3  trg_AfterUserInsert
--      Automatically provisions a wallet whenever a new user is created.
-- -----------------------------------------------------------
CREATE TRIGGER trg_AfterUserInsert
AFTER INSERT ON Users
FOR EACH ROW
BEGIN
    INSERT INTO Wallets(UserID, Balance) VALUES(NEW.UserID, 0.00);
    INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
    VALUES(NEW.UserID, 'User Registration',
           CONCAT('New user "', NEW.FirstName, ' ', NEW.LastName, '" registered. Wallet auto-created.'),
           'Success');
END$$

DELIMITER ;


-- ============================================================
-- SECTION 6 : VIEWS
-- ============================================================

-- -----------------------------------------------------------
-- 6.1  UserWalletView  – admin overview of all users + balances
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW UserWalletView AS
    SELECT
        u.UserID,
        CONCAT(u.FirstName,' ',u.LastName)  AS FullName,
        u.Email,
        r.RoleName,
        u.Status                             AS AccountStatus,
        w.WalletID,
        w.Balance                            AS CurrentBalance,
        w.CreationDate                       AS WalletCreated,
        w.LastUpdatedDate
    FROM Users u
    JOIN Roles  r ON r.RoleID   = u.UserRoleID
    JOIN Wallets w ON w.UserID  = u.UserID;

-- -----------------------------------------------------------
-- 6.2  TransactionHistoryView  – readable transaction log
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW TransactionHistoryView AS
    SELECT
        t.TransactionID,
        u.UserID,
        CONCAT(u.FirstName,' ',u.LastName)  AS UserName,
        tt.TypeName                          AS TransactionType,
        t.Amount,
        t.Status,
        t.TransactionTimestamp,
        t.Description
    FROM Transactions t
    JOIN Wallets          w  ON w.WalletID = t.WalletID
    JOIN Users            u  ON u.UserID   = w.UserID
    JOIN TransactionTypes tt ON tt.TypeID  = t.TypeID;

-- -----------------------------------------------------------
-- 6.3  AuditLogView  – full audit trail with user names
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW AuditLogView AS
    SELECT
        al.LogID,
        al.EventTimestamp,
        COALESCE(CONCAT(u.FirstName,' ',u.LastName),'System') AS Actor,
        al.TransactionID,
        al.EventType,
        al.Details,
        al.Outcome
    FROM AuditLogs al
    LEFT JOIN Users u ON u.UserID = al.UserID
    ORDER BY al.EventTimestamp DESC;

-- -----------------------------------------------------------
-- 6.4  RuleViolationView  – failed transactions from audit log
-- -----------------------------------------------------------
CREATE OR REPLACE VIEW RuleViolationView AS
    SELECT
        al.LogID,
        al.EventTimestamp,
        COALESCE(CONCAT(u.FirstName,' ',u.LastName),'Unknown') AS UserName,
        al.EventType,
        al.Details
    FROM AuditLogs al
    LEFT JOIN Users u ON u.UserID = al.UserID
    WHERE al.Outcome = 'Failure'
      AND al.EventType IN ('Transaction Validation','Deduct Money','Add Money');


-- ============================================================
-- SECTION 7 : PROVISION WALLETS FOR SEED USERS
--             (trigger handles new users; seed users need manual call)
-- ============================================================

-- Since trg_AfterUserInsert creates wallets automatically for NEW inserts
-- but the seed data above was inserted BEFORE the trigger existed,
-- we provision them manually here.

CALL CreateWallet(1);
CALL CreateWallet(2);
CALL CreateWallet(3);
CALL CreateWallet(4);
CALL CreateWallet(5);


-- ============================================================
-- SECTION 8 : SAMPLE TRANSACTIONS (DEMO / TEST DATA)
-- ============================================================

-- Top-up wallets
CALL AddMoney(1, 3000.00);   -- Ayush  gets ₹3000
CALL AddMoney(2, 5000.00);   -- Barleen gets ₹5000
CALL AddMoney(3, 2500.00);   -- Kunjal  gets ₹2500

-- Successful payments
CALL DeductMoney(1, 500.00,  'Fee Payment',  'Semester exam form fee');
CALL DeductMoney(1, 120.00,  'Canteen',       'Lunch');
CALL DeductMoney(2, 200.00,  'Library Fine',  'Overdue book fine');
CALL DeductMoney(2, 800.00,  'Event Payment', 'Annual fest ticket');
CALL DeductMoney(3, 300.00,  'Fee Payment',   'Sports fee');


-- ============================================================
-- SECTION 9 : COMPLEX SELECT QUERIES (REPORTING)
-- ============================================================

-- 9.1  User Spending Summary (current month, grouped by type)
SELECT
    u.UserID,
    CONCAT(u.FirstName,' ',u.LastName)  AS Student,
    tt.TypeName                          AS Category,
    SUM(t.Amount)                        AS TotalSpent,
    COUNT(*)                             AS TxCount
FROM Transactions t
JOIN Wallets          w  ON w.WalletID = t.WalletID
JOIN Users            u  ON u.UserID   = w.UserID
JOIN TransactionTypes tt ON tt.TypeID  = t.TypeID
WHERE t.Status    = 'Success'
  AND tt.TypeName <> 'Add Money'
  AND YEAR(t.TransactionTimestamp)  = YEAR(NOW())
  AND MONTH(t.TransactionTimestamp) = MONTH(NOW())
GROUP BY u.UserID, tt.TypeName
ORDER BY u.UserID, TotalSpent DESC;

-- 9.2  Overall balance snapshot
SELECT * FROM UserWalletView;

-- 9.3  Full transaction history
SELECT * FROM TransactionHistoryView ORDER BY TransactionTimestamp DESC;

-- 9.4  Audit trail (all events)
SELECT * FROM AuditLogView LIMIT 50;

-- 9.5  Rule violations only
SELECT * FROM RuleViolationView;

-- 9.6  Using stored functions inline
SELECT
    UserID,
    CONCAT(FirstName,' ',LastName)          AS Student,
    GetWalletBalance(UserID)                AS Balance,
    CheckDailyLimit(UserID, 1000.00)        AS CanSpend1000Today,
    CheckMonthlyLimit(UserID, 1000.00)      AS CanSpend1000ThisMonth,
    IsWalletActive(UserID)                  AS IsActive
FROM Users
WHERE UserRoleID = (SELECT RoleID FROM Roles WHERE RoleName='Student');

-- 9.7  Monthly spending report (cursor-based procedure)
CALL MonthlySpendingReport(YEAR(NOW()), MONTH(NOW()));

-- 9.8  Audit log for a specific user
CALL GetAuditLog(1, NULL);    -- all events for UserID=1

-- 9.9  Transaction history for Ayush, all time
CALL GetTransactionHistory(1, '2020-01-01', '2099-12-31');


-- ============================================================
-- SECTION 10 : TRANSACTION CONTROL DEMONSTRATION
--              Explicit COMMIT / ROLLBACK / SAVEPOINT usage
-- ============================================================

START TRANSACTION;

    -- Attempt a payment
    SAVEPOINT sp_payment_start;

    -- This would succeed (enough balance, within limits)
    CALL DeductMoney(2, 150.00, 'Canteen', 'Coffee & snacks');

    -- Simulate a conditional rollback:
    -- (In real code you'd check a condition here)
    -- ROLLBACK TO SAVEPOINT sp_payment_start;

COMMIT;


-- ============================================================
-- SECTION 11 : ADMIN OPERATIONS
-- ============================================================

-- Raise the Daily Limit to ₹8000 (admin action, audited)
CALL UpdateTransactionRule(4, 'Daily Limit', 8000.00);

-- Deactivate a user account
UPDATE Users SET Status = 'Inactive' WHERE UserID = 3;

INSERT INTO AuditLogs(UserID, EventType, Details, Outcome)
VALUES(4, 'Account Management', 'UserID 3 deactivated by Admin.', 'Info');


-- ============================================================
-- END OF SCRIPT
-- ============================================================
