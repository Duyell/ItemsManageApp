<?php

namespace App\Entity;

use App\Repository\ItemRepository;
use Doctrine\Common\Collections\ArrayCollection;
use Doctrine\Common\Collections\Collection;
use Doctrine\DBAL\Types\Types;
use Doctrine\ORM\Mapping as ORM;

#[ORM\Entity(repositoryClass: ItemRepository::class)]
#[ORM\Table(name: 'items')]
#[ORM\Index(name: 'idx_items_category', columns: ['category'])]
#[ORM\Index(name: 'idx_items_current_stock', columns: ['current_stock'])]
class Item
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\ManyToOne(inversedBy: 'items')]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private User $user;

    #[ORM\Column(length: 100)]
    private string $name;

    #[ORM\Column(length: 100)]
    private string $category;

    #[ORM\Column(length: 32)]
    private string $unit;

    #[ORM\Column(type: Types::DECIMAL, precision: 18, scale: 3, options: ['default' => '0.000'])]
    private string $currentStock = '0.000';

    #[ORM\Column(type: Types::DECIMAL, precision: 18, scale: 3, options: ['default' => '0.000'])]
    private string $lowStockThreshold = '0.000';

    #[ORM\Column]
    private \DateTimeImmutable $createdAt;

    #[ORM\Column]
    private \DateTimeImmutable $updatedAt;

    /** @var Collection<int, StockRecord> */
    #[ORM\OneToMany(mappedBy: 'item', targetEntity: StockRecord::class, orphanRemoval: true)]
    #[ORM\OrderBy(['createdAt' => 'DESC'])]
    private Collection $stockRecords;

    public function __construct(string $name, string $category, string $unit, string $lowStockThreshold)
    {
        $this->name = $name;
        $this->category = $category;
        $this->unit = $unit;
        $this->lowStockThreshold = $lowStockThreshold;
        $this->createdAt = new \DateTimeImmutable();
        $this->updatedAt = $this->createdAt;
        $this->stockRecords = new ArrayCollection();
    }

    public function getId(): ?int { return $this->id; }
    public function getUser(): User { return $this->user; }
    public function setUser(User $user): self { $this->user = $user; return $this; }
    public function getName(): string { return $this->name; }
    public function setName(string $name): self { $this->name = $name; $this->touch(); return $this; }
    public function getCategory(): string { return $this->category; }
    public function setCategory(string $category): self { $this->category = $category; $this->touch(); return $this; }
    public function getUnit(): string { return $this->unit; }
    public function setUnit(string $unit): self { $this->unit = $unit; $this->touch(); return $this; }
    public function getCurrentStock(): string { return $this->currentStock; }
    public function getLowStockThreshold(): string { return $this->lowStockThreshold; }
    public function setLowStockThreshold(string $threshold): self { $this->lowStockThreshold = $threshold; $this->touch(); return $this; }
    public function isLowStock(): bool { return (float) $this->currentStock < (float) $this->lowStockThreshold; }
    public function getCreatedAt(): \DateTimeImmutable { return $this->createdAt; }
    public function getUpdatedAt(): \DateTimeImmutable { return $this->updatedAt; }

    /** @return Collection<int, StockRecord> */
    public function getStockRecords(): Collection { return $this->stockRecords; }

    public function increaseStock(string $quantity): self
    {
        $this->currentStock = number_format((float) $this->currentStock + (float) $quantity, 3, '.', '');
        $this->touch();
        return $this;
    }

    public function decreaseStock(string $quantity): self
    {
        $this->currentStock = number_format((float) $this->currentStock - (float) $quantity, 3, '.', '');
        $this->touch();
        return $this;
    }

    private function touch(): void { $this->updatedAt = new \DateTimeImmutable(); }
}
