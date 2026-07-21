-- =====================================================================
-- PARTE 2 — TRIGGERS PARA O CENÁRIO DE E-COMMERCE
-- ---------------------------------------------------------------------
-- Entregáveis:
--   * BEFORE DELETE  → preservar dados de contas excluídas de clientes
--   * BEFORE UPDATE  → histórico de atualização do salário base
--     (+ BEFORE INSERT para novos colaboradores, citado no enunciado)
-- =====================================================================

USE ecommerce;

-- =====================================================================
-- ESTRUTURAS DE APOIO
-- =====================================================================
CREATE TABLE IF NOT EXISTS cliente (
    idCliente INT AUTO_INCREMENT PRIMARY KEY,
    Nome      VARCHAR(100) NOT NULL,
    Email     VARCHAR(100) UNIQUE,
    DataCadastro DATE DEFAULT (CURRENT_DATE)
);

-- Tabela espelho para não perder informações de contas excluídas
CREATE TABLE IF NOT EXISTS cliente_deletado (
    idBackup     INT AUTO_INCREMENT PRIMARY KEY,
    idCliente    INT,
    Nome         VARCHAR(100),
    Email        VARCHAR(100),
    DataCadastro DATE,
    DataExclusao DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS colaborador (
    idColaborador INT AUTO_INCREMENT PRIMARY KEY,
    Nome          VARCHAR(100) NOT NULL,
    SalarioBase   DECIMAL(10,2) NOT NULL,
    DataAdmissao  DATE DEFAULT (CURRENT_DATE)
);

-- Histórico de alterações salariais
CREATE TABLE IF NOT EXISTS historico_salario (
    idHistorico   INT AUTO_INCREMENT PRIMARY KEY,
    idColaborador INT,
    SalarioAntigo DECIMAL(10,2),
    SalarioNovo   DECIMAL(10,2),
    DataAlteracao DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================================
-- TRIGGER DE REMOÇÃO — BEFORE DELETE
-- ---------------------------------------------------------------------
-- Usuários podem excluir suas contas. Antes da remoção efetiva, o
-- gatilho copia os dados do cliente (valores OLD) para a tabela de
-- backup, garantindo que nenhuma informação se perca.
-- =====================================================================
DELIMITER $$

DROP TRIGGER IF EXISTS trg_before_delete_cliente$$
CREATE TRIGGER trg_before_delete_cliente
BEFORE DELETE ON cliente
FOR EACH ROW
BEGIN
    INSERT INTO cliente_deletado (idCliente, Nome, Email, DataCadastro)
    VALUES (OLD.idCliente, OLD.Nome, OLD.Email, OLD.DataCadastro);
END$$

-- =====================================================================
-- TRIGGER DE ATUALIZAÇÃO — BEFORE UPDATE
-- ---------------------------------------------------------------------
-- Ao atualizar o salário base de um colaborador, registra o valor
-- antigo (OLD) e o novo (NEW) no histórico. Também valida que o novo
-- salário não seja negativo.
-- =====================================================================
DROP TRIGGER IF EXISTS trg_before_update_colaborador$$
CREATE TRIGGER trg_before_update_colaborador
BEFORE UPDATE ON colaborador
FOR EACH ROW
BEGIN
    -- registra no histórico apenas se o salário realmente mudou
    IF NEW.SalarioBase <> OLD.SalarioBase THEN
        INSERT INTO historico_salario (idColaborador, SalarioAntigo, SalarioNovo)
        VALUES (OLD.idColaborador, OLD.SalarioBase, NEW.SalarioBase);
    END IF;

    -- validação simples: impede salário negativo
    IF NEW.SalarioBase < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Salario base nao pode ser negativo';
    END IF;
END$$

-- =====================================================================
-- TRIGGER DE INSERÇÃO — BEFORE INSERT (novos colaboradores)
-- ---------------------------------------------------------------------
-- Garante consistência na entrada de novos colaboradores: nome sem
-- espaços sobrando e salário mínimo de admissão.
-- =====================================================================
DROP TRIGGER IF EXISTS trg_before_insert_colaborador$$
CREATE TRIGGER trg_before_insert_colaborador
BEFORE INSERT ON colaborador
FOR EACH ROW
BEGIN
    SET NEW.Nome = TRIM(NEW.Nome);
    IF NEW.SalarioBase < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Salario base nao pode ser negativo';
    END IF;
END$$

DELIMITER ;

-- =====================================================================
-- TESTES
-- =====================================================================
-- Clientes
INSERT INTO cliente (Nome, Email) VALUES ('Maria Silva', 'maria@email.com');
INSERT INTO cliente (Nome, Email) VALUES ('Joao Santos', 'joao@email.com');

-- Exclusão de conta → dispara trg_before_delete_cliente
DELETE FROM cliente WHERE Email = 'joao@email.com';
SELECT * FROM cliente_deletado;   -- João deve aparecer aqui

-- Colaboradores → dispara trg_before_insert_colaborador
INSERT INTO colaborador (Nome, SalarioBase) VALUES ('  Carlos Souza  ', 3500.00);

-- Atualização de salário → dispara trg_before_update_colaborador
UPDATE colaborador SET SalarioBase = 4200.00 WHERE Nome = 'Carlos Souza';
SELECT * FROM historico_salario;  -- deve registrar 3500 → 4200
