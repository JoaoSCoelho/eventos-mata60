/* =====================================================================
   EventOS - População sintética do esquema do Marco 1, em SQL padrão
   ---------------------------------------------------------------------
   Gera volumes próximos aos da Tabela 1.3 do relatório do Marco 1
   (5 mil pessoas, 5 mil edições, 20 mil inscrições, ~40 mil itens e
   pagamentos), para reproduzir a migração e as medições do Marco 2.
   Executar logo após 00_ddl_marco1.sql.
   Os valores pseudoaleatórios são calculados de forma determinística,
   então a carga gerada é sempre a mesma.
   ===================================================================== */

-- --------------------------------------------- tabela auxiliar de números
CREATE TABLE tbl_numero_aux (
    g  INTEGER PRIMARY KEY,
    r1 INTEGER NOT NULL,
    r2 INTEGER NOT NULL,
    r3 INTEGER NOT NULL,
    r4 INTEGER NOT NULL
);

-- r1..r4: valores pseudoaleatórios em [0, 65535] (hash multiplicativo)
INSERT INTO tbl_numero_aux (g, r1, r2, r3, r4)
WITH RECURSIVE n (g) AS (
    VALUES (1)
    UNION ALL
    SELECT g + 1 FROM n WHERE g < 50000
)
SELECT g,
       CAST(FLOOR(MOD(CAST(g AS BIGINT) * 2654435761, 4294967296) / 65536) AS INTEGER),
       CAST(FLOOR(MOD(CAST(g AS BIGINT) * 2246822519 + 374761393, 4294967296) / 65536) AS INTEGER),
       CAST(FLOOR(MOD(CAST(g AS BIGINT) * 3266489917 + 668265263, 4294967296) / 65536) AS INTEGER),
       CAST(FLOOR(MOD(CAST(g AS BIGINT) * 2028178513 + 1103515245, 4294967296) / 65536) AS INTEGER)
FROM n;

-- ---------------------------------------------------------------- pessoas
INSERT INTO tbl_pessoa (nm_pessoa, cpf_pessoa, passaporte_pessoa, email_pessoa,
                        dt_nascimento, pais_pessoa, uf_pessoa)
SELECT 'Pessoa ' || CAST(g AS VARCHAR(10)),
       CASE WHEN MOD(g, 5) <> 0 THEN SUBSTRING(CAST(100000000000 + g AS VARCHAR(12)) FROM 2 FOR 11) END,
       CASE WHEN MOD(g, 5) = 0  THEN 'P' || SUBSTRING(CAST(100000000 + g AS VARCHAR(9)) FROM 2 FOR 8) END,
       'pessoa' || CAST(g AS VARCHAR(10)) || '@exemplo.org',
       CAST(DATE '1960-01-01' + MOD(r1, 15000) * INTERVAL '1' DAY AS DATE),
       CASE WHEN MOD(g, 5) <> 0 THEN 'BRA'
            ELSE CASE MOD(g, 6) WHEN 0 THEN 'ARG' WHEN 1 THEN 'USA' WHEN 2 THEN 'PRT'
                                WHEN 3 THEN 'FRA' WHEN 4 THEN 'DEU' ELSE 'CHL' END END,
       CASE WHEN MOD(g, 5) = 0 THEN 'EX'
            ELSE SUBSTRING('ACALAPAMBACEDFESGOMAMTMSMGPAPBPRPEPIRJRNRSRORRSCSPSETO'
                           FROM 2 * MOD(g, 27) + 1 FOR 2) END
FROM tbl_numero_aux
WHERE g <= 5000;

-- ------------------------------------------- eventos (1 linha por edição)
-- 1.000 eventos x 5 edições (2022-2026): nome, sigla, descrição e tipo se
-- repetem em todas as edições do mesmo evento, como no Marco 1.
INSERT INTO tbl_evento (ano_evento, dt_inicio_evento, dt_fim_evento, modalidade_evento,
       nm_lote_1, dt_inicio_lote_1, dt_fim_lote_1, vl_preco_base_lote_1,
       nm_lote_2, dt_inicio_lote_2, dt_fim_lote_2, vl_preco_base_lote_2,
       nm_lote_3, dt_inicio_lote_3, dt_fim_lote_3, vl_preco_base_lote_3,
       nm_lote_4, dt_inicio_lote_4, dt_fim_lote_4, vl_preco_base_lote_4,
       sg_evento, nm_evento, ds_evento, cidade_evento, uf_evento, pais_evento,
       edicao_evento, tp_evento, ce_evento_agregador)
