<?php

declare(strict_types=1);

function chat_ws_publish(array $event): array
{
    $secret = app_env('JWT_SECRET', '');
    if (strlen((string) $secret) < 32) {
        return [];
    }

    $body = json_encode($event, JSON_THROW_ON_ERROR);
    $key = hash_hmac('sha256', 'uniflow-ws-internal', (string) $secret);
    $context = stream_context_create([
        'http' => [
            'method' => 'POST',
            'timeout' => 0.35,
            'header' => "Content-Type: application/json\r\nX-UniFlow-Key: {$key}\r\n",
            'content' => $body,
            'ignore_errors' => true,
        ],
    ]);
    $response = @file_get_contents('http://127.0.0.1:8081/publish', false, $context);
    $data = is_string($response) ? json_decode($response, true) : null;

    return is_array($data) && isset($data['onlineUsers'])
        ? array_map('intval', $data['onlineUsers'])
        : [];
}

function chat_ticket(int $userId, int $conversationId): string
{
    $secret = (string) app_env('JWT_SECRET', '');
    if (strlen($secret) < 32) {
        throw new RuntimeException('JWT_SECRET invalide.');
    }

    $claims = [
        'user' => $userId,
        'conversation' => $conversationId,
        'exp' => time() + 600,
    ];
    $payload = rtrim(
        strtr(base64_encode(json_encode($claims, JSON_THROW_ON_ERROR)), '+/', '-_'),
        '='
    );

    return $payload . '.' . hash_hmac(
        'sha256',
        $payload,
        hash_hmac('sha256', 'uniflow-ws-ticket', $secret)
    );
}

function chat_latest_unread(PDO $pdo, int $userId): array
{
    $q = $pdo->prepare(
        'SELECT Id_notifications, content, link FROM notifications
         WHERE Id_users = :user AND read_at IS NULL AND type = :type
         ORDER BY Id_notifications DESC
         LIMIT 10'
    );
    $q->execute(['user' => $userId, 'type' => 'message']);

    $items = [];
    foreach ($q->fetchAll() as $r) {
        if (!preg_match('/conversation=(\d+)/', (string) $r['link'], $m)) {
            continue;
        }
        $convId = (int) $m[1];
        $senderQ = $pdo->prepare(
            'SELECT u.first_name, u.name FROM Messages m
             JOIN Users u ON u.Id_users = m.Id_users
             WHERE m.Id_conversations = :c AND m.Id_users <> :user
             ORDER BY m.Id_messages DESC LIMIT 1'
        );
        $senderQ->execute(['c' => $convId, 'user' => $userId]);
        $s = $senderQ->fetch();
        $sender = $s ? trim((string) $s['first_name'] . ' ' . (string) $s['name']) : 'Nouveau message';
        $items[] = [
            'id' => (int) $r['Id_notifications'],
            'conversation' => $convId,
            'sender' => $sender !== '' ? $sender : 'Nouveau message',
            'preview' => (string) $r['content'],
        ];
    }

    $t = $pdo->prepare(
        'SELECT COUNT(*) FROM notifications
         WHERE Id_users = :user AND read_at IS NULL AND type = :type'
    );
    $t->execute(['user' => $userId, 'type' => 'message']);

    return ['items' => $items, 'total' => (int) $t->fetchColumn()];
}