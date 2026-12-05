/* =====================================================================
   EventOS - Marco 2 - Passo 1: preparação da migração
   ---------------------------------------------------------------------
   (a) Consultas de verificação das dependências funcionais assumidas
       na normalização (devem retornar 0 linhas / contagem 0).
   (b) Copia as tabelas do Marco 1 para o esquema "marco1" e remove as
       originais, liberando os nomes no esquema public para o modelo v2.
   ===================================================================== */

-- (a.1) ano_evento é derivável de dt_inicio_evento? (3FN, item N3)
SELECT COUNT(*) AS qtd_ano_inconsistente
FROM tbl_evento
WHERE ano_evento <> EXTRACT(YEAR FROM dt_inicio_evento);

-- (a.2) {sg_evento, nm_evento} determina ds_evento e tp_evento? (3FN, item N2)
SELECT sg_evento, nm_evento,
       COUNT(DISTINCT ds_evento) AS qtd_descricoes,
       COUNT(DISTINCT tp_evento) AS qtd_tipos
FROM tbl_evento
GROUP BY sg_evento, nm_evento
HAVING COUNT(DISTINCT ds_evento) > 1 OR COUNT(DISTINCT tp_evento) > 1;

-- (a.3) {ce_pessoa, dt_inicio_associacao} determina dt_fim_associacao? (FNBC, item N6)
SELECT ce_pessoa, dt_inicio_associacao, COUNT(*) AS qtd
FROM tbl_associacao_sbtc
GROUP BY ce_pessoa, dt_inicio_associacao
HAVING COUNT(*) > 1;

-- (a.4) {ce_evento, nm_categoria} é chave candidata? (FNBC, item N6)
SELECT ce_evento, nm_categoria, COUNT(*) AS qtd
FROM tbl_categoria_inscricao
GROUP BY ce_evento, nm_categoria
HAVING COUNT(*) > 1;

-- (b) isola o esquema antigo: copia cada tabela do Marco 1 para o esquema
--     "marco1" (CREATE TABLE ... AS ... WITH DATA) e remove a original do
--     esquema public, liberando os nomes para o modelo v2.
CREATE SCHEMA marco1;

CREATE TABLE marco1.tbl_pessoa AS (SELECT * FROM tbl_pessoa) WITH DATA;
CREATE TABLE marco1.tbl_evento AS (SELECT * FROM tbl_evento) WITH DATA;
CREATE TABLE marco1.tbl_categoria_inscricao AS (SELECT * FROM tbl_categoria_inscricao) WITH DATA;
CREATE TABLE marco1.tbl_inscricao AS (SELECT * FROM tbl_inscricao) WITH DATA;
CREATE TABLE marco1.tbl_atividade AS (SELECT * FROM tbl_atividade) WITH DATA;
CREATE TABLE marco1.tbl_item_financeiro AS (SELECT * FROM tbl_item_financeiro) WITH DATA;
CREATE TABLE marco1.tbl_pagamento AS (SELECT * FROM tbl_pagamento) WITH DATA;
CREATE TABLE marco1.tbl_associacao_sbtc AS (SELECT * FROM tbl_associacao_sbtc) WITH DATA;
CREATE TABLE marco1.tbl_regra_reembolso AS (SELECT * FROM tbl_regra_reembolso) WITH DATA;

-- remoção na ordem inversa das dependências (filhas antes das mães)
DROP TABLE tbl_pagamento RESTRICT;
DROP TABLE tbl_item_financeiro RESTRICT;
DROP TABLE tbl_inscricao RESTRICT;
DROP TABLE tbl_atividade RESTRICT;
DROP TABLE tbl_categoria_inscricao RESTRICT;
DROP TABLE tbl_regra_reembolso RESTRICT;
DROP TABLE tbl_associacao_sbtc RESTRICT;
DROP TABLE tbl_evento RESTRICT;
DROP TABLE tbl_pessoa RESTRICT;
