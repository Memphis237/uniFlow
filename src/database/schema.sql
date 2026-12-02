CREATE DATABASE IF NOT EXISTS uniflow
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE uniflow;

-- 1. Users
CREATE TABLE Users (
    Id_users INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    first_name VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    adresse VARCHAR(255),
    postal_code VARCHAR(20),
    city VARCHAR(120),
    country VARCHAR(120),
    phone VARCHAR(30),
    is_online BOOLEAN DEFAULT FALSE,
    last_seen DATETIME,
    role VARCHAR(50) NOT NULL DEFAULT 'student',
    biographie VARCHAR(255),
    avatar VARCHAR(255),
    cover_image VARCHAR(255),
    status VARCHAR(50) NOT NULL DEFAULT 'active',
    auth_token_version INT UNSIGNED NOT NULL DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Revoked JWT identifiers, retained until their original expiration
CREATE TABLE Revoked_auth_tokens (
    jti CHAR(32) NOT NULL PRIMARY KEY,
    expires_at DATETIME NOT NULL,
    INDEX idx_revoked_auth_tokens_expiration (expires_at)
);

-- 1.1 Email verification codes
CREATE TABLE Email_verification_codes (
    Id_verifications BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    Id_users INT NULL,
    purpose ENUM(
        'signup',
        'email_change',
        'email_change_confirm',
        'password_change',
        'password_reset'
    ) NOT NULL,
    email VARCHAR(100) NOT NULL,
    code_hash CHAR(64) NOT NULL,
    pending_name VARCHAR(255) NULL,
    pending_first_name VARCHAR(255) NULL,
    pending_password VARCHAR(255) NULL,
    pending_email VARCHAR(100) NULL,
    expires_at DATETIME NOT NULL,
    last_sent_at DATETIME NOT NULL,
    attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX (Id_users, purpose, email),

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 1.2 Login attempt counters, tracked per email address and IP
CREATE TABLE Login_attempts (
    Id_login_attempt BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(200) NOT NULL,
    ip_address VARCHAR(45) NOT NULL,
    attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
    locked_until BIGINT UNSIGNED NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_login_attempt_email_ip (email, ip_address),
    INDEX idx_login_attempt_locked_until (locked_until)
);

-- 1.3 Signup email-code requests, limited per account email
CREATE TABLE Signup_code_request_limits (
    email VARCHAR(100) NOT NULL PRIMARY KEY,
    request_count TINYINT UNSIGNED NOT NULL DEFAULT 0,
    window_started_at DATETIME NOT NULL,
    last_requested_at DATETIME NOT NULL
);

-- 2. Categories
CREATE TABLE Categories (
    Id_categories INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description VARCHAR(255)
);

-- 3. Services
CREATE TABLE Services (
    Id_services INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    price DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    location VARCHAR(255),
    status VARCHAR(50) NOT NULL DEFAULT 'active',
    description TEXT,
    unit VARCHAR(80) NOT NULL DEFAULT 'la prestation',
    Id_categories INT NOT NULL,
    Id_users INT NOT NULL,

    FOREIGN KEY (Id_categories)
        REFERENCES Categories(Id_categories)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 4. Bookings
CREATE TABLE Bookings (
    Id_bookings INT AUTO_INCREMENT PRIMARY KEY,
    scheduled_at DATETIME NOT NULL,
    message VARCHAR(255),
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,
    Id_services INT NOT NULL,
    Id_users INT NOT NULL,

    FOREIGN KEY (Id_services)
        REFERENCES Services(Id_services)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 5. Conversations
CREATE TABLE Conversations (
    Id_conversations INT AUTO_INCREMENT PRIMARY KEY,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 6. Messages
CREATE TABLE Messages (
    Id_messages INT AUTO_INCREMENT PRIMARY KEY,
    content TEXT NOT NULL,
    read_at DATETIME NULL,
    delivered_at DATETIME NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    Id_users INT NOT NULL,
    Id_conversations INT NOT NULL,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    FOREIGN KEY (Id_conversations)
        REFERENCES Conversations(Id_conversations)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 6.1 Fichiers joints des messages
CREATE TABLE Message_attachments (
    Id_attachments INT AUTO_INCREMENT PRIMARY KEY,
    Id_messages INT NOT NULL,
    name_original VARCHAR(255) NOT NULL,
    file_path VARCHAR(255) NOT NULL,
    mime_type VARCHAR(120) NOT NULL,
    file_size BIGINT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (Id_messages)
        REFERENCES Messages(Id_messages)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 7. Association Users / Conversations
CREATE TABLE lier (
    Id_users INT NOT NULL,
    Id_conversations INT NOT NULL,

    PRIMARY KEY (Id_users, Id_conversations),

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    FOREIGN KEY (Id_conversations)
        REFERENCES Conversations(Id_conversations)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 8. Reviews
CREATE TABLE Reviews (
    Id_reviews INT AUTO_INCREMENT PRIMARY KEY,
    rating INT NOT NULL,
    comment VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    Id_bookings INT NOT NULL,
    Id_users INT NOT NULL,

    CONSTRAINT chk_rating CHECK (rating BETWEEN 1 AND 5),

    FOREIGN KEY (Id_bookings)
        REFERENCES Bookings(Id_bookings)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 9. Favorites
CREATE TABLE Favorites (
    Id_favorites INT AUTO_INCREMENT PRIMARY KEY,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    Id_services INT NOT NULL,
    Id_users INT NOT NULL,

    UNIQUE (Id_services, Id_users),

    FOREIGN KEY (Id_services)
        REFERENCES Services(Id_services)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 10. Notifications
CREATE TABLE Notifications (
    Id_notifications INT AUTO_INCREMENT PRIMARY KEY,
    type VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    read_at DATETIME NULL,
    link VARCHAR(255),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    Id_users INT NOT NULL,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 11. Events
CREATE TABLE Events (
    Id_events INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    location VARCHAR(255),
    address VARCHAR(255),
    postal_code VARCHAR(20),
    city VARCHAR(120),
    country VARCHAR(120),
    starts_at DATETIME NOT NULL,
    ends_at DATETIME,
    max_participants INT,
    status VARCHAR(255) NOT NULL DEFAULT 'draft',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    published_until DATETIME NULL,
    Id_users INT NOT NULL,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- 11.1 Publications du campus
CREATE TABLE Campus_posts (
    Id_posts INT AUTO_INCREMENT PRIMARY KEY,
    content TEXT NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Id_users INT NOT NULL,
    INDEX (created_at),
    FOREIGN KEY (Id_users) REFERENCES Users(Id_users)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- 12. Events_participants
-- Une ligne par utilisateur inscrit à un événement
CREATE TABLE Events_participants (
    Id_events INT NOT NULL,
    Id_users INT NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'registered',
    registered_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (Id_events, Id_users),

    FOREIGN KEY (Id_events)
        REFERENCES Events(Id_events)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    FOREIGN KEY (Id_users)
        REFERENCES Users(Id_users)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);

-- 13. Media
CREATE TABLE Media (
    Id_media INT AUTO_INCREMENT PRIMARY KEY,
    uploaded_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    name_media VARCHAR(255) NOT NULL,
    file_path VARCHAR(255) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    file_size BIGINT,
    Id_services INT NULL,
    Id_events INT NULL,

    CONSTRAINT chk_media_parent CHECK (
        (Id_services IS NOT NULL AND Id_events IS NULL)
        OR
        (Id_services IS NULL AND Id_events IS NOT NULL)
    ),

    FOREIGN KEY (Id_services)
        REFERENCES Services(Id_services)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    FOREIGN KEY (Id_events)
        REFERENCES Events(Id_events)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);
