<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;

final class ChatServiceTest extends TestCase
{
    protected function setUp(): void
    {
        putenv('JWT_SECRET=unit-test-secret-that-is-long-enough-123456');
        unset($_SERVER['HTTP_HOST']);
        putenv('WS_PUBLIC_URL');
        putenv('WS_PUBLIC_HOST');
        putenv('WS_PORT');
    }

    public function testItCreatesAValidSignedTicketWithUniqueConversations(): void
    {
        $ticket = chat_ticket(17, 42, [42, 8, 8]);
        [$encodedPayload, $signature] = explode('.', $ticket);
        $claims = json_decode(
            base64_decode(strtr($encodedPayload, '-_', '+/')),
            true,
            512,
            JSON_THROW_ON_ERROR
        );
        $key = hash_hmac('sha256', 'uniflow-ws-ticket', getenv('JWT_SECRET'));

        self::assertSame(17, $claims['user']);
        self::assertSame(42, $claims['conversation']);
        self::assertSame([42, 8], $claims['conversations']);
        self::assertGreaterThan(time(), $claims['exp']);
        self::assertSame(
            hash_hmac('sha256', $encodedPayload, $key),
            $signature
        );
    }

    public function testItBuildsSecureWebsocketUrlFromRequestHost(): void
    {
        $_SERVER['HTTP_HOST'] = 'localhost:8000';

        self::assertSame('wss://localhost:8081', chat_websocket_url());
    }

    public function testItRejectsAnInsecureConfiguredPublicUrl(): void
    {
        putenv('WS_PUBLIC_URL=ws://example.test');

        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('WS_PUBLIC_URL must use wss://.');

        chat_websocket_url();
    }
}
