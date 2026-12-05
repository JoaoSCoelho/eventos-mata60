/* =====================================================================
   EventOS - Marco 2 - Passo 3: migração dos dados do Marco 1 para a v2
   ---------------------------------------------------------------------
   Pré-requisitos: 01_preparar_migracao.sql e 02_ddl_v2_normalizado.sql.
   Os identificadores antigos são preservados sempre que possível, para
   que as referências entre tabelas não precisem ser recalculadas.
   Tudo roda em uma única transação: se algo falhar, nada é gravado.
   ===================================================================== */
START TRANSACTION;

-- pessoas: 'EX' deixa de ser uma UF fictícia e vira NULL (R2)
INSERT INTO tbl_pessoa (cp_id_pessoa, nm_pessoa, cpf_pessoa, passaporte_pessoa,
                        email_pessoa, dt_nascimento, pais_pessoa, uf_pessoa)
SELECT cp_id_pessoa, nm_pessoa, cpf_pessoa, passaporte_pessoa,
       email_pessoa, dt_nascimento, pais_pessoa, NULLIF(uf_pessoa, 'EX')
FROM marco1.tbl_pessoa;

-- N2: um registro por evento (dados que se repetiam em todas as edições)
INSERT INTO tbl_evento (sg_evento, nm_evento, ds_evento, tp_evento)
SELECT sg_evento, nm_evento, MAX(ds_evento), MAX(tp_evento)
FROM marco1.tbl_evento
GROUP BY sg_evento, nm_evento
ORDER BY MIN(cp_id_evento);

-- N2/N3: cada linha antiga vira uma edição (mesmo id); ano_evento não migra
INSERT INTO tbl_edicao_evento (cp_id_edicao, ce_evento, nm_edicao, dt_inicio_evento, dt_fim_evento,
                               modalidade_evento, cidade_evento, uf_evento, pais_evento,
                               ce_edicao_agregadora)
SELECT o.cp_id_evento, e.cp_id_evento, o.edicao_evento, o.dt_inicio_evento, o.dt_fim_evento,
       o.modalidade_evento, o.cidade_evento, o.uf_evento, o.pais_evento, o.ce_evento_agregador
FROM marco1.tbl_evento o
JOIN tbl_evento e ON e.sg_evento = o.sg_evento AND e.nm_evento = o.nm_evento;

-- N1: o grupo repetitivo de lotes vira linhas de tbl_faixa_inscricao
INSERT INTO tbl_faixa_inscricao (ce_edicao, nr_ordem_faixa, nm_faixa,
                                 dt_inicio_faixa, dt_fim_faixa, vl_preco_base)
SELECT cp_id_evento, 1, nm_lote_1, dt_inicio_lote_1, dt_fim_lote_1, vl_preco_base_lote_1
FROM marco1.tbl_evento
UNION ALL
SELECT cp_id_evento, 2, nm_lote_2, dt_inicio_lote_2, dt_fim_lote_2, vl_preco_base_lote_2
FROM marco1.tbl_evento WHERE nm_lote_2 IS NOT NULL
UNION ALL
SELECT cp_id_evento, 3, nm_lote_3, dt_inicio_lote_3, dt_fim_lote_3, vl_preco_base_lote_3
FROM marco1.tbl_evento WHERE nm_lote_3 IS NOT NULL
UNION ALL
SELECT cp_id_evento, 4, nm_lote_4, dt_inicio_lote_4, dt_fim_lote_4, vl_preco_base_lote_4
FROM marco1.tbl_evento WHERE nm_lote_4 IS NOT NULL;

-- categorias: ce_evento passa a se chamar ce_edicao (mesmo valor)
INSERT INTO tbl_categoria_inscricao (cp_id_categoria, ce_edicao, nm_categoria,
                                     ds_categoria, fator_mult_preco)
SELECT cp_id_categoria, ce_evento, nm_categoria, ds_categoria, fator_mult_preco
FROM marco1.tbl_categoria_inscricao;

INSERT INTO tbl_inscricao (cp_id_inscricao, ce_pessoa, ce_categoria, dt_inscricao)
SELECT cp_id_inscricao, ce_pessoa, ce_categoria, dt_inscricao
FROM marco1.tbl_inscricao;

