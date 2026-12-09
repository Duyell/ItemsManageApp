<?php

namespace App\Controller;

use App\Repository\ItemRepository;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\Routing\Attribute\Route;

#[Route('/api/categories')]
final class CategoryController
{
    private const PRESET_CATEGORIES = ['食品', '办公用品', '电子产品', '五金', '清洁用品', '其他'];

    public function __construct(private readonly ItemRepository $itemRepository)
    {
    }

    #[Route('', methods: ['GET'])]
    public function list(): JsonResponse
    {
        $categories = array_values(array_unique([
            ...self::PRESET_CATEGORIES,
            ...$this->itemRepository->findDistinctCategories(),
        ]));

        return new JsonResponse(['data' => $categories]);
    }
}
