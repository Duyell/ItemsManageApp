<?php

namespace App\Repository;

use App\Entity\Item;
use App\Entity\User;
use Doctrine\Bundle\DoctrineBundle\Repository\ServiceEntityRepository;
use Doctrine\Persistence\ManagerRegistry;

class ItemRepository extends ServiceEntityRepository
{
    public function __construct(ManagerRegistry $registry)
    {
        parent::__construct($registry, Item::class);
    }

    /** @return list<string> */
    public function findDistinctCategories(User $user): array
    {
        $rows = $this->createQueryBuilder('i')
            ->select('DISTINCT i.category AS category')
            ->andWhere('i.user = :user')
            ->setParameter('user', $user)
            ->orderBy('i.category', 'ASC')
            ->getQuery()
            ->getScalarResult();

        return array_values(array_filter(array_map(
            static fn (array $row): string => trim((string) $row['category']),
            $rows,
        )));
    }
}