SELECT EXTRACT(YEAR FROM x.ini), x.ini,
       CAST(x.ini + (2 + MOD(x.e, 4)) * INTERVAL '1' DAY AS DATE),
       CASE MOD(x.e + x.ed, 3) WHEN 0 THEN 'PRESENCIAL' WHEN 1 THEN 'REMOTO' ELSE 'HIBRIDO' END,
       '1º lote', CAST(x.ini - INTERVAL '120' DAY AS DATE), CAST(x.ini - INTERVAL '91' DAY AS DATE), x.pb,
       CASE WHEN x.nl >= 2 THEN '2º lote' END,
       CASE WHEN x.nl >= 2 THEN CAST(x.ini - INTERVAL '90' DAY AS DATE) END,
       CASE WHEN x.nl >= 2 THEN CAST(x.ini - INTERVAL '61' DAY AS DATE) END,
       CASE WHEN x.nl >= 2 THEN ROUND(x.pb * 1.2, 2) END,
       CASE WHEN x.nl >= 3 THEN '3º lote' END,
       CASE WHEN x.nl >= 3 THEN CAST(x.ini - INTERVAL '60' DAY AS DATE) END,
       CASE WHEN x.nl >= 3 THEN CAST(x.ini - INTERVAL '31' DAY AS DATE) END,
       CASE WHEN x.nl >= 3 THEN ROUND(x.pb * 1.4, 2) END,
       CASE WHEN x.nl >= 4 THEN 'Inscrição tardia' END,
       CASE WHEN x.nl >= 4 THEN CAST(x.ini - INTERVAL '30' DAY AS DATE) END,
       CASE WHEN x.nl >= 4 THEN CAST(x.ini - INTERVAL '1' DAY AS DATE) END,
       CASE WHEN x.nl >= 4 THEN ROUND(x.pb * 1.6, 2) END,
       'EV' || CAST(x.e AS VARCHAR(10)),
       'Evento Científico ' || CAST(x.e AS VARCHAR(10)),
       'Descrição do evento científico ' || CAST(x.e AS VARCHAR(10)),
       'Cidade ' || CAST(MOD(x.e, 200) AS VARCHAR(10)),
       SUBSTRING('BASPRJMGPERSPRCEDFSC' FROM 2 * MOD(x.e, 10) + 1 FOR 2),
       'BRA',
       CAST(x.ed + 1 AS VARCHAR(2)) || 'ª edição',
       CASE MOD(x.e, 5) WHEN 0 THEN 'CONGRESSO' WHEN 1 THEN 'SIMPOSIO' WHEN 2 THEN 'WORKSHOP'
                        WHEN 3 THEN 'ESCOLA' ELSE 'COMPETICAO' END,
       NULL
FROM (SELECT ev.g AS e,
             ed.g - 1 AS ed,
             CAST(DATE '2022-01-15' + ((ed.g - 1) * 365 + MOD(ev.g * 37, 330)) * INTERVAL '1' DAY AS DATE) AS ini,
             CAST(100 + MOD(ev.g, 10) * 50 AS NUMERIC(16,2)) AS pb,
             1 + MOD(ev.g + ed.g - 1, 4) AS nl
      FROM tbl_numero_aux ev
      CROSS JOIN tbl_numero_aux ed
      WHERE ev.g <= 1000 AND ed.g <= 5) x;

-- eventos co-localizados: EVn (n = 25k+1, 25k+2) agregados à mesma edição de EV(25k)
UPDATE tbl_evento
SET ce_evento_agregador =
    (SELECT a.cp_id_evento
     FROM tbl_evento a
     WHERE a.edicao_evento = tbl_evento.edicao_evento
       AND a.sg_evento = 'EV' || CAST(CAST(SUBSTRING(tbl_evento.sg_evento FROM 3) AS INTEGER)
                                      - MOD(CAST(SUBSTRING(tbl_evento.sg_evento FROM 3) AS INTEGER), 25)
                                      AS VARCHAR(10)))
WHERE CAST(SUBSTRING(sg_evento FROM 3) AS INTEGER) > 25
  AND MOD(CAST(SUBSTRING(sg_evento FROM 3) AS INTEGER), 25) IN (1, 2);

