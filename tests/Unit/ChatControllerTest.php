<?php

declare(strict_types=1);

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class ChatControllerTest extends TestCase
{
    public function testItTrimsAValidTextMessage(): void
    {
        self::assertSame(
            ['Salut !', []],
            chat_controller_validate_message('  Salut !  ', null)
        );
    }

    public function testItAcceptsTheMaximumMessageLength(): void
    {
        [$content, $attachments] = chat_controller_validate_message(
            str_repeat('a', 2000),
            null
        );

        self::assertSame(2000, mb_strlen($content));
        self::assertSame([], $attachments);
    }

    public function testItRejectsAnEmptyMessageWithoutAttachments(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Écris un message ou joins un fichier.');

        chat_controller_validate_message(" \n ", null);
    }

    public function testItRejectsMessagesLongerThanTheLimit(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Message trop long.');

        chat_controller_validate_message(str_repeat('a', 2001), null);
    }

    public function testItRejectsMoreThanFiveAttachments(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Maximum 5 fichiers par message.');

        chat_controller_validate_message('texte', [
            'name' => array_fill(0, 6, 'document.pdf'),
        ]);
    }

    public function testItRejectsUploadErrors(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Un fichier n’a pas pu être téléversé.');

        chat_controller_validate_message('', [
            'name' => ['x.pdf'],
            'error' => [UPLOAD_ERR_PARTIAL],
        ]);
    }

    public function testItSkipsEmptyFileSlotsAndStillRequiresContent(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Écris un message ou joins un fichier.');

        chat_controller_validate_message('', [
            'name' => [''],
            'error' => [UPLOAD_ERR_NO_FILE],
        ]);
    }
}
