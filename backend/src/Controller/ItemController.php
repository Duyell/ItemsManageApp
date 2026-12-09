<?php

namespace App\Controller;

use App\Entity\Item;
use App\Entity\StockRecord;
use App\Entity\User;
use App\Repository\ItemRepository;
use App\Repository\StockRecordRepository;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

#[Route('/api/items')]
final class ItemController
{
    public function __construct(
        private readonly EntityManagerInterface $entityManager,
        private readonly ItemRepository $itemRepository,
        private readonly StockRecordRepository $stockRecordRepository,
    ) {
    }

    #[Route('', methods: ['GET'])]
    public function list(Request $request, #[CurrentUser] User $user): JsonResponse
    {
        $page = max(1, $request->query->getInt('page', 1));
        $pageSize = min(100, max(1, $request->query->getInt('pageSize', 20)));
        $category = trim((string) $request->query->get('category', ''));
        $lowStock = $request->query->get('lowStock');

        $qb = $this->itemRepository->createQueryBuilder('i')
            ->andWhere('i.user = :user')
            ->setParameter('user', $user)
            ->orderBy('i.id', 'DESC');
        if ($category !== '') {
            $qb->andWhere('LOWER(i.category) LIKE LOWER(:category)')->setParameter('category', '%'.$category.'%');
        }
        if ($lowStock === '1' || $lowStock === 'true') {
            $qb->andWhere('i.currentStock < i.lowStockThreshold');
        }

        $countQb = clone $qb;
        $total = (int) $countQb->select('COUNT(i.id)')->getQuery()->getSingleScalarResult();
        $items = $qb->setFirstResult(($page - 1) * $pageSize)->setMaxResults($pageSize)->getQuery()->getResult();

        return $this->json([
            'data' => array_map(fn (Item $item) => $this->itemData($item), $items),
            'meta' => ['page' => $page, 'pageSize' => $pageSize, 'total' => $total],
        ]);
    }

    #[Route('', methods: ['POST'])]
    public function create(Request $request, #[CurrentUser] User $user): JsonResponse
    {
        $data = $this->body($request);
        $errors = $this->validateItemInput($data);
        if ($errors !== []) {
            return $this->error('请求数据校验失败。', $errors);
        }

        $item = new Item(
            trim((string) $data['name']),
            trim((string) $data['category']),
            trim((string) $data['unit']),
            $this->decimal((string) ($data['lowStockThreshold'] ?? '0')),
        );
        $item->setUser($user);
        $this->entityManager->persist($item);
        $this->entityManager->flush();

        return $this->json($this->itemData($item), Response::HTTP_CREATED);
    }

    #[Route('/{id}', requirements: ['id' => '\\d+'], methods: ['GET'])]
    public function get(int $id, #[CurrentUser] User $user): JsonResponse
    {
        $item = $this->findUserItem($id, $user);
        return $item ? $this->json($this->itemData($item)) : $this->notFound();
    }

    #[Route('/{id}', requirements: ['id' => '\\d+'], methods: ['PUT'])]
    public function update(int $id, Request $request, #[CurrentUser] User $user): JsonResponse
    {
        $item = $this->findUserItem($id, $user);
        if (!$item) {
            return $this->notFound();
        }
        $data = $this->body($request);
        $errors = $this->validateItemInput($data);
        if ($errors !== []) {
            return $this->error('请求数据校验失败。', $errors);
        }

        $item->setName(trim((string) $data['name']))
            ->setCategory(trim((string) $data['category']))
            ->setUnit(trim((string) $data['unit']))
            ->setLowStockThreshold($this->decimal((string) ($data['lowStockThreshold'] ?? '0')));
        $this->entityManager->flush();

        return $this->json($this->itemData($item));
    }

    #[Route('/{id}/stock-in', requirements: ['id' => '\\d+'], methods: ['POST'])]
    public function stockIn(int $id, Request $request, #[CurrentUser] User $user): JsonResponse
    {
        return $this->changeStock($id, $request, StockRecord::TYPE_IN, $user);
    }

    #[Route('/{id}/stock-out', requirements: ['id' => '\\d+'], methods: ['POST'])]
    public function stockOut(int $id, Request $request, #[CurrentUser] User $user): JsonResponse
    {
        return $this->changeStock($id, $request, StockRecord::TYPE_OUT, $user);
    }

    #[Route('/{id}/records', requirements: ['id' => '\\d+'], methods: ['GET'])]
    public function records(int $id, #[CurrentUser] User $user): JsonResponse
    {
        $item = $this->findUserItem($id, $user);
        if (!$item) {
            return $this->notFound();
        }

        return $this->json(['data' => array_map(
            fn (StockRecord $record) => $this->recordData($record),
            $this->stockRecordRepository->findBy(['item' => $item], ['createdAt' => 'DESC']),
        )]);
    }

    private function changeStock(int $id, Request $request, string $type, User $user): JsonResponse
    {
        $item = $this->findUserItem($id, $user);
        if (!$item) {
            return $this->notFound();
        }
        $data = $this->body($request);
        $quantity = isset($data['quantity']) ? (string) $data['quantity'] : '';
        if (!$this->isPositiveDecimal($quantity)) {
            return $this->error('库存数量校验失败。', ['quantity' => '数量必须大于 0，且最多保留 3 位小数。']);
        }
        $quantity = $this->decimal($quantity);
        if ($type === StockRecord::TYPE_OUT && (float) $quantity > (float) $item->getCurrentStock()) {
            return $this->error('库存不足，无法完成出库。', ['quantity' => '当前库存为 '.$item->getCurrentStock().'。']);
        }

        $this->entityManager->beginTransaction();
        try {
            $type === StockRecord::TYPE_IN ? $item->increaseStock($quantity) : $item->decreaseStock($quantity);
            $record = new StockRecord($item, $type, $quantity, isset($data['remark']) ? trim((string) $data['remark']) : null);
            $this->entityManager->persist($record);
            $this->entityManager->flush();
            $this->entityManager->commit();
        } catch (\Throwable $exception) {
            $this->entityManager->rollback();
            throw $exception;
        }

        return $this->json(['item' => $this->itemData($item), 'record' => $this->recordData($record)], Response::HTTP_CREATED);
    }

    private function body(Request $request): array
    {
        $data = json_decode($request->getContent(), true);
        return is_array($data) ? $data : [];
    }

    private function findUserItem(int $id, User $user): ?Item
    {
        return $this->itemRepository->findOneBy(['id' => $id, 'user' => $user]);
    }

    private function validateItemInput(array $data): array
    {
        $errors = [];
        foreach (['name', 'category', 'unit'] as $field) {
            if (!isset($data[$field]) || trim((string) $data[$field]) === '') {
                $errors[$field] = '此项为必填项。';
            }
        }
        if (isset($data['name']) && mb_strlen(trim((string) $data['name'])) > 100) $errors['name'] = '最多 100 个字符。';
        if (isset($data['category']) && mb_strlen(trim((string) $data['category'])) > 100) $errors['category'] = '最多 100 个字符。';
        if (isset($data['unit']) && mb_strlen(trim((string) $data['unit'])) > 32) $errors['unit'] = '最多 32 个字符。';
        $threshold = (string) ($data['lowStockThreshold'] ?? '0');
        if (!$this->isNonNegativeDecimal($threshold)) $errors['lowStockThreshold'] = '必须是非负数字，且最多保留 3 位小数。';
        return $errors;
    }

    private function isNonNegativeDecimal(string $value): bool { return (bool) preg_match('/^(?:0|[1-9]\\d*)(?:\\.\\d{1,3})?$/', $value); }
    private function isPositiveDecimal(string $value): bool { return $this->isNonNegativeDecimal($value) && (float) $value > 0; }
    private function decimal(string $value): string { return number_format((float) $value, 3, '.', ''); }

    private function itemData(Item $item): array
    {
        return ['id' => $item->getId(), 'name' => $item->getName(), 'category' => $item->getCategory(), 'unit' => $item->getUnit(), 'currentStock' => $item->getCurrentStock(), 'lowStockThreshold' => $item->getLowStockThreshold(), 'isLowStock' => $item->isLowStock(), 'createdAt' => $item->getCreatedAt()->format(DATE_ATOM), 'updatedAt' => $item->getUpdatedAt()->format(DATE_ATOM)];
    }
    private function recordData(StockRecord $record): array
    {
        return ['id' => $record->getId(), 'itemId' => $record->getItem()->getId(), 'operationType' => $record->getOperationType(), 'quantity' => $record->getQuantity(), 'remark' => $record->getRemark(), 'createdAt' => $record->getCreatedAt()->format(DATE_ATOM)];
    }
    private function json(array $data, int $status = Response::HTTP_OK): JsonResponse { return new JsonResponse($data, $status); }
    private function notFound(): JsonResponse { return $this->error('物品不存在。', [], Response::HTTP_NOT_FOUND); }
    private function error(string $message, array $errors, int $status = Response::HTTP_UNPROCESSABLE_ENTITY): JsonResponse { return $this->json(['message' => $message, 'errors' => $errors], $status); }
}
