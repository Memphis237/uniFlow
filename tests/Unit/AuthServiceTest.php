<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;

final class AuthServiceTest extends TestCase
{
    protected function setUp(): void
    {
        putenv('JWT_SECRET=unit-test-secret-that-is-long-enough-123456');
    }

    public function testItDecodesAValidSignedToken(): void
    {
        $token = $this->token(['sub' => 42, 'exp' => time() + 60]);

        self::assertSame(42, auth_decode_token($token)['sub']);
    }

    public function testItRejectsATamperedToken(): void
    {
        $token = $this->token(['sub' => 42, 'exp' => time() + 60]);
        [$header, , $signature] = explode('.', $token);
        $changedPayload = auth_base64url_encode(
            json_encode(['sub' => 99, 'exp' => time() + 60], JSON_THROW_ON_ERROR)
        );

        self::assertNull(auth_decode_token($header . '.' . $changedPayload . '.' . $signature));
    }

    public function testItRejectsExpiredTokens(): void
    {
        self::assertNull(auth_decode_token(
            $this->token(['sub' => 42, 'exp' => time() - 1])
        ));
    }

    public function testItRejectsTokensWithoutSubjectOrWithUnsupportedAlgorithm(): void
    {
        self::assertNull(auth_decode_token($this->token(['exp' => time() + 60])));
        self::assertNull(auth_decode_token(
            $this->tokenWithAlgorithm('none', ['sub' => 42, 'exp' => time() + 60])
        ));
    }

    private function token(array $claims): string
    {
        $header = auth_base64url_encode(json_encode([
            'typ' => 'JWT',
            'alg' => 'HS256',
        ], JSON_THROW_ON_ERROR));
        $payload = auth_base64url_encode(json_encode($claims, JSON_THROW_ON_ERROR));
        $signature = auth_base64url_encode(hash_hmac(
            'sha256',
            $header . '.' . $payload,
            getenv('JWT_SECRET'),
            true
        ));

        return $header . '.' . $payload . '.' . $signature;
    }

    private function tokenWithAlgorithm(string $algorithm, array $claims): string
    {
        $header = auth_base64url_encode(json_encode([
            'typ' => 'JWT',
            'alg' => $algorithm,
        ], JSON_THROW_ON_ERROR));
        $payload = auth_base64url_encode(json_encode($claims, JSON_THROW_ON_ERROR));
        $signature = auth_base64url_encode(hash_hmac(
            'sha256',
            $header . '.' . $payload,
            getenv('JWT_SECRET'),
            true
        ));

        return $header . '.' . $payload . '.' . $signature;
    }
}
