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

-- 14. Donnees fictives de demonstration (base neuve uniquement)
-- Comptes de test : mot de passe commun Test1234! (hachage bcrypt).
-- Images de services et evenements hebergees sur le CDN Unsplash.
START TRANSACTION;

INSERT INTO Categories (Id_categories, name, description) VALUES
    (1, 'Soutien scolaire', 'Cours et accompagnement academique'),
    (2, 'Informatique', 'Numerique, developpement et bureautique'),
    (3, 'Design et creation', 'Creation visuelle et photographie'),
    (4, 'Langues', 'Echanges et cours de langues'),
    (5, 'Bien-etre', 'Activites de detente et sante'),
    (6, 'Vie pratique', 'Aide et savoir-faire du quotidien'),
    (7, 'Evenementiel', 'Organisation et animation'),
    (8, 'Sport', 'Activites physiques et entrainement');

INSERT INTO Users (Id_users, name, first_name, email, password, adresse, postal_code, city, country, phone, is_online, last_seen, role, biographie, avatar, cover_image, status, auth_token_version) VALUES
    (1, 'Demo', 'Admin', 'admin@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '1 rue des Etudiants', '69001', 'Villeurbanne', 'France', '06 12 34 56 01', 0, NULL, 'admin', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=1', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (2, 'Martin', 'Camille', 'etudiant01@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '2 rue des Etudiants', '69002', 'Bron', 'France', '06 12 34 56 02', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=2', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (3, 'Bernard', 'Lucas', 'etudiant02@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '3 rue des Etudiants', '69003', 'Caluire-et-Cuire', 'France', '06 12 34 56 03', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=3', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (4, 'Dubois', 'Lea', 'etudiant03@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '4 rue des Etudiants', '69004', 'Oullins', 'France', '06 12 34 56 04', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=4', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (5, 'Thomas', 'Hugo', 'etudiant04@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '5 rue des Etudiants', '69005', 'Lyon', 'France', '06 12 34 56 05', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=5', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (6, 'Robert', 'Ines', 'etudiant05@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '6 rue des Etudiants', '69006', 'Villeurbanne', 'France', '06 12 34 56 06', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=6', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (7, 'Richard', 'Nathan', 'etudiant06@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '7 rue des Etudiants', '69007', 'Bron', 'France', '06 12 34 56 07', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=7', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (8, 'Petit', 'Jade', 'etudiant07@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '8 rue des Etudiants', '69008', 'Caluire-et-Cuire', 'France', '06 12 34 56 08', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=8', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (9, 'Durand', 'Louis', 'etudiant08@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '9 rue des Etudiants', '69009', 'Oullins', 'France', '06 12 34 56 09', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=9', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (10, 'Leroy', 'Manon', 'etudiant09@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '10 rue des Etudiants', '69000', 'Lyon', 'France', '06 12 34 56 10', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=10', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (11, 'Moreau', 'Gabriel', 'etudiant10@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '11 rue des Etudiants', '69001', 'Villeurbanne', 'France', '06 12 34 56 11', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=11', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (12, 'Simon', 'Chloe', 'etudiant11@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '12 rue des Etudiants', '69002', 'Bron', 'France', '06 12 34 56 12', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=12', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (13, 'Laurent', 'Arthur', 'etudiant12@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '13 rue des Etudiants', '69003', 'Caluire-et-Cuire', 'France', '06 12 34 56 13', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=13', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (14, 'Lefebvre', 'Sarah', 'etudiant13@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '14 rue des Etudiants', '69004', 'Oullins', 'France', '06 12 34 56 14', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=14', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (15, 'Michel', 'Adam', 'etudiant14@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '15 rue des Etudiants', '69005', 'Lyon', 'France', '06 12 34 56 15', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=15', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (16, 'Garcia', 'Emma', 'etudiant15@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '16 rue des Etudiants', '69006', 'Villeurbanne', 'France', '06 12 34 56 16', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=16', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (17, 'David', 'Noah', 'etudiant16@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '17 rue des Etudiants', '69007', 'Bron', 'France', '06 12 34 56 17', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=17', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (18, 'Bertrand', 'Lina', 'etudiant17@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '18 rue des Etudiants', '69008', 'Caluire-et-Cuire', 'France', '06 12 34 56 18', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=18', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (19, 'Roux', 'Ethan', 'etudiant18@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '19 rue des Etudiants', '69009', 'Oullins', 'France', '06 12 34 56 19', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=19', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (20, 'Vincent', 'Zoe', 'etudiant19@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '20 rue des Etudiants', '69000', 'Lyon', 'France', '06 12 34 56 20', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=20', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (21, 'Fournier', 'Sacha', 'etudiant20@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '21 rue des Etudiants', '69001', 'Villeurbanne', 'France', '06 12 34 56 21', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=21', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (22, 'Morel', 'Alice', 'etudiant21@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '22 rue des Etudiants', '69002', 'Bron', 'France', '06 12 34 56 22', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=22', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (23, 'Girard', 'Mael', 'etudiant22@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '23 rue des Etudiants', '69003', 'Caluire-et-Cuire', 'France', '06 12 34 56 23', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=23', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (24, 'Andre', 'Nina', 'etudiant23@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '24 rue des Etudiants', '69004', 'Oullins', 'France', '06 12 34 56 24', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=24', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (25, 'Lefevre', 'Raphael', 'etudiant24@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '25 rue des Etudiants', '69005', 'Lyon', 'France', '06 12 34 56 25', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=25', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (26, 'Mercier', 'Mila', 'etudiant25@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '26 rue des Etudiants', '69006', 'Villeurbanne', 'France', '06 12 34 56 26', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=26', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (27, 'Dupont', 'Theo', 'etudiant26@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '27 rue des Etudiants', '69007', 'Bron', 'France', '06 12 34 56 27', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=27', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (28, 'Lambert', 'Louise', 'etudiant27@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '28 rue des Etudiants', '69008', 'Caluire-et-Cuire', 'France', '06 12 34 56 28', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=28', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (29, 'Bonnet', 'Yanis', 'etudiant28@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '29 rue des Etudiants', '69009', 'Oullins', 'France', '06 12 34 56 29', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=29', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0),
    (30, 'Francois', 'Eva', 'etudiant29@uniflow.test', '$2y$10$ZThwdpwCQOU8qHUEmS/6s.WuwiMpqAu/bscQfCdfCCONNOqlbXF4C', '30 rue des Etudiants', '69000', 'Lyon', 'France', '06 12 34 56 30', 0, NULL, 'student', 'Etudiant a UniFlow, disponible pour partager ses competences sur le campus.', 'https://i.pravatar.cc/240?img=30', 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=80', 'active', 0);

INSERT INTO Services (Id_services, title, price, location, status, description, unit, Id_categories, Id_users) VALUES
    (1, 'Cours particuliers en mathematiques', 25.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 9),
    (2, 'Cours particuliers en physique', 38.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 16),
    (3, 'Cours particuliers en developpement web', 51.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 23),
    (4, 'Cours particuliers en bureautique', 64.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 30),
    (5, 'Cours particuliers en photographie', 77.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 3, 7),
    (6, 'Cours particuliers en anglais', 90.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 4, 14),
    (7, 'Cours particuliers en yoga', 24.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 5, 21),
    (8, 'Cours particuliers en cuisine etudiante', 37.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 6, 28),
    (9, 'Cours particuliers en organisation de soirees', 50.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 7, 5),
    (10, 'Cours particuliers en preparation physique', 63.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 8, 12),
    (11, 'Coaching autour de mathematiques', 76.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 19),
    (12, 'Coaching autour de physique', 89.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 1, 26),
    (13, 'Coaching autour de developpement web', 23.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 3),
    (14, 'Coaching autour de bureautique', 36.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 2, 10),
    (15, 'Coaching autour de photographie', 49.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 3, 17),
    (16, 'Coaching autour de anglais', 62.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 4, 24),
    (17, 'Coaching autour de yoga', 75.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 5, 1),
    (18, 'Coaching autour de cuisine etudiante', 88.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 6, 8),
    (19, 'Coaching autour de organisation de soirees', 22.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 7, 15),
    (20, 'Coaching autour de preparation physique', 35.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 8, 22),
    (21, 'Initiation pratique a mathematiques', 48.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 1, 29),
    (22, 'Initiation pratique a physique', 61.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 6),
    (23, 'Initiation pratique a developpement web', 74.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 2, 13),
    (24, 'Initiation pratique a bureautique', 87.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 20),
    (25, 'Initiation pratique a photographie', 21.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 3, 27),
    (26, 'Initiation pratique a anglais', 34.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 4, 4),
    (27, 'Initiation pratique a yoga', 47.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 5, 11),
    (28, 'Initiation pratique a cuisine etudiante', 60.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 6, 18),
    (29, 'Initiation pratique a organisation de soirees', 73.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 7, 25),
    (30, 'Initiation pratique a preparation physique', 86.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 8, 2),
    (31, 'Aide personnalisee en mathematiques', 20.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 9),
    (32, 'Aide personnalisee en physique', 33.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 16),
    (33, 'Aide personnalisee en developpement web', 46.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 23),
    (34, 'Aide personnalisee en bureautique', 59.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 30),
    (35, 'Aide personnalisee en photographie', 72.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 3, 7),
    (36, 'Aide personnalisee en anglais', 85.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 4, 14),
    (37, 'Aide personnalisee en yoga', 19.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 5, 21),
    (38, 'Aide personnalisee en cuisine etudiante', 32.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 6, 28),
    (39, 'Aide personnalisee en organisation de soirees', 45.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 7, 5),
    (40, 'Aide personnalisee en preparation physique', 58.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 8, 12),
    (41, 'Atelier pratique : mathematiques', 71.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 19),
    (42, 'Atelier pratique : physique', 84.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 1, 26),
    (43, 'Atelier pratique : developpement web', 18.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 3),
    (44, 'Atelier pratique : bureautique', 31.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 2, 10),
    (45, 'Atelier pratique : photographie', 44.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 3, 17),
    (46, 'Atelier pratique : anglais', 57.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 4, 24),
    (47, 'Atelier pratique : yoga', 70.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 5, 1),
    (48, 'Atelier pratique : cuisine etudiante', 83.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 6, 8),
    (49, 'Atelier pratique : organisation de soirees', 17.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 7, 15),
    (50, 'Atelier pratique : preparation physique', 30.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 8, 22),
    (51, 'Accompagnement en mathematiques', 43.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 1, 29),
    (52, 'Accompagnement en physique', 56.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 6),
    (53, 'Accompagnement en developpement web', 69.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 2, 13),
    (54, 'Accompagnement en bureautique', 82.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 20),
    (55, 'Accompagnement en photographie', 16.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 3, 27),
    (56, 'Accompagnement en anglais', 29.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 4, 4),
    (57, 'Accompagnement en yoga', 42.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 5, 11),
    (58, 'Accompagnement en cuisine etudiante', 55.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 6, 18),
    (59, 'Accompagnement en organisation de soirees', 68.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 7, 25),
    (60, 'Accompagnement en preparation physique', 81.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 8, 2),
    (61, 'Perfectionnement en mathematiques', 15.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 9),
    (62, 'Perfectionnement en physique', 28.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 16),
    (63, 'Perfectionnement en developpement web', 41.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 23),
    (64, 'Perfectionnement en bureautique', 54.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 30),
    (65, 'Perfectionnement en photographie', 67.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 3, 7),
    (66, 'Perfectionnement en anglais', 80.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 4, 14),
    (67, 'Perfectionnement en yoga', 14.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 5, 21),
    (68, 'Perfectionnement en cuisine etudiante', 27.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 6, 28),
    (69, 'Perfectionnement en organisation de soirees', 40.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 7, 5),
    (70, 'Perfectionnement en preparation physique', 53.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 8, 12),
    (71, 'Conseils et accompagnement en mathematiques', 66.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 19),
    (72, 'Conseils et accompagnement en physique', 79.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 1, 26),
    (73, 'Conseils et accompagnement en developpement web', 13.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 3),
    (74, 'Conseils et accompagnement en bureautique', 26.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 2, 10),
    (75, 'Conseils et accompagnement en photographie', 39.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 3, 17),
    (76, 'Conseils et accompagnement en anglais', 52.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 4, 24),
    (77, 'Conseils et accompagnement en yoga', 65.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 5, 1),
    (78, 'Conseils et accompagnement en cuisine etudiante', 78.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 6, 8),
    (79, 'Conseils et accompagnement en organisation de soirees', 12.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 7, 15),
    (80, 'Conseils et accompagnement en preparation physique', 25.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 8, 22),
    (81, 'Seance decouverte : mathematiques', 38.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 1, 29),
    (82, 'Seance decouverte : physique', 51.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 6),
    (83, 'Seance decouverte : developpement web', 64.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 2, 13),
    (84, 'Seance decouverte : bureautique', 77.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 20),
    (85, 'Seance decouverte : photographie', 90.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 3, 27),
    (86, 'Seance decouverte : anglais', 24.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 4, 4),
    (87, 'Seance decouverte : yoga', 37.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 5, 11),
    (88, 'Seance decouverte : cuisine etudiante', 50.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 6, 18),
    (89, 'Seance decouverte : organisation de soirees', 63.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 7, 25),
    (90, 'Seance decouverte : preparation physique', 76.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 8, 2),
    (91, 'Formation de base en mathematiques', 89.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de mathematiques, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 1, 9),
    (92, 'Formation de base en physique', 23.00, 'Lyon 7e', 'active', 'Seance personnalisee de physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 1, 16),
    (93, 'Formation de base en developpement web', 36.00, 'Lyon 3e', 'active', 'Seance personnalisee de developpement web, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 2, 23),
    (94, 'Formation de base en bureautique', 49.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de bureautique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 2, 30),
    (95, 'Formation de base en photographie', 62.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de photographie, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 3, 7),
    (96, 'Formation de base en anglais', 75.00, 'Campus Berges du Rhone, Lyon', 'active', 'Seance personnalisee de anglais, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 4, 14),
    (97, 'Formation de base en yoga', 88.00, 'Lyon 7e', 'active', 'Seance personnalisee de yoga, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 5, 21),
    (98, 'Formation de base en cuisine etudiante', 22.00, 'Lyon 3e', 'active', 'Seance personnalisee de cuisine etudiante, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'le cours', 6, 28),
    (99, 'Formation de base en organisation de soirees', 35.00, 'Campus Porte des Alpes, Bron', 'active', 'Seance personnalisee de organisation de soirees, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'la seance', 7, 5),
    (100, 'Formation de base en preparation physique', 48.00, 'Campus de la Doua, Villeurbanne', 'active', 'Seance personnalisee de preparation physique, adaptee aux debutants et aux etudiants. Le prestataire et le participant conviennent ensemble du creneau et du lieu.', 'l''heure', 8, 12);

INSERT INTO Media (name_media, file_path, file_size, Id_services) VALUES
    ('Illustration service 001', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 1),
    ('Illustration service 002', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 2),
    ('Illustration service 003', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 3),
    ('Illustration service 004', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 4),
    ('Illustration service 005', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 5),
    ('Illustration service 006', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 6),
    ('Illustration service 007', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 7),
    ('Illustration service 008', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 8),
    ('Illustration service 009', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 9),
    ('Illustration service 010', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 10),
    ('Illustration service 011', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 11),
    ('Illustration service 012', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 12),
    ('Illustration service 013', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 13),
    ('Illustration service 014', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 14),
    ('Illustration service 015', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 15),
    ('Illustration service 016', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 16),
    ('Illustration service 017', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 17),
    ('Illustration service 018', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 18),
    ('Illustration service 019', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 19),
    ('Illustration service 020', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 20),
    ('Illustration service 021', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 21),
    ('Illustration service 022', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 22),
    ('Illustration service 023', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 23),
    ('Illustration service 024', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 24),
    ('Illustration service 025', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 25),
    ('Illustration service 026', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 26),
    ('Illustration service 027', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 27),
    ('Illustration service 028', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 28),
    ('Illustration service 029', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 29),
    ('Illustration service 030', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 30),
    ('Illustration service 031', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 31),
    ('Illustration service 032', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 32),
    ('Illustration service 033', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 33),
    ('Illustration service 034', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 34),
    ('Illustration service 035', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 35),
    ('Illustration service 036', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 36),
    ('Illustration service 037', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 37),
    ('Illustration service 038', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 38),
    ('Illustration service 039', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 39),
    ('Illustration service 040', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 40),
    ('Illustration service 041', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 41),
    ('Illustration service 042', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 42),
    ('Illustration service 043', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 43),
    ('Illustration service 044', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 44),
    ('Illustration service 045', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 45),
    ('Illustration service 046', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 46),
    ('Illustration service 047', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 47),
    ('Illustration service 048', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 48),
    ('Illustration service 049', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 49),
    ('Illustration service 050', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 50),
    ('Illustration service 051', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 51),
    ('Illustration service 052', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 52),
    ('Illustration service 053', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 53),
    ('Illustration service 054', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 54),
    ('Illustration service 055', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 55),
    ('Illustration service 056', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 56),
    ('Illustration service 057', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 57),
    ('Illustration service 058', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 58),
    ('Illustration service 059', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 59),
    ('Illustration service 060', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 60),
    ('Illustration service 061', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 61),
    ('Illustration service 062', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 62),
    ('Illustration service 063', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 63),
    ('Illustration service 064', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 64),
    ('Illustration service 065', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 65),
    ('Illustration service 066', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 66),
    ('Illustration service 067', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 67),
    ('Illustration service 068', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 68),
    ('Illustration service 069', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 69),
    ('Illustration service 070', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 70),
    ('Illustration service 071', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 71),
    ('Illustration service 072', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 72),
    ('Illustration service 073', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 73),
    ('Illustration service 074', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 74),
    ('Illustration service 075', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 75),
    ('Illustration service 076', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 76),
    ('Illustration service 077', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 77),
    ('Illustration service 078', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 78),
    ('Illustration service 079', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 79),
    ('Illustration service 080', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 80),
    ('Illustration service 081', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 81),
    ('Illustration service 082', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 82),
    ('Illustration service 083', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 83),
    ('Illustration service 084', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 84),
    ('Illustration service 085', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 85),
    ('Illustration service 086', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 86),
    ('Illustration service 087', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 87),
    ('Illustration service 088', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 88),
    ('Illustration service 089', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 89),
    ('Illustration service 090', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 90),
    ('Illustration service 091', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=80', 0, 91),
    ('Illustration service 092', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1200&q=80', 0, 92),
    ('Illustration service 093', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80', 0, 93),
    ('Illustration service 094', 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?auto=format&fit=crop&w=1200&q=80', 0, 94),
    ('Illustration service 095', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1200&q=80', 0, 95),
    ('Illustration service 096', 'https://images.unsplash.com/photo-1522202176988-66273c2fd55f?auto=format&fit=crop&w=1200&q=80', 0, 96),
    ('Illustration service 097', 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=1200&q=80', 0, 97),
    ('Illustration service 098', 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1200&q=80', 0, 98),
    ('Illustration service 099', 'https://images.unsplash.com/photo-1511795409834-ef04bbd61622?auto=format&fit=crop&w=1200&q=80', 0, 99),
    ('Illustration service 100', 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?auto=format&fit=crop&w=1200&q=80', 0, 100);

INSERT INTO Events (Id_events, title, description, location, address, postal_code, city, country, starts_at, ends_at, max_participants, status, published_until, Id_users) VALUES
    (1, 'Accueil des nouveaux etudiantes', 'Rejoins le campus pour accueil des nouveaux etudiantes. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 7e', '11 avenue du Campus', '69001', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 5 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 5 DAY), INTERVAL 3 HOUR), 32, 'published', NULL, 6),
    (2, 'Hackathon campus responsable', 'Rejoins le campus pour hackathon campus responsable. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 3e', '12 avenue du Campus', '69002', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 7 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 7 DAY), INTERVAL 3 HOUR), 39, 'published', NULL, 9),
    (3, 'Soiree jeux de societe', 'Rejoins le campus pour soiree jeux de societe. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Porte des Alpes, Bron', '13 avenue du Campus', '69003', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 9 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 9 DAY), INTERVAL 3 HOUR), 46, 'published', NULL, 12),
    (4, 'Echange linguistique anglais-francais', 'Rejoins le campus pour echange linguistique anglais-francais. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus de la Doua, Villeurbanne', '14 avenue du Campus', '69004', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 11 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 11 DAY), INTERVAL 3 HOUR), 53, 'published', NULL, 15),
    (5, 'Atelier CV et portfolio', 'Rejoins le campus pour atelier cv et portfolio. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Berges du Rhone, Lyon', '15 avenue du Campus', '69005', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 13 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 13 DAY), INTERVAL 3 HOUR), 60, 'published', NULL, 18),
    (6, 'Course solidaire du campus', 'Rejoins le campus pour course solidaire du campus. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 7e', '16 avenue du Campus', '69006', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 15 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 15 DAY), INTERVAL 3 HOUR), 67, 'published', NULL, 21),
    (7, 'Decouverte de la photographie', 'Rejoins le campus pour decouverte de la photographie. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 3e', '17 avenue du Campus', '69007', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 17 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 17 DAY), INTERVAL 3 HOUR), 74, 'published', NULL, 24),
    (8, 'Yoga en plein air', 'Rejoins le campus pour yoga en plein air. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Porte des Alpes, Bron', '18 avenue du Campus', '69008', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 19 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 19 DAY), INTERVAL 3 HOUR), 81, 'published', NULL, 27),
    (9, 'Repair cafe velo', 'Rejoins le campus pour repair cafe velo. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus de la Doua, Villeurbanne', '19 avenue du Campus', '69009', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 21 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 21 DAY), INTERVAL 3 HOUR), 88, 'published', NULL, 30),
    (10, 'Cuisine etudiante petit budget', 'Rejoins le campus pour cuisine etudiante petit budget. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Berges du Rhone, Lyon', '20 avenue du Campus', '69000', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 23 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 23 DAY), INTERVAL 3 HOUR), 95, 'published', NULL, 3),
    (11, 'Initiation au developpement web', 'Rejoins le campus pour initiation au developpement web. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 7e', '21 avenue du Campus', '69001', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 25 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 25 DAY), INTERVAL 3 HOUR), 26, 'published', NULL, 6),
    (12, 'Club de conversation anglaise', 'Rejoins le campus pour club de conversation anglaise. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 3e', '22 avenue du Campus', '69002', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 27 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 27 DAY), INTERVAL 3 HOUR), 33, 'published', NULL, 9),
    (13, 'Tournoi de badminton', 'Rejoins le campus pour tournoi de badminton. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Porte des Alpes, Bron', '23 avenue du Campus', '69003', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 29 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 29 DAY), INTERVAL 3 HOUR), 40, 'published', NULL, 12),
    (14, 'Atelier anti-stress avant les examens', 'Rejoins le campus pour atelier anti-stress avant les examens. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus de la Doua, Villeurbanne', '24 avenue du Campus', '69004', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 31 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 31 DAY), INTERVAL 3 HOUR), 47, 'published', NULL, 15),
    (15, 'Conference projets etudiants', 'Rejoins le campus pour conference projets etudiants. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Berges du Rhone, Lyon', '25 avenue du Campus', '69005', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 33 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 33 DAY), INTERVAL 3 HOUR), 54, 'published', NULL, 18),
    (16, 'Aide aux revisions de mathematiques', 'Rejoins le campus pour aide aux revisions de mathematiques. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 7e', '26 avenue du Campus', '69006', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 35 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 35 DAY), INTERVAL 3 HOUR), 61, 'published', NULL, 21),
    (17, 'Marche etudiante dans Lyon', 'Rejoins le campus pour marche etudiante dans lyon. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 3e', '27 avenue du Campus', '69007', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 37 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 37 DAY), INTERVAL 3 HOUR), 68, 'published', NULL, 24),
    (18, 'Atelier affiche et identite visuelle', 'Rejoins le campus pour atelier affiche et identite visuelle. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Porte des Alpes, Bron', '28 avenue du Campus', '69008', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 39 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 39 DAY), INTERVAL 3 HOUR), 75, 'published', NULL, 27),
    (19, 'Bourse aux livres et fournitures', 'Rejoins le campus pour bourse aux livres et fournitures. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus de la Doua, Villeurbanne', '29 avenue du Campus', '69009', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 41 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 41 DAY), INTERVAL 3 HOUR), 82, 'published', NULL, 30),
    (20, 'Soiree de bienvenue internationale', 'Rejoins le campus pour soiree de bienvenue internationale. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Berges du Rhone, Lyon', '30 avenue du Campus', '69000', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 43 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 43 DAY), INTERVAL 3 HOUR), 89, 'published', NULL, 3),
    (21, 'Session de soutien en physique', 'Rejoins le campus pour session de soutien en physique. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 7e', '31 avenue du Campus', '69001', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 45 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 45 DAY), INTERVAL 3 HOUR), 96, 'published', NULL, 6),
    (22, 'Decouverte de la meditation', 'Rejoins le campus pour decouverte de la meditation. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 3e', '32 avenue du Campus', '69002', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 47 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 47 DAY), INTERVAL 3 HOUR), 27, 'published', NULL, 9),
    (23, 'Initiation aux outils bureautiques', 'Rejoins le campus pour initiation aux outils bureautiques. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Porte des Alpes, Bron', '33 avenue du Campus', '69003', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 49 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 49 DAY), INTERVAL 3 HOUR), 34, 'published', NULL, 12),
    (24, 'Atelier cuisine du monde', 'Rejoins le campus pour atelier cuisine du monde. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus de la Doua, Villeurbanne', '34 avenue du Campus', '69004', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 51 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 51 DAY), INTERVAL 3 HOUR), 41, 'published', NULL, 15),
    (25, 'Forum des associations', 'Rejoins le campus pour forum des associations. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Berges du Rhone, Lyon', '35 avenue du Campus', '69005', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 53 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 53 DAY), INTERVAL 3 HOUR), 48, 'draft', NULL, 18),
    (26, 'Seance de renforcement musculaire', 'Rejoins le campus pour seance de renforcement musculaire. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 7e', '36 avenue du Campus', '69006', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 55 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 55 DAY), INTERVAL 3 HOUR), 55, 'draft', NULL, 21),
    (27, 'Echange de bons plans etudiants', 'Rejoins le campus pour echange de bons plans etudiants. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Lyon 3e', '37 avenue du Campus', '69007', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 57 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 57 DAY), INTERVAL 3 HOUR), 62, 'draft', NULL, 24),
    (28, 'Rencontre des photographes du campus', 'Rejoins le campus pour rencontre des photographes du campus. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Porte des Alpes, Bron', '38 avenue du Campus', '69008', 'Villeurbanne', 'France', DATE_ADD(NOW(), INTERVAL 59 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 59 DAY), INTERVAL 3 HOUR), 69, 'cancelled', NULL, 27),
    (29, 'Atelier anglais pour les examens', 'Rejoins le campus pour atelier anglais pour les examens. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus de la Doua, Villeurbanne', '39 avenue du Campus', '69009', 'Bron', 'France', DATE_ADD(NOW(), INTERVAL 61 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 61 DAY), INTERVAL 3 HOUR), 76, 'published', NULL, 30),
    (30, 'Journee sport et bien-etre', 'Rejoins le campus pour journee sport et bien-etre. Activite ouverte aux etudiants, inscription gratuite dans la limite des places disponibles.', 'Campus Berges du Rhone, Lyon', '40 avenue du Campus', '69000', 'Lyon', 'France', DATE_ADD(NOW(), INTERVAL 63 DAY), DATE_ADD(DATE_ADD(NOW(), INTERVAL 63 DAY), INTERVAL 3 HOUR), 83, 'published', NULL, 3);

