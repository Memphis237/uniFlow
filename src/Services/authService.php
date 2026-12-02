<?php

declare(strict_types=1);

require_once __DIR__ . '/../database/db.php';
require_once __DIR__ . '/../Models/authModel.php';
require_once __DIR__ . '/emailVerificationService.php';

function auth_csrf_token(): string
{
    if (session_status() !== PHP_SESSION_ACTIVE) {
        session_set_cookie_params([
            'httponly' => true,
            'secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
            'samesite' => 'Lax',
        ]);
        session_start();
    }

    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }

    return $_SESSION['csrf_token'];
}

function auth_require_csrf_token(): void
{
    $expected = auth_csrf_token();
    $provided = (string) (
        $_SERVER['HTTP_X_CSRF_TOKEN'] ?? $_POST['csrf_token'] ?? ''
    );

    if ($provided === '' || !hash_equals($expected, $provided)) {
        http_response_code(403);
        throw new RuntimeException(
            'Jeton de sécurité invalide. Recharge la page et réessaie.'
        );
    }
}

function auth_jwt_secret(): string
{
    $secret = app_env('JWT_SECRET');
    if (
        $secret === null
        || strlen($secret) < 32
        || str_contains($secret, 'remplacer_par_une_cle_')
    ) {
        throw new RuntimeException(
            'JWT_SECRET doit être défini dans le fichier .env avec au moins 32 caractères.'
        );
    }

    return $secret;
}

function auth_base64url_encode(string $value): string
{
    return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
}

function auth_create_token(array $user): string
{
    $now = time();
    $versionQuery = db()->prepare(
        'SELECT auth_token_version FROM Users WHERE Id_users = :id LIMIT 1'
    );
    $versionQuery->execute(['id' => (int) $user['Id_users']]);
    $tokenVersion = (int) $versionQuery->fetchColumn();
    $header = auth_base64url_encode(json_encode([
        'typ' => 'JWT',
        'alg' => 'HS256',
    ], JSON_THROW_ON_ERROR));
    $payload = auth_base64url_encode(json_encode([
        'sub' => (int) $user['Id_users'],
        'name' => $user['name'],
        'email' => $user['email'],
        'role' => $user['role'] ?? 'student',
        'ver' => $tokenVersion,
        'jti' => bin2hex(random_bytes(16)),
        'iat' => $now,
        'exp' => $now + 3600,
    ], JSON_THROW_ON_ERROR));
    $signature = auth_base64url_encode(hash_hmac(
        'sha256',
        $header . '.' . $payload,
        auth_jwt_secret(),
        true
    ));

    return $header . '.' . $payload . '.' . $signature;
}

function auth_decode_token(string $token): ?array
{
    $parts = explode('.', $token);
    if (count($parts) !== 3) {
        return null;
    }

    [$header, $payload, $signature] = $parts;
    try {
        $headerData = json_decode(
            base64_decode(strtr($header, '-_', '+/')),
            true,
            512,
            JSON_THROW_ON_ERROR
        );
        $claims = json_decode(
            base64_decode(strtr($payload, '-_', '+/')),
            true,
            512,
            JSON_THROW_ON_ERROR
        );
        $expected = auth_base64url_encode(hash_hmac(
            'sha256',
            $header . '.' . $payload,
            auth_jwt_secret(),
            true
        ));

        if (
            ($headerData['alg'] ?? '') !== 'HS256'
            || !hash_equals($expected, $signature)
            || !is_array($claims)
            || (int) ($claims['exp'] ?? 0) <= time()
            || empty($claims['sub'])
        ) {
            return null;
        }

        return $claims;
    } catch (Throwable $exception) {
        return null;
    }
}

function auth_user_from_cookie(): ?array
{
    $token = $_COOKIE['uniflow_token'] ?? '';
    if (!is_string($token) || $token === '') {
        return null;
    }

    $claims = auth_decode_token($token);
    if ($claims === null) {
        return null;
    }
    $database = db();
    if (!empty($claims['jti'])) {
        $revoked = $database->prepare(
            'SELECT 1 FROM Revoked_auth_tokens WHERE jti = :jti LIMIT 1'
        );
        $revoked->execute(['jti' => (string) $claims['jti']]);
        if ($revoked->fetchColumn()) {
            return null;
        }
    }

    $user = auth_model_find_active_by_id($database, (int) $claims['sub']);
    if (!$user || (int) ($claims['ver'] ?? 0) !== (int) $user['auth_token_version']) {
        return null;
    }
    return $user;
}