-- N4: a atividade passa a pertencer à edição; a categoria vira elegibilidade
INSERT INTO tbl_atividade (cp_id_atividade, ce_edicao, nm_atividade, tp_atividade,
                           dt_inicio, dt_fim, vl_atividade)
SELECT a.cp_id_atividade, c.ce_evento, a.nm_atividade, a.tp_atividade,
       a.dt_inicio, a.dt_fim, a.vl_atividade
FROM marco1.tbl_atividade a
JOIN marco1.tbl_categoria_inscricao c ON c.cp_id_categoria = a.ce_categoria;

INSERT INTO tbl_atividade_categoria (ce_atividade, ce_categoria)
SELECT cp_id_atividade, ce_categoria
FROM marco1.tbl_atividade;

-- N5: no Marco 1 o item de atividade só guardava o nome da atividade em
-- ds_item_financeiro. A adesão é reconstruída casando esse texto com as
-- atividades elegíveis para a categoria da inscrição (nome mais longo vence).
CREATE TABLE marco1.tmp_item_atividade AS (
SELECT cp_id_item_financeiro, ce_inscricao, cp_id_atividade, dt_inscricao, dt_cancelamento
FROM (SELECT f.cp_id_item_financeiro, f.ce_inscricao, a.cp_id_atividade,
             i.dt_inscricao, f.dt_cancelamento,
             ROW_NUMBER() OVER (PARTITION BY f.cp_id_item_financeiro
                                ORDER BY CHAR_LENGTH(a.nm_atividade) DESC) AS nr_ordem
      FROM marco1.tbl_item_financeiro f
      JOIN marco1.tbl_inscricao i ON i.cp_id_inscricao = f.ce_inscricao
      JOIN marco1.tbl_atividade a ON a.ce_categoria = i.ce_categoria
      WHERE f.ds_item_financeiro LIKE '%' || a.nm_atividade || '%') candidatos
WHERE nr_ordem = 1
) WITH DATA;

INSERT INTO tbl_inscricao_atividade (ce_inscricao, ce_atividade, dt_inclusao, dt_cancelamento)
SELECT ce_inscricao, cp_id_atividade, MIN(dt_inscricao), MAX(dt_cancelamento)
FROM marco1.tmp_item_atividade
GROUP BY ce_inscricao, cp_id_atividade;

INSERT INTO tbl_item_financeiro (cp_id_item_financeiro, ce_inscricao, ce_atividade,
                                 tp_item_financeiro, ds_item_financeiro,
                                 vl_item_financeiro, dt_cancelamento)
SELECT f.cp_id_item_financeiro, f.ce_inscricao, t.cp_id_atividade,
       f.tp_item_financeiro, f.ds_item_financeiro, f.vl_item_financeiro, f.dt_cancelamento
FROM marco1.tbl_item_financeiro f
LEFT JOIN marco1.tmp_item_atividade t ON t.cp_id_item_financeiro = f.cp_id_item_financeiro;

INSERT INTO tbl_pagamento (cp_id_pagamento, ce_item_financeiro, tp_pagamento, vl_pagamento,
                           dt_criacao, dt_confirmacao, cd_transacao, ce_pagamento_reembolsado)
SELECT cp_id_pagamento, ce_item_financeiro, tp_pagamento, vl_pagamento,
       dt_criacao, dt_confirmacao, cd_transacao, ce_pagamento_reembolsado
FROM marco1.tbl_pagamento;

-- N6: dt_fim_associacao sai da chave primária
INSERT INTO tbl_associacao_sbtc (ce_pessoa, dt_inicio_associacao, dt_fim_associacao)
SELECT ce_pessoa, dt_inicio_associacao, dt_fim_associacao
FROM marco1.tbl_associacao_sbtc;

-- RF15: a regra de reembolso é da edição (mesmo identificador)
INSERT INTO tbl_regra_reembolso (ce_edicao, dt_limite_reembolso, pct_devolucao)
SELECT ce_evento, dt_limite_reembolso, pct_devolucao
FROM marco1.tbl_regra_reembolso;

