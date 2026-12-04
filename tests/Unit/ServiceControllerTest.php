<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;

final class ServiceControllerTest extends TestCase
{
    public function testItTrimsAndNormalizesValidServiceFields(): void
    {
        $path = $this->createPngFixture();
        try {
            $service = service_controller_validate_create([
                'title' => '  Cours de maths  ',
                'category' => ' Cours ',
                'description' => '  Aide aux devoirs  ',
                'price' => '15.5',
                'unit' => ' heure ',
            ], $this->upload($path, 'cours.png', filesize($path)));

            self::assertSame('Cours de maths', $service['title']);
            self::assertSame('Cours', $service['category']);
            self::assertSame('Aide aux devoirs', $service['description']);
            self::assertSame(15.5, $service['price']);
            self::assertSame('heure', $service['unit']);
            self::assertSame('png', $service['images'][0]['ext']);
        } finally {
            unlink($path);
        }
    }

    public function testItRejectsMissingRequiredFieldsOrImages(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Vérifie les champs et ajoute au moins une image.');

        service_controller_validate_create([
            'title' => ' ',
            'category' => 'Cours',
            'description' => 'Description',
            'price' => '10',
            'unit' => 'heure',
        ], null);
    }

    public function testItRejectsMoreThanEightImages(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Ajoute entre 1 et 8 images.');

        service_controller_validate_create($this->validFields(), [
            'name' => array_fill(0, 9, 'photo.png'),
        ]);
    }

    public function testItRejectsANonNumericPrice(): void
    {
        $fields = $this->validFields();
        $fields['price'] = 'gratuit';

        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Vérifie les champs et ajoute au moins une image.');

        service_controller_validate_create($fields, [
            'name' => ['photo.png'],
        ]);
    }

    public function testItRejectsAnImageThatExceedsFiveMegabytes(): void
    {
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Chaque image doit peser au maximum 5 Mo.');

        service_controller_validate_create($this->validFields(), [
            'name' => ['photo.png'],
            'error' => [UPLOAD_ERR_OK],
            'size' => [5 * 1024 * 1024 + 1],
            'tmp_name' => ['unused'],
        ]);
    }

    public function testItRejectsUnsupportedMimeTypes(): void
    {
        $path = tempnam(sys_get_temp_dir(), 'uniflow-test-');
        self::assertNotFalse($path);
        file_put_contents($path, 'not an image');

        try {
            $this->expectException(RuntimeException::class);
            $this->expectExceptionMessage('Formats acceptés : JPG, PNG ou WebP.');

            service_controller_validate_create(
                $this->validFields(),
                $this->upload($path, 'photo.txt', filesize($path))
            );
        } finally {
            unlink($path);
        }
    }

    private function validFields(): array
    {
        return [
            'title' => 'Cours',
            'category' => 'Cours',
            'description' => 'Description',
            'price' => '10',
            'unit' => 'heure',
        ];
    }

    private function upload(string $path, string $name, int|false $size): array
    {
        return [
            'name' => [$name],
            'error' => [UPLOAD_ERR_OK],
            'size' => [(int) $size],
            'tmp_name' => [$path],
        ];
    }

    private function createPngFixture(): string
    {
        $path = tempnam(sys_get_temp_dir(), 'uniflow-test-');
        self::assertNotFalse($path);
        $png = base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/lWQAAAAASUVORK5CYII=',
            true
        );
        self::assertNotFalse($png);
        file_put_contents($path, $png);

        return $path;
    }
}
