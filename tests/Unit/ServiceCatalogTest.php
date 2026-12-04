<?php

declare(strict_types=1);

use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

final class ServiceCatalogTest extends TestCase
{
    #[DataProvider('categoryNames')]
    public function testItMapsCategoryNamesToStableSlugs(string $name, string $slug): void
    {
        self::assertSame($slug, service_catalog_category_slug($name));
    }

    public static function categoryNames(): iterable
    {
        yield 'coiffure with accents' => ['Coiffure et beauté', 'coiffure'];
        yield 'cours' => ['Soutien scolaire', 'cours'];
        yield 'moving' => ['Déménagement', 'demenagement'];
        yield 'technology' => ['Informatique', 'informatique'];
        yield 'creative photography' => ['Création photo', 'photo'];
        yield 'fallback' => ['Autre activité', 'autres'];
    }
}
