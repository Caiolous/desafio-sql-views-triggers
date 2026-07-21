# Desafio SQL — Views, Permissões e Triggers

Projeto desenvolvido como parte do desafio de banco de dados. A Parte 1 cria **views** no cenário **company** e personaliza o acesso a elas por perfil de usuário; a Parte 2 implementa **triggers** no cenário de **e-commerce** para preservar dados de contas excluídas e auditar alterações salariais.

## Estrutura do repositório

| Arquivo | Conteúdo |
|---|---|
| `parte1_views_permissoes.sql` | 5 views do cenário company + criação de usuários e GRANTs |
| `parte2_triggers_ecommerce.sql` | Triggers BEFORE DELETE, BEFORE UPDATE e BEFORE INSERT com testes |

## Parte 1 — Views e permissões

Foram criadas as cinco views pedidas no desafio:

1. **`vw_empregados_por_depto_local`** — número de empregados por departamento e localidade (JOIN de `departament`, `dept_locations` e `employee` com agregação).
2. **`vw_departamentos_gerentes`** — departamentos e seus gerentes, ligando `departament.Mgr_ssn` a `employee.Ssn`.
3. **`vw_projetos_maior_num_empregados`** — projetos ordenados pelo total de empregados alocados (DESC), via `works_on`.
4. **`vw_projetos_deptos_gerentes`** — projeto → departamento responsável → gerente do departamento.
5. **`vw_empregados_dependentes_gerencia`** — empregados que possuem dependentes, com contagem e um indicador Sim/Não de gerência (LEFT JOIN com `departament` pelo `Mgr_ssn`).

### Controle de acesso

Como views ficam armazenadas no banco como objetos ("tabelas virtuais"), é possível conceder permissão diretamente sobre elas, sem expor as tabelas base. Foram criados dois usuários com perfis distintos:

- **`gerente`** — recebe `GRANT SELECT` em **todas** as views, pois seu perfil exige visão de empregados e departamentos.
- **`employee`** — recebe acesso **apenas** à view de projetos por número de empregados, que é a única que não expõe nenhuma informação de departamentos ou gerentes. As demais views revelam nomes de gerentes ou estrutura departamental e por isso ficam fora do seu escopo, exatamente como o enunciado exige.

Esse desenho ilustra o principal benefício de views para segurança: o usuário final nunca toca `employee` ou `departament` diretamente — ele só enxerga a projeção que o administrador decidiu publicar.

## Parte 2 — Triggers no e-commerce

- **`trg_before_delete_cliente` (BEFORE DELETE)** — quando um usuário exclui sua conta, o gatilho copia os dados (valores `OLD`) para a tabela espelho `cliente_deletado` com timestamp da exclusão, antes que a remoção se concretize. Nenhuma informação se perde.
- **`trg_before_update_colaborador` (BEFORE UPDATE)** — ao atualizar o salário base, grava o par valor antigo/valor novo em `historico_salario` (somente quando o salário de fato mudou) e bloqueia salários negativos com `SIGNAL SQLSTATE '45000'`.
- **`trg_before_insert_colaborador` (BEFORE INSERT)** — normaliza o nome (`TRIM`) e valida o salário na entrada de novos colaboradores.

O script cria as tabelas de apoio caso não existam e termina com um bloco de testes que dispara os três gatilhos e consulta as tabelas de backup/histórico para conferência.

## Como executar

1. Execute `parte1_views_permissoes.sql` em uma instância MySQL com o schema `company` populado. Para validar as permissões, conecte-se como `gerente` ou `employee` e tente consultar as views (`SHOW GRANTS` também está comentado no fim do script).
2. Execute `parte2_triggers_ecommerce.sql` — ele cria as estruturas no banco `ecommerce` e roda os testes dos gatilhos.