-- --------------------------------------------- categorias (4 a 8 por edição)
INSERT INTO tbl_categoria_inscricao (fator_mult_preco, nm_categoria, ds_categoria, ce_evento)
SELECT c.fator, c.nome,
       'Categoria ' || c.nome || ' da edição ' || CAST(ev.cp_id_evento AS VARCHAR(10)),
       ev.cp_id_evento
FROM tbl_evento ev
JOIN tbl_numero_aux k ON k.g <= 4 + MOD(ev.cp_id_evento * 13, 5)
JOIN (VALUES (1, 'Estudante de graduação',       0.5),
             (2, 'Estudante de pós-graduação',   0.6),
             (3, 'Professor universitário',      1.0),
             (4, 'Profissional',                 1.2),
             (5, 'Professor da educação básica', 0.7),
             (6, 'Associado SBTC',               0.8),
             (7, 'Ouvinte',                      0.4),
             (8, 'Palestrante convidado',        0.0)) AS c (ordem, nome, fator)
  ON c.ordem = k.g;

-- ------------------------------ atividades (4 a 6 por edição, 1 categoria)
INSERT INTO tbl_atividade (vl_atividade, dt_inicio, dt_fim, nm_atividade, tp_atividade, ce_categoria)
SELECT CASE WHEN MOD(j.g, 3) = 0 THEN 0 ELSE 30 + MOD(ev.cp_id_evento + j.g, 5) * 30 END,
       CAST(ev.dt_inicio_evento AS TIMESTAMP) + MOD(j.g - 1, 3) * INTERVAL '1' DAY + INTERVAL '9' HOUR,
       CAST(ev.dt_inicio_evento AS TIMESTAMP) + MOD(j.g - 1, 3) * INTERVAL '1' DAY + INTERVAL '12' HOUR,
       CASE j.g WHEN 1 THEN 'Minicurso' WHEN 2 THEN 'Workshop' WHEN 3 THEN 'Jantar'
                WHEN 4 THEN 'Visita técnica' WHEN 5 THEN 'Atividade social' ELSE 'Tutorial' END
           || ' ' || CAST(j.g AS VARCHAR(2)) || ' da edição ' || CAST(ev.cp_id_evento AS VARCHAR(10)),
       CASE j.g WHEN 1 THEN 'MINICURSO' WHEN 2 THEN 'WORKSHOP' WHEN 3 THEN 'JANTAR'
                WHEN 4 THEN 'VISITA' WHEN 5 THEN 'SOCIAL' ELSE 'MINICURSO' END,
       cat.cp_id_categoria
FROM tbl_evento ev
JOIN tbl_numero_aux j ON j.g <= 4 + MOD(ev.cp_id_evento, 3)
JOIN (SELECT cp_id_categoria, ce_evento,
             ROW_NUMBER() OVER (PARTITION BY ce_evento ORDER BY cp_id_categoria) AS nr_ordem,
             COUNT(*)     OVER (PARTITION BY ce_evento)                          AS qtd
      FROM tbl_categoria_inscricao) cat
  ON cat.ce_evento = ev.cp_id_evento
 AND cat.nr_ordem  = MOD(j.g - 1, cat.qtd) + 1;

-- ---------------------- associações (0 a 3 períodos por pessoa, sem sobreposição)
INSERT INTO tbl_associacao_sbtc (ce_pessoa, dt_inicio_associacao, dt_fim_associacao)
SELECT x.ce_pessoa, x.inicio, CAST(x.inicio + INTERVAL '364' DAY AS DATE)
FROM (SELECT p.cp_id_pessoa AS ce_pessoa,
             CAST(DATE '2019-01-01'
                  + ((2 * (k.g - 1) + MOD(p.cp_id_pessoa, 2)) * 12 + MOD(p.cp_id_pessoa, 12))
                    * INTERVAL '1' MONTH AS DATE) AS inicio
      FROM tbl_pessoa p
      JOIN tbl_numero_aux k ON k.g <= MOD(p.cp_id_pessoa * 7, 4)) x;

-- ------------------------------------ regras de reembolso (1 a 3 por edição)
INSERT INTO tbl_regra_reembolso (ce_evento, dt_limite_reembolso, pct_devolucao)
SELECT ev.cp_id_evento,
       CAST(ev.dt_inicio_evento - CASE k.g WHEN 1 THEN 60 WHEN 2 THEN 30 ELSE 7 END * INTERVAL '1' DAY AS DATE),
       CASE k.g WHEN 1 THEN 0.9 WHEN 2 THEN 0.5 ELSE 0.2 END