DROP TABLE marco1.tmp_item_atividade RESTRICT;

COMMIT;

-- ------------------------------------------------------ verificação final
SELECT 'tbl_pessoa' AS tabela, COUNT(*) AS registros FROM tbl_pessoa
UNION ALL SELECT 'tbl_evento', COUNT(*) FROM tbl_evento
UNION ALL SELECT 'tbl_edicao_evento', COUNT(*) FROM tbl_edicao_evento
UNION ALL SELECT 'tbl_faixa_inscricao', COUNT(*) FROM tbl_faixa_inscricao
UNION ALL SELECT 'tbl_categoria_inscricao', COUNT(*) FROM tbl_categoria_inscricao
UNION ALL SELECT 'tbl_inscricao', COUNT(*) FROM tbl_inscricao
UNION ALL SELECT 'tbl_atividade', COUNT(*) FROM tbl_atividade
UNION ALL SELECT 'tbl_atividade_categoria', COUNT(*) FROM tbl_atividade_categoria
UNION ALL SELECT 'tbl_inscricao_atividade', COUNT(*) FROM tbl_inscricao_atividade
UNION ALL SELECT 'tbl_item_financeiro', COUNT(*) FROM tbl_item_financeiro
UNION ALL SELECT 'tbl_pagamento', COUNT(*) FROM tbl_pagamento
UNION ALL SELECT 'tbl_associacao_sbtc', COUNT(*) FROM tbl_associacao_sbtc
UNION ALL SELECT 'tbl_regra_reembolso', COUNT(*) FROM tbl_regra_reembolso;

-- itens de atividade que não puderam ser associados a uma atividade
SELECT COUNT(*) AS itens_atividade_sem_vinculo
FROM tbl_item_financeiro
WHERE ce_atividade IS NULL AND ds_item_financeiro LIKE 'Atividade%';

/* ---------------------------------------------------------------------
   Realinhamento das colunas de identidade
   Como os identificadores antigos foram copiados explicitamente, cada
   coluna de identidade precisa recomeçar em MAX + 1. A consulta abaixo
   gera os comandos ALTER TABLE ... RESTART WITH com os valores corretos
   para a base migrada: copie o resultado e execute-o.
   --------------------------------------------------------------------- */
SELECT 'ALTER TABLE ' || t.nm_tabela || ' ALTER COLUMN ' || t.nm_coluna
       || ' RESTART WITH ' || CAST(t.proximo AS VARCHAR(20)) || ';' AS comando
FROM (SELECT 'tbl_pessoa' AS nm_tabela, 'cp_id_pessoa' AS nm_coluna, MAX(cp_id_pessoa) + 1 AS proximo FROM tbl_pessoa
      UNION ALL SELECT 'tbl_evento', 'cp_id_evento', MAX(cp_id_evento) + 1 FROM tbl_evento
      UNION ALL SELECT 'tbl_edicao_evento', 'cp_id_edicao', MAX(cp_id_edicao) + 1 FROM tbl_edicao_evento
      UNION ALL SELECT 'tbl_faixa_inscricao', 'cp_id_faixa', MAX(cp_id_faixa) + 1 FROM tbl_faixa_inscricao
      UNION ALL SELECT 'tbl_categoria_inscricao', 'cp_id_categoria', MAX(cp_id_categoria) + 1 FROM tbl_categoria_inscricao
      UNION ALL SELECT 'tbl_inscricao', 'cp_id_inscricao', MAX(cp_id_inscricao) + 1 FROM tbl_inscricao
      UNION ALL SELECT 'tbl_atividade', 'cp_id_atividade', MAX(cp_id_atividade) + 1 FROM tbl_atividade
      UNION ALL SELECT 'tbl_item_financeiro', 'cp_id_item_financeiro', MAX(cp_id_item_financeiro) + 1 FROM tbl_item_financeiro
      UNION ALL SELECT 'tbl_pagamento', 'cp_id_pagamento', MAX(cp_id_pagamento) + 1 FROM tbl_pagamento) t;
