<?php

namespace App\Entity;

use App\Repository\StockRecordRepository;
use Doctrine\DBAL\Types\Types;
use Doctrine\ORM\Mapping as ORM;

#[ORM\Entity(repositoryClass: StockRecordRepository::class)]
#[ORM\Table(name: 'stock_records')]
#[ORM\Index(name: 'idx_stock_records_item_created', columns: ['item_id', 'created_at'])]
class StockRecord
{
    public const TYPE_IN = 'IN';
    public const TYPE_OUT = 'OUT';

    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\ManyToOne(inversedBy: 'stockRecords')]
    #[ORM\JoinColumn(nullable: false, onDelete: 'RESTRICT')]
    private Item $item;

    #[ORM\Column(length: 3)]
    private string $operationType;

    #[ORM\Column(type: Types::DECIMAL, precision: 18, scale: 3)]
    private string $quantity;

    #[ORM\Column(length: 500, nullable: true)]
    private ?string $remark;

    #[ORM\Column]
    private \DateTimeImmutable $createdAt;

    public function __construct(Item $item, string $operationType, string $quantity, ?string $remark = null)
    {
        $this->item = $item;
        $this->operationType = $operationType;
        $this->quantity = $quantity;
        $this->remark = $remark;
        $this->createdAt = new \DateTimeImmutable();
    }

    public function getId(): ?int { return $this->id; }
    public function getItem(): Item { return $this->item; }
    public function getOperationType(): string { return $this->operationType; }
    public function getQuantity(): string { return $this->quantity; }
    public function getRemark(): ?string { return $this->remark; }
    public function getCreatedAt(): \DateTimeImmutable { return $this->createdAt; }
}