FROM tbl_evento ev
JOIN tbl_numero_aux k ON k.g <= 1 + MOD(ev.cp_id_evento, 3);

-- ------------------------------------------------------ inscrições (20 mil)
INSERT INTO tbl_inscricao (dt_inscricao, ce_categoria, ce_pessoa)
SELECT CAST(ev.dt_inicio_lote_1 AS TIMESTAMP)
         + MOD(s.r2 + s.r3, 30 * CASE WHEN ev.nm_lote_4 IS NOT NULL THEN 4
                                      WHEN ev.nm_lote_3 IS NOT NULL THEN 3
                                      WHEN ev.nm_lote_2 IS NOT NULL THEN 2 ELSE 1 END) * INTERVAL '1' DAY
         + MOD(CAST(s.r4 AS BIGINT) * 7, 86400) * INTERVAL '1' SECOND,
       s.categoria, s.pessoa
FROM (SELECT n.r2, n.r3, n.r4,
             1 + CAST(MOD(CAST(n.r1 AS BIGINT) * 65536 + n.r2, 5000) AS INTEGER) AS pessoa,
             1 + CAST(MOD(CAST(n.r3 AS BIGINT) * 65536 + n.r4,
                          (SELECT MAX(cp_id_categoria) FROM tbl_categoria_inscricao)) AS INTEGER) AS categoria
      FROM tbl_numero_aux n
      WHERE n.g <= 20000) s
JOIN tbl_categoria_inscricao c ON c.cp_id_categoria = s.categoria
JOIN tbl_evento ev             ON ev.cp_id_evento   = c.ce_evento;

-- ------------------------------------------------------ itens financeiros
-- (a) inscrição principal: preço-base do lote vigente x fator da categoria
INSERT INTO tbl_item_financeiro (dt_cancelamento, ce_inscricao, ds_item_financeiro,
                                 vl_item_financeiro, tp_item_financeiro)
SELECT NULL, i.cp_id_inscricao, 'Inscrição principal - ' || c.nm_categoria,
       ROUND(c.fator_mult_preco *
             CASE WHEN CAST(i.dt_inscricao AS DATE) <= ev.dt_fim_lote_1 THEN ev.vl_preco_base_lote_1
                  WHEN CAST(i.dt_inscricao AS DATE) <= ev.dt_fim_lote_2 THEN ev.vl_preco_base_lote_2
                  WHEN CAST(i.dt_inscricao AS DATE) <= ev.dt_fim_lote_3 THEN ev.vl_preco_base_lote_3
                  ELSE ev.vl_preco_base_lote_4 END, 2),
       'INSCRICAO'
FROM tbl_inscricao i
JOIN tbl_categoria_inscricao c ON c.cp_id_categoria = i.ce_categoria
JOIN tbl_evento ev             ON ev.cp_id_evento   = c.ce_evento;

-- (b) COMBO: taxa de associação acoplada (1 a cada 7 inscrições)
INSERT INTO tbl_item_financeiro (dt_cancelamento, ce_inscricao, ds_item_financeiro,
                                 vl_item_financeiro, tp_item_financeiro)
SELECT NULL, cp_id_inscricao, 'Taxa de associação SBTC (COMBO)', 150.00, 'ASSOCIACAO'
FROM tbl_inscricao
WHERE MOD(cp_id_inscricao, 7) = 0;

-- (c) atividades adicionais da categoria (adesão em ~90% dos pares)
INSERT INTO tbl_item_financeiro (dt_cancelamento, ce_inscricao, ds_item_financeiro,
                                 vl_item_financeiro, tp_item_financeiro)
SELECT NULL, i.cp_id_inscricao, 'Atividade: ' || a.nm_atividade, a.vl_atividade, 'ATIVIDADE'
FROM tbl_inscricao i
JOIN tbl_atividade a ON a.ce_categoria = i.ce_categoria
WHERE MOD(i.cp_id_inscricao * 31 + a.cp_id_atividade * 17, 10) <> 0;

-- (d) taxa administrativa (1 a cada 4 inscrições)
INSERT INTO tbl_item_financeiro (dt_cancelamento, ce_inscricao, ds_item_financeiro,
                                 vl_item_financeiro, tp_item_financeiro)