function auth_revoke_current_token(): void
{
    $token = $_COOKIE['uniflow_token'] ?? '';
    if (!is_string($token) || $token === '') {
        return;
    }
    $claims = auth_decode_token($token);
    if ($claims === null || empty($claims['jti'])) {
        return;
    }
    $query = db()->prepare(
        'INSERT IGNORE INTO Revoked_auth_tokens (jti, expires_at) '
        . 'VALUES (:jti, :expires_at)'
    );
    $query->execute([
        'jti' => (string) $claims['jti'],
        'expires_at' => gmdate('Y-m-d H:i:s', (int) $claims['exp']),
    ]);
}

function auth_set_cookie(array $user): void
{
    setcookie('uniflow_token', auth_create_token($user), [
        'expires' => time() + 3600,
        'path' => '/',
        'secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
}

function auth_clear_cookie(): void
{
    setcookie('uniflow_token', '', [
        'expires' => time() - 3600,
        'path' => '/',
        'secure' => !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off',
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
}

function auth_client_ip(): string
{
    return substr((string) ($_SERVER['REMOTE_ADDR'] ?? 'unknown'), 0, 45);
}

function auth_login_attempt_state(string $email = ''): array
{
    $query = db()->prepare(
        'SELECT attempts, locked_until '
        . 'FROM Login_attempts WHERE email = :email AND ip_address = :ip LIMIT 1'
    );
    $query->execute([
        'email' => strtolower(trim($email)),
        'ip' => auth_client_ip(),
    ]);
    $row = $query->fetch();
    $lockedUntil = $row ? (int) $row['locked_until'] : 0;
    $attempts = $row ? (int) $row['attempts'] : 0;
    if ($lockedUntil > 0 && $lockedUntil <= time()) {
        $attempts = 0;
        $lockedUntil = 0;
    }

    return [
        'count' => $attempts,
        'locked_until' => $lockedUntil,
    ];
}

function auth_login_attempt_record(PDO $database, string $email, int $attempts, int $lockedUntil): void
{
    $query = $database->prepare(
        'INSERT INTO Login_attempts (email, ip_address, attempts, locked_until) '
        . 'VALUES (:email, :ip, :attempts, :locked_until) '
        . 'ON DUPLICATE KEY UPDATE attempts = VALUES(attempts), '
        . 'locked_until = VALUES(locked_until), updated_at = CURRENT_TIMESTAMP'
    );
    $query->execute([
        'email' => strtolower(trim($email)),
        'ip' => auth_client_ip(),
        'attempts' => $attempts,
        'locked_until' => $lockedUntil > 0 ? $lockedUntil : null,
    ]);
}

function auth_handle(
    string $action,
    string $name,
    string $email,
    string $password,
    string $firstName = ''
): array {
    if ($action !== 'login') {
        throw new RuntimeException('Action d’authentification inconnue.');
    }

    $email = strtolower(trim($email));
    if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 255) {
        throw new RuntimeException('Veuillez saisir une adresse e-mail valide.');
    }
    if ($password === '' || strlen($password) > 4096) {
        throw new RuntimeException('Veuillez saisir un mot de passe valide.');
    }

    $database = db();
    return auth_login($database, $email, $password);
}

function auth_registration_start(
    string $name,
    string $firstName,
    string $email,
    string $password
): void {
    $database = db();
    $email = strtolower(trim($email));
    $name = trim($name);
    $firstName = trim($firstName);
    if (
        !filter_var($email, FILTER_VALIDATE_EMAIL)
        || strlen($email) > 100
    ) {
        throw new RuntimeException('Veuillez saisir une adresse e-mail valide.');
    }
    if ($name === '' || strlen($name) > 255) {
        throw new RuntimeException(
            'Veuillez saisir votre nom complet (255 caractères maximum).'
        );
    }
    if (strlen($password) < 8) {
        throw new RuntimeException(
            'Votre mot de passe doit contenir au moins 8 caractères.'
        );
    }
    if ($firstName === '' || strlen($firstName) > 255) {
        throw new RuntimeException('Veuillez saisir votre prénom.');
    }
    if (auth_model_email_exists($database, $email)) {
        throw new RuntimeException(
            'Cette adresse e-mail possède déjà un compte.'
        );
    }

    signup_code_request($database, $email, function () use (
        $database,
        $email,
        $name,
        $firstName,
        $password
    ): void {
        email_verification_issue(
            $database,
            'signup',
            null,
            $email,
            [
                'name' => $name,
                'first_name' => $firstName,
                'password' => password_hash($password, PASSWORD_DEFAULT),
            ]
        );
    });
}

function auth_registration_resend(string $email): void
{
    $database = db();
    $email = strtolower(trim($email));
    $challenge = email_verification_model_find(
        $database,
        'signup',
        null,
        $email
    );
    if (!$challenge) {
        throw new RuntimeException(
            'Aucune inscription en attente. Recommence le formulaire.'
        );
    }

    signup_code_request($database, $email, function () use (
        $database,
        $email,
        $challenge
    ): void {
        email_verification_issue(
            $database,
            'signup',
            null,
            $email,
            [
                'name' => $challenge['pending_name'],
                'first_name' => $challenge['pending_first_name'],
                'password' => $challenge['pending_password'],
            ]
        );
    });
}

/** Enforce signup email-code request spacing and hourly account quota atomically. */
function signup_code_request(PDO $database, string $email, callable $sendCode): void
{
    $database->beginTransaction();
    try {
        $now = time();
        $initialize = $database->prepare(
            'INSERT IGNORE INTO Signup_code_request_limits '
            . '(email, request_count, window_started_at, last_requested_at) '
            . 'VALUES (:email, 0, :window_started_at, :last_requested_at)'
        );
        $initialize->execute([
            'email' => $email,
            'window_started_at' => gmdate('Y-m-d H:i:s', $now),
            'last_requested_at' => gmdate('Y-m-d H:i:s', $now - 60),
        ]);
        $query = $database->prepare(
            'SELECT request_count, window_started_at, last_requested_at '
            . 'FROM Signup_code_request_limits WHERE email = :email FOR UPDATE'
        );
        $query->execute(['email' => $email]);
        $row = $query->fetch();
        $count = $row ? (int) $row['request_count'] : 0;
        $windowStartedAt = $row
            ? strtotime((string) $row['window_started_at'] . ' UTC')
            : $now;
        $lastRequestedAt = $row
            ? strtotime((string) $row['last_requested_at'] . ' UTC')
            : 0;

        if ($lastRequestedAt > 0 && $now - $lastRequestedAt < 60) {
            throw new RuntimeException(
                'Attends ' . (60 - ($now - $lastRequestedAt))
                . ' seconde(s) avant de demander un nouveau code.'
            );
        }
        if ($windowStartedAt === false || $now - $windowStartedAt >= 3600) {
            $count = 0;
            $windowStartedAt = $now;
        }
        if ($count >= 5) {
            $remaining = max(1, (int) ceil((3600 - ($now - $windowStartedAt)) / 60));
            throw new RuntimeException(
                'La limite de 5 codes par heure est atteinte. Réessaie dans '
                . $remaining . ' minute(s).'
            );
        }

        // Keep the row lock until the email and replacement challenge are stored.
        $sendCode();
        $save = $database->prepare(
            'INSERT INTO Signup_code_request_limits '
            . '(email, request_count, window_started_at, last_requested_at) '
            . 'VALUES (:email, :request_count, :window_started_at, :last_requested_at) '
            . 'ON DUPLICATE KEY UPDATE request_count = VALUES(request_count), '
            . 'window_started_at = VALUES(window_started_at), '
            . 'last_requested_at = VALUES(last_requested_at)'
        );
        $save->execute([
            'email' => $email,
            'request_count' => $count + 1,
            'window_started_at' => gmdate('Y-m-d H:i:s', $windowStartedAt),
            'last_requested_at' => gmdate('Y-m-d H:i:s', $now),
        ]);
        $database->commit();
    } catch (Throwable $exception) {
        if ($database->inTransaction()) {
            $database->rollBack();
        }
        throw $exception;
    }
}

function auth_registration_verify(string $email, string $code): array
{
    $database = db();
    $email = strtolower(trim($email));
    $challenge = email_verification_consume(
        $database,
        'signup',
        null,
        $email,
        $code
    );

    if (auth_model_email_exists($database, $email)) {
        throw new RuntimeException(
            'Cette adresse e-mail possède déjà un compte.'
        );
    }

    $userId = auth_model_create_student(
        $database,
        (string) $challenge['pending_name'],
        (string) $challenge['pending_first_name'],
        $email,
        (string) $challenge['pending_password']
    );

    return [
        'Id_users' => $userId,
        'name' => $challenge['pending_name'],
        'first_name' => $challenge['pending_first_name'],
        'email' => $email,
        'role' => 'student',
    ];
}

function auth_password_reset_start(string $email): void
{
    $email = strtolower(trim($email));
    if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($email) > 100) {
        throw new RuntimeException('Veuillez saisir une adresse e-mail valide.');
    }

    $database = db();
    $user = auth_model_find_active_by_email($database, $email);
    if ($user) {
        email_verification_issue(
            $database,
            'password_reset',
            (int) $user['Id_users'],
            $email
        );
    }
}

function auth_password_reset_resend(string $email): void
{
    $email = strtolower(trim($email));
    $database = db();
    $user = auth_model_find_active_by_email($database, $email);
    if ($user) {
        email_verification_issue(
            $database,
            'password_reset',
            (int) $user['Id_users'],
            $email
        );
    }
}

function auth_password_reset_complete(
    string $email,
    string $code,
    string $password,
    string $confirmation
): void {
    if ($password !== $confirmation) {
        throw new RuntimeException('Les mots de passe ne correspondent pas.');
    }
    if (strlen($password) < 8 || strlen($password) > 4096) {
        throw new RuntimeException(
            'Votre mot de passe doit contenir au moins 8 caractères.'
        );
    }

    $database = db();
    $email = strtolower(trim($email));
    $user = auth_model_find_active_by_email($database, $email);
    if (!$user) {
        throw new RuntimeException('Code invalide ou expiré.');
    }
    email_verification_consume(
        $database,
        'password_reset',
        (int) $user['Id_users'],
        $email,
        $code
    );
    auth_model_update_password(
        $database,
        (int) $user['Id_users'],
        password_hash($password, PASSWORD_DEFAULT)
    );
}

function auth_login(PDO $database, string $email, string $password): array
{
    $attemptState = auth_login_attempt_state($email);
    if ($attemptState['locked_until'] > time()) {
        $remaining = $attemptState['locked_until'] - time();
        throw new RuntimeException(
            'Connexion temporairement bloquée. Réessayez dans '
            . ceil($remaining / 60) . ' minute(s).'
        );
    }

    $user = auth_model_find_active_by_email($database, $email);
    if (!$user || !password_verify($password, $user['password'])) {
        $attemptState['count']++;
        if ($attemptState['count'] >= 5) {
            $attemptState['locked_until'] = time() + 900;
            auth_login_attempt_record($database, $email, $attemptState['count'], $attemptState['locked_until']);
            throw new RuntimeException('locked:900');
        }

        auth_login_attempt_record($database, $email, $attemptState['count'], 0);
        if ($attemptState['count'] === 3) {
            throw new RuntimeException(
                'warning:Adresse e-mail ou mot de passe incorrect. '
                . 'Attention, il vous reste 2 essais avant le blocage temporaire '
                . 'de 15 minutes.'
            );
        }
        throw new RuntimeException('Adresse e-mail ou mot de passe incorrect.');
    }

    auth_login_attempt_record($database, $email, 0, 0);
    if (password_needs_rehash($user['password'], PASSWORD_DEFAULT)) {
        auth_model_update_password(
            $database,
            (int) $user['Id_users'],
            password_hash($password, PASSWORD_DEFAULT)
        );
    }

    unset($user['password']);

    return $user;
}