INSERT INTO Media (name_media, file_path, file_size, Id_events) VALUES
    ('Illustration evenement 01', 'https://images.unsplash.com/photo-1545235617-9465d2a55698?auto=format&fit=crop&w=1400&q=85', 0, 1),
    ('Illustration evenement 02', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1400&q=85', 0, 2),
    ('Illustration evenement 03', 'https://images.unsplash.com/photo-1545235617-9465d2a55698?auto=format&fit=crop&w=1400&q=85', 0, 3),
    ('Illustration evenement 04', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1400&q=85', 0, 4),
    ('Illustration evenement 05', 'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?auto=format&fit=crop&w=1400&q=85', 0, 5),
    ('Illustration evenement 06', 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=1400&q=85', 0, 6),
    ('Illustration evenement 07', 'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?auto=format&fit=crop&w=1400&q=85', 0, 7),
    ('Illustration evenement 08', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1400&q=85', 0, 8),
    ('Illustration evenement 09', 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=1400&q=85', 0, 9),
    ('Illustration evenement 10', 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=1400&q=85', 0, 10),
    ('Illustration evenement 11', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1400&q=85', 0, 11),
    ('Illustration evenement 12', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1400&q=85', 0, 12),
    ('Illustration evenement 13', 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=1400&q=85', 0, 13),
    ('Illustration evenement 14', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1400&q=85', 0, 14),
    ('Illustration evenement 15', 'https://images.unsplash.com/photo-1545235617-9465d2a55698?auto=format&fit=crop&w=1400&q=85', 0, 15),
    ('Illustration evenement 16', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1400&q=85', 0, 16),
    ('Illustration evenement 17', 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=1400&q=85', 0, 17),
    ('Illustration evenement 18', 'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?auto=format&fit=crop&w=1400&q=85', 0, 18),
    ('Illustration evenement 19', 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=1400&q=85', 0, 19),
    ('Illustration evenement 20', 'https://images.unsplash.com/photo-1545235617-9465d2a55698?auto=format&fit=crop&w=1400&q=85', 0, 20),
    ('Illustration evenement 21', 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?auto=format&fit=crop&w=1400&q=85', 0, 21),
    ('Illustration evenement 22', 'https://images.unsplash.com/photo-1455390582262-044cdead277a?auto=format&fit=crop&w=1400&q=85', 0, 22),
    ('Illustration evenement 23', 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1400&q=85', 0, 23),
    ('Illustration evenement 24', 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=1400&q=85', 0, 24),
    ('Illustration evenement 25', 'https://images.unsplash.com/photo-1545235617-9465d2a55698?auto=format&fit=crop&w=1400&q=85', 0, 25),
    ('Illustration evenement 26', 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=1400&q=85', 0, 26),
    ('Illustration evenement 27', 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=1400&q=85', 0, 27),
    ('Illustration evenement 28', 'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?auto=format&fit=crop&w=1400&q=85', 0, 28),
    ('Illustration evenement 29', 'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1400&q=85', 0, 29),
    ('Illustration evenement 30', 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=1400&q=85', 0, 30);

INSERT INTO Events_participants (Id_events, Id_users, status, registered_at)
SELECT e.Id_events, MOD(e.Id_events * 5 + n.offset_value * 7, 30) + 1,
       'registered', DATE_SUB(NOW(), INTERVAL (e.Id_events + n.offset_value) DAY)
FROM Events e
CROSS JOIN (SELECT 0 AS offset_value UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5) n
WHERE e.status = 'published';

INSERT INTO Bookings (Id_bookings, scheduled_at, message, status, Id_services, Id_users)
SELECT s.Id_services,
       CASE WHEN MOD(s.Id_services, 4) = 0
            THEN DATE_SUB(NOW(), INTERVAL (MOD(s.Id_services, 60) + 1) DAY)
            ELSE DATE_ADD(NOW(), INTERVAL (MOD(s.Id_services, 21) + 1) DAY) END,
       'Demande de reservation de demonstration, a confirmer avec le prestataire.',
       CASE MOD(s.Id_services, 4) WHEN 0 THEN 'completed' WHEN 1 THEN 'confirmed' WHEN 2 THEN 'pending' ELSE 'cancelled' END,
       s.Id_services,
       CASE WHEN MOD(s.Id_services * 11 + 4, 30) + 1 = s.Id_users
            THEN MOD(s.Id_users, 30) + 1 ELSE MOD(s.Id_services * 11 + 4, 30) + 1 END
FROM Services s WHERE s.Id_services BETWEEN 1 AND 50;

INSERT INTO Reviews (rating, comment, Id_bookings, Id_users)
SELECT 3 + MOD(b.Id_bookings, 3),
       CASE MOD(b.Id_bookings, 3) WHEN 0 THEN 'Tres bonne experience, je recommande.' WHEN 1 THEN 'Explications claires et accueil sympathique.' ELSE 'Service utile et bien organise.' END,
       b.Id_bookings, b.Id_users
FROM Bookings b WHERE b.status = 'completed' ORDER BY b.Id_bookings LIMIT 12;

INSERT INTO Favorites (Id_services, Id_users)
SELECT s.Id_services,
       CASE WHEN MOD(s.Id_services * 11 + 3, 30) + 1 = s.Id_users
            THEN MOD(s.Id_users, 30) + 1 ELSE MOD(s.Id_services * 11 + 3, 30) + 1 END
FROM Services s WHERE MOD(s.Id_services, 2) = 0;

INSERT INTO Notifications (type, content, read_at, link, Id_users)
SELECT CASE MOD(u.Id_users, 3) WHEN 0 THEN 'booking' WHEN 1 THEN 'message' ELSE 'event' END,
       CONCAT('Nouvelle activite de demonstration pour ', u.first_name, '.'),
       CASE WHEN MOD(u.Id_users, 2) = 0 THEN NOW() ELSE NULL END,
       CASE MOD(u.Id_users, 3) WHEN 0 THEN 'index.php?page=profile' WHEN 1 THEN 'index.php?page=messages' ELSE 'index.php?page=campus' END,
       u.Id_users FROM Users u WHERE u.Id_users BETWEEN 1 AND 24;

INSERT INTO Campus_posts (content, created_at, Id_users)
SELECT CONCAT('Publication de demonstration no ', u.Id_users, ' : partage de bons plans et entraide sur le campus.'),
       DATE_SUB(NOW(), INTERVAL u.Id_users DAY), u.Id_users
FROM Users u WHERE u.Id_users BETWEEN 1 AND 15;

INSERT INTO Conversations (Id_conversations) VALUES
    (1),
    (2),
    (3),
    (4),
    (5),
    (6),
    (7),
    (8),
    (9),
    (10);

INSERT INTO lier (Id_users, Id_conversations) VALUES
    (1, 1),
    (2, 1),
    (3, 2),
    (4, 2),
    (5, 3),
    (6, 3),
    (7, 4),
    (8, 4),
    (9, 5),
    (10, 5),
    (11, 6),
    (12, 6),
    (13, 7),
    (14, 7),
    (15, 8),
    (16, 8),
    (17, 9),
    (18, 9),
    (19, 10),
    (20, 10);

INSERT INTO Messages (Id_messages, content, read_at, delivered_at, created_at, Id_users, Id_conversations) VALUES
    (1, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 1, 1),
    (2, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 2, 1),
    (3, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 1, 1),
    (4, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 2, 1),
    (5, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 3, 2),
    (6, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 4, 2),
    (7, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 3, 2),
    (8, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 4, 2),
    (9, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 5, 3),
    (10, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 6, 3),
    (11, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 5, 3),
    (12, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 6, 3),
    (13, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 7, 4),
    (14, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 8, 4),
    (15, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 7, 4),
    (16, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 8, 4),
    (17, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 9, 5),
    (18, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 10, 5),
    (19, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 9, 5),
    (20, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 10, 5),
    (21, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 11, 6),
    (22, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 12, 6),
    (23, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 11, 6),
    (24, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 12, 6),
    (25, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 13, 7),
    (26, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 14, 7),
    (27, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 13, 7),
    (28, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 14, 7),
    (29, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 15, 8),
    (30, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 16, 8),
    (31, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 15, 8),
    (32, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 16, 8),
    (33, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 17, 9),
    (34, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 18, 9),
    (35, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 17, 9),
    (36, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 18, 9),
    (37, 'Bonjour, ton annonce est-elle toujours disponible ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 8 HOUR), 19, 10),
    (38, 'Oui, avec plaisir. Quel horaire te conviendrait ?', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 6 HOUR), 20, 10),
    (39, 'Je suis disponible cette semaine apres les cours.', DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR), 19, 10),
    (40, 'Parfait, je te confirme le rendez-vous. A bientot !', NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 20, 10);
COMMIT;
