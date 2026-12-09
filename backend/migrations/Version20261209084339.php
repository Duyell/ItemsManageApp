<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261209084339 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Assign existing items to the first existing user and enforce item ownership';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('ALTER TABLE items ADD user_id INT DEFAULT NULL');
        $this->addSql('UPDATE items SET user_id = (SELECT MIN(id) FROM users) WHERE user_id IS NULL');
        $this->addSql('ALTER TABLE items MODIFY user_id INT NOT NULL');
        $this->addSql('ALTER TABLE items ADD CONSTRAINT FK_E11EE94DA76ED395 FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE');
        $this->addSql('CREATE INDEX IDX_E11EE94DA76ED395 ON items (user_id)');
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE items DROP FOREIGN KEY FK_E11EE94DA76ED395');
        $this->addSql('DROP INDEX IDX_E11EE94DA76ED395 ON items');
        $this->addSql('ALTER TABLE items DROP user_id');
    }
}