SELECT NULL, cp_id_inscricao, 'Taxa administrativa', 12.50, 'TAXA'
FROM tbl_inscricao
WHERE MOD(cp_id_inscricao, 4) = 0;

-- cancelamento de ~5% dos itens
UPDATE tbl_item_financeiro
SET dt_cancelamento = (SELECT i.dt_inscricao + INTERVAL '15' DAY
                       FROM tbl_inscricao i
                       WHERE i.cp_id_inscricao = tbl_item_financeiro.ce_inscricao)
WHERE MOD(cp_id_item_financeiro, 20) = 3;

-- ---------------------------------------------------------------- pagamentos
-- tentativa recusada/expirada (sem confirmação) em 1 a cada 10 itens
INSERT INTO tbl_pagamento (vl_pagamento, dt_criacao, dt_confirmacao, cd_transacao,
                           tp_pagamento, ce_pagamento_reembolsado, ce_item_financeiro)
SELECT f.vl_item_financeiro, i.dt_inscricao + INTERVAL '1' HOUR, NULL, NULL,
       CASE MOD(n.r1, 4) WHEN 0 THEN 'CARTAO' WHEN 1 THEN 'BOLETO'
                         WHEN 2 THEN 'FATURAMENTO' ELSE 'NOTA_EMPENHO' END,
       NULL, f.cp_id_item_financeiro
FROM tbl_item_financeiro f
JOIN tbl_inscricao i  ON i.cp_id_inscricao = f.ce_inscricao
JOIN tbl_numero_aux n ON n.g = f.cp_id_item_financeiro
WHERE f.vl_item_financeiro > 0 AND MOD(f.cp_id_item_financeiro, 10) = 0;

-- pagamento confirmado (itens com valor > 0, exceto 1 a cada 12, que fica pendente)
INSERT INTO tbl_pagamento (vl_pagamento, dt_criacao, dt_confirmacao, cd_transacao,
                           tp_pagamento, ce_pagamento_reembolsado, ce_item_financeiro)
SELECT x.vl_item_financeiro, x.criacao,
       x.criacao + MOD(CAST(x.r3 AS BIGINT) * 5, 259200) * INTERVAL '1' SECOND,
       'TX' || SUBSTRING(CAST(1000000000 + x.cp_id_item_financeiro AS VARCHAR(10)) FROM 2 FOR 9),
       CASE MOD(x.r4, 4) WHEN 0 THEN 'CARTAO' WHEN 1 THEN 'BOLETO'
                         WHEN 2 THEN 'FATURAMENTO' ELSE 'NOTA_EMPENHO' END,
       NULL, x.cp_id_item_financeiro
FROM (SELECT f.cp_id_item_financeiro, f.vl_item_financeiro, n.r3, n.r4,
             i.dt_inscricao + MOD(CAST(n.r2 AS BIGINT) * 13, 864000) * INTERVAL '1' SECOND AS criacao
      FROM tbl_item_financeiro f
      JOIN tbl_inscricao i  ON i.cp_id_inscricao = f.ce_inscricao
      JOIN tbl_numero_aux n ON n.g = f.cp_id_item_financeiro
      WHERE f.vl_item_financeiro > 0 AND MOD(f.cp_id_item_financeiro, 12) <> 0) x;

-- reembolso (valor negativo) dos itens cancelados que estavam pagos
INSERT INTO tbl_pagamento (vl_pagamento, dt_criacao, dt_confirmacao, cd_transacao,
                           tp_pagamento, ce_pagamento_reembolsado, ce_item_financeiro)
SELECT -ROUND(p.vl_pagamento * 0.5, 2), f.dt_cancelamento, f.dt_cancelamento + INTERVAL '2' DAY,
       'RB' || SUBSTRING(CAST(1000000000 + p.cp_id_pagamento AS VARCHAR(10)) FROM 2 FOR 9),
       p.tp_pagamento, p.cp_id_pagamento, f.cp_id_item_financeiro
FROM tbl_pagamento p
JOIN tbl_item_financeiro f ON f.cp_id_item_financeiro = p.ce_item_financeiro
WHERE f.dt_cancelamento IS NOT NULL AND p.dt_confirmacao IS NOT NULL;

DROP TABLE tbl_numero_aux RESTRICT;
