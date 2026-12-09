<?php

namespace App\Controller;

use App\Entity\User;
use App\Repository\ItemRepository;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

#[Route('/api/categories')]
final class CategoryController
{
    private const PRESET_CATEGORIES = ['食品', '办公用品', '电子产品', '五金', '清洁用品', '其他'];

    public function __construct(private readonly ItemRepository $itemRepository)
    {
    }

    #[Route('', methods: ['GET'])]
    public function list(#[CurrentUser] User $user): JsonResponse
    {
        $categories = array_values(array_unique([
            ...self::PRESET_CATEGORIES,
            ...$this->itemRepository->findDistinctCategories($user),
        ]));

        return new JsonResponse(['data' => $categories]);
    }
}
