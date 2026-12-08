<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261208103840 extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('CREATE TABLE items (id INT AUTO_INCREMENT NOT NULL, name VARCHAR(100) NOT NULL, category VARCHAR(100) NOT NULL, unit VARCHAR(32) NOT NULL, current_stock NUMERIC(18, 3) DEFAULT \'0.000\' NOT NULL, low_stock_threshold NUMERIC(18, 3) DEFAULT \'0.000\' NOT NULL, created_at DATETIME NOT NULL, updated_at DATETIME NOT NULL, INDEX idx_items_category (category), INDEX idx_items_current_stock (current_stock), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4');
        $this->addSql('CREATE TABLE stock_records (id INT AUTO_INCREMENT NOT NULL, operation_type VARCHAR(3) NOT NULL, quantity NUMERIC(18, 3) NOT NULL, remark VARCHAR(500) DEFAULT NULL, created_at DATETIME NOT NULL, item_id INT NOT NULL, INDEX idx_stock_records_item_created (item_id, created_at), INDEX IDX_853B48E5126F525E (item_id), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4');
        $this->addSql('ALTER TABLE stock_records ADD CONSTRAINT FK_853B48E5126F525E FOREIGN KEY (item_id) REFERENCES items (id) ON DELETE RESTRICT');
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE stock_records DROP FOREIGN KEY FK_853B48E5126F525E');
        $this->addSql('DROP TABLE items');
        $this->addSql('DROP TABLE stock_records');
    }
}
