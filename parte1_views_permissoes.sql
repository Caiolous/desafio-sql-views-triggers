-- =====================================================================
-- PARTE 1 — PERSONALIZANDO ACESSOS COM VIEWS (CENÁRIO COMPANY)
-- ---------------------------------------------------------------------
-- Views ficam armazenadas no banco como "tabelas virtuais", o que
-- permite conceder permissões de acesso view a view — expondo a cada
-- perfil de usuário somente o que ele precisa enxergar, sem dar
-- acesso às tabelas base.
-- =====================================================================

USE company;

-- =====================================================================
-- 1) Número de empregados por departamento e localidade
-- =====================================================================
CREATE OR REPLACE VIEW vw_empregados_por_depto_local AS
SELECT d.Dname      AS Departamento,
       dl.Dlocation AS Localidade,
       COUNT(e.Ssn) AS Total_Empregados
  FROM departament d
  JOIN dept_locations dl ON dl.Dnumber = d.Dnumber
  LEFT JOIN employee e   ON e.Dno      = d.Dnumber
 GROUP BY d.Dnumber, d.Dname, dl.Dlocation;

-- =====================================================================
-- 2) Lista de departamentos e seus gerentes
-- =====================================================================
CREATE OR REPLACE VIEW vw_departamentos_gerentes AS
SELECT d.Dname AS Departamento,
       CONCAT(e.Fname, ' ', e.Lname) AS Gerente,
       d.Mgr_start_date AS Inicio_Gerencia
  FROM departament d
  JOIN employee e ON e.Ssn = d.Mgr_ssn;

-- =====================================================================
-- 3) Projetos com maior número de empregados (ordenação DESC)
-- =====================================================================
CREATE OR REPLACE VIEW vw_projetos_maior_num_empregados AS
SELECT p.Pname AS Projeto,
       COUNT(w.Essn) AS Total_Empregados
  FROM project p
  LEFT JOIN works_on w ON w.Pno = p.Pnumber
 GROUP BY p.Pnumber, p.Pname
 ORDER BY Total_Empregados DESC;

-- =====================================================================
-- 4) Lista de projetos, departamentos e gerentes
-- =====================================================================
CREATE OR REPLACE VIEW vw_projetos_deptos_gerentes AS
SELECT p.Pname AS Projeto,
       d.Dname AS Departamento,
       CONCAT(e.Fname, ' ', e.Lname) AS Gerente
  FROM project p
  JOIN departament d ON d.Dnumber = p.Dnum
  JOIN employee e    ON e.Ssn     = d.Mgr_ssn;

-- =====================================================================
-- 5) Quais empregados possuem dependentes e se são gerentes
-- =====================================================================
CREATE OR REPLACE VIEW vw_empregados_dependentes_gerencia AS
SELECT CONCAT(e.Fname, ' ', e.Lname) AS Empregado,
       COUNT(dep.Dependent_name)     AS Total_Dependentes,
       CASE WHEN d.Mgr_ssn IS NOT NULL THEN 'Sim' ELSE 'Nao' END AS Eh_Gerente
  FROM employee e
  JOIN dependent dep     ON dep.Essn   = e.Ssn        -- só quem TEM dependente
  LEFT JOIN departament d ON d.Mgr_ssn = e.Ssn        -- é gerente de algum depto?
 GROUP BY e.Ssn, e.Fname, e.Lname, d.Mgr_ssn;

-- =====================================================================
-- PERMISSÕES DE ACESSO POR TIPO DE USUÁRIO
-- ---------------------------------------------------------------------
-- Perfil GERENTE: acessa informações de empregados E departamentos.
-- Perfil EMPLOYEE: NÃO acessa informações de departamentos/gerentes —
--   recebe apenas a view de projetos (sem coluna de gerente/depto? a
--   view 3 expõe somente projeto e contagem, então é segura) e a de
--   dependentes SEM a dimensão gerencial não é possível; por isso o
--   employee recebe somente a view 3.
-- =====================================================================

-- ---------- Criação dos usuários ----------
CREATE USER IF NOT EXISTS 'gerente'@'localhost'  IDENTIFIED BY 'Gerente#2026';
CREATE USER IF NOT EXISTS 'employee'@'localhost' IDENTIFIED BY 'Employee#2026';

-- ---------- Permissões do GERENTE ----------
-- Acesso a todas as views (empregados + departamentos + gerência)
GRANT SELECT ON company.vw_empregados_por_depto_local      TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_departamentos_gerentes          TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_projetos_maior_num_empregados   TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_projetos_deptos_gerentes        TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_empregados_dependentes_gerencia TO 'gerente'@'localhost';

-- ---------- Permissões do EMPLOYEE ----------
-- Apenas a view de projetos por nº de empregados: ela não expõe
-- nenhuma informação de departamento nem de gerentes.
GRANT SELECT ON company.vw_projetos_maior_num_empregados   TO 'employee'@'localhost';

-- Aplica as permissões
FLUSH PRIVILEGES;

-- ---------- Conferência (opcional) ----------
-- SHOW GRANTS FOR 'gerente'@'localhost';
-- SHOW GRANTS FOR 'employee'@'localhost';
