/* =====================================================================
   EventOS - Marco 2 - Passo 4: infraestrutura de medição
   ---------------------------------------------------------------------
   Cria o esquema "medicao" com:
     - tbl_consulta_carga : as 10 consultas usadas para avaliar os planos
     - tbl_tempo          : tempo de execução (EXPLAIN ANALYZE) de cada repetição
     - tbl_plano_execucao : texto do plano escolhido pelo otimizador
     - tbl_indice_plano   : índices criados por cada plano
     - prc_medir_plano    : procedimento que executa cada consulta 1 vez para
                            aquecimento (descartada) + N vezes medidas.
   As consultas também estão em consultas/qNN.sql, em forma legível.

   ===================================================================== */

CREATE SCHEMA medicao;

CREATE TABLE medicao.tbl_consulta_carga (
    cd_consulta   CHAR(3)       NOT NULL,
    ds_requisitos VARCHAR(60)   NOT NULL,
    tp_consulta   VARCHAR(15)   NOT NULL,
    tx_sql        VARCHAR(4000) NOT NULL,
    CONSTRAINT pk_consulta_carga PRIMARY KEY (cd_consulta),
    CONSTRAINT ck_consulta_tipo  CHECK (tp_consulta IN ('INTERMEDIARIA', 'AVANCADA'))
);

CREATE TABLE medicao.tbl_tempo (
    cd_plano      VARCHAR(10)   NOT NULL,
    cd_consulta   CHAR(3)       NOT NULL,
    nr_execucao   INTEGER       NOT NULL,
    vl_tempo_ms   NUMERIC(12,3) NOT NULL,
    CONSTRAINT pk_tempo PRIMARY KEY (cd_plano, cd_consulta, nr_execucao),
    CONSTRAINT fk_tempo_consulta FOREIGN KEY (cd_consulta)
        REFERENCES medicao.tbl_consulta_carga (cd_consulta)
);

CREATE TABLE medicao.tbl_plano_execucao (
    cd_plano      VARCHAR(10)   NOT NULL,
    cd_consulta   CHAR(3)       NOT NULL,
    nr_linha      INTEGER       NOT NULL,
    tx_linha      VARCHAR(2000) NOT NULL,
    CONSTRAINT pk_plano_execucao PRIMARY KEY (cd_plano, cd_consulta, nr_linha),
    CONSTRAINT fk_plano_consulta FOREIGN KEY (cd_consulta)
        REFERENCES medicao.tbl_consulta_carga (cd_consulta)
);

CREATE TABLE medicao.tbl_indice_plano (
    cd_plano      VARCHAR(10)   NOT NULL,
    nm_indice     VARCHAR(63)   NOT NULL,
    nm_tabela     VARCHAR(63)   NOT NULL,
    ds_colunas    VARCHAR(200)  NOT NULL,
    CONSTRAINT pk_indice_plano PRIMARY KEY (cd_plano, nm_indice)
);

CREATE PROCEDURE medicao.prc_medir_plano(p_plano VARCHAR(10), p_repeticoes INTEGER)
LANGUAGE plpgsql
AS '
DECLARE
    r        RECORD;
    v_linha  VARCHAR(2000);
    v_tempo  NUMERIC(12,3);
    v_nlinha INTEGER;
BEGIN
    DELETE FROM medicao.tbl_tempo          WHERE cd_plano = p_plano;
    DELETE FROM medicao.tbl_plano_execucao WHERE cd_plano = p_plano;

    FOR r IN SELECT cd_consulta, tx_sql FROM medicao.tbl_consulta_carga ORDER BY cd_consulta LOOP
        -- execução 0 = aquecimento do cache (não entra na estatística); guarda o plano
        FOR k IN 0 .. p_repeticoes LOOP
            v_nlinha := 0;
            FOR v_linha IN EXECUTE ''EXPLAIN ANALYZE '' || r.tx_sql LOOP
                v_nlinha := v_nlinha + 1;
                IF k = 0 THEN
                    INSERT INTO medicao.tbl_plano_execucao
                    VALUES (p_plano, r.cd_consulta, v_nlinha, v_linha);
                END IF;
                -- linha "Execution Time: 12.345 ms": extrai o número com SUBSTRING/POSITION
                IF v_linha LIKE ''Execution Time:%'' THEN
                    v_tempo := CAST(TRIM(SUBSTRING(v_linha FROM 17
                                    FOR POSITION('' ms'' IN v_linha) - 17)) AS NUMERIC(12,3));
                END IF;
            END LOOP;
            IF k > 0 THEN
                INSERT INTO medicao.tbl_tempo VALUES (p_plano, r.cd_consulta, k, v_tempo);
            END IF;
        END LOOP;
    END LOOP;
END;
';


INSERT INTO medicao.tbl_consulta_carga VALUES ('Q01', 'RF3, RF12, RF26', 'INTERMEDIARIA', '
SELECT p.nm_pessoa, ev.sg_evento, ed.nm_edicao,
       EXTRACT(YEAR FROM ed.dt_inicio_evento) AS ano_edicao,
       c.nm_categoria, i.dt_inscricao,
       SUM(CASE WHEN f.dt_cancelamento IS NULL THEN f.vl_item_financeiro ELSE 0 END) AS vl_devido
FROM tbl_pessoa p
JOIN tbl_inscricao i            ON i.ce_pessoa        = p.cp_id_pessoa
JOIN tbl_categoria_inscricao c  ON c.cp_id_categoria  = i.ce_categoria
JOIN tbl_edicao_evento ed       ON ed.cp_id_edicao    = c.ce_edicao
JOIN tbl_evento ev              ON ev.cp_id_evento    = ed.ce_evento
LEFT JOIN tbl_item_financeiro f ON f.ce_inscricao     = i.cp_id_inscricao
WHERE p.cpf_pessoa = ''00000001207''
GROUP BY p.nm_pessoa, ev.sg_evento, ed.nm_edicao, ed.dt_inicio_evento,
         c.nm_categoria, i.cp_id_inscricao, i.dt_inscricao
ORDER BY i.dt_inscricao
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q02', 'RF5, RF26-i', 'AVANCADA', '
SELECT c.nm_categoria,
       COUNT(i.cp_id_inscricao)   AS qtd_inscricoes,
       COUNT(DISTINCT i.ce_pessoa) AS qtd_pessoas
FROM tbl_edicao_evento ed
JOIN tbl_categoria_inscricao c ON c.ce_edicao    = ed.cp_id_edicao
LEFT JOIN tbl_inscricao i      ON i.ce_categoria = c.cp_id_categoria
WHERE ed.cp_id_edicao = 2513
GROUP BY c.nm_categoria
ORDER BY qtd_inscricoes DESC, c.nm_categoria
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q03', 'RF9, RF12, RF13, RF26-iii', 'AVANCADA', '
WITH itens AS (
    SELECT i.cp_id_inscricao, f.vl_item_financeiro, f.dt_cancelamento,
           (SELECT COALESCE(SUM(p.vl_pagamento), 0)
            FROM tbl_pagamento p
            WHERE p.ce_item_financeiro = f.cp_id_item_financeiro
              AND p.dt_confirmacao IS NOT NULL) AS vl_pago
    FROM tbl_categoria_inscricao c
    JOIN tbl_inscricao i       ON i.ce_categoria = c.cp_id_categoria
    JOIN tbl_item_financeiro f ON f.ce_inscricao = i.cp_id_inscricao
    WHERE c.ce_edicao = 2513
), totais AS (
    SELECT cp_id_inscricao,
           SUM(CASE WHEN dt_cancelamento IS NULL THEN vl_item_financeiro ELSE 0 END) AS vl_devido,
           SUM(vl_pago) AS vl_pago,
           SUM(CASE WHEN dt_cancelamento IS NULL THEN 1 ELSE 0 END) AS qtd_itens_ativos
    FROM itens
    GROUP BY cp_id_inscricao
)
SELECT s.situacao,
       COUNT(*) AS qtd_inscricoes,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentual
FROM (SELECT CASE WHEN qtd_itens_ativos = 0 THEN ''CANCELADA''
                  WHEN vl_pago >= vl_devido THEN ''PAGA''
                  ELSE ''PENDENTE'' END AS situacao
      FROM totais) s
GROUP BY s.situacao
ORDER BY s.situacao
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q04', 'RF1, RF15, RF26-iv', 'INTERMEDIARIA', '
SELECT ed.cp_id_edicao, ed.nm_edicao,
       EXTRACT(YEAR FROM ed.dt_inicio_evento) AS ano_edicao,
       SUM(CASE WHEN p.vl_pagamento > 0 THEN p.vl_pagamento ELSE 0 END) AS receita_bruta,
       SUM(p.vl_pagamento) AS receita_liquida
FROM tbl_evento ev
JOIN tbl_edicao_evento ed       ON ed.ce_evento          = ev.cp_id_evento
JOIN tbl_categoria_inscricao c  ON c.ce_edicao           = ed.cp_id_edicao
JOIN tbl_inscricao i            ON i.ce_categoria        = c.cp_id_categoria
JOIN tbl_item_financeiro f      ON f.ce_inscricao        = i.cp_id_inscricao
JOIN tbl_pagamento p            ON p.ce_item_financeiro  = f.cp_id_item_financeiro
                               AND p.dt_confirmacao IS NOT NULL
WHERE ev.sg_evento = ''EV503''
GROUP BY ed.cp_id_edicao, ed.nm_edicao, ed.dt_inicio_evento
ORDER BY ed.dt_inicio_evento
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q05', 'RF14, RF26-v', 'INTERMEDIARIA', '
SELECT c.nm_categoria, p.tp_pagamento,
       SUM(p.vl_pagamento) AS receita
FROM tbl_pagamento p
JOIN tbl_item_financeiro f     ON f.cp_id_item_financeiro = p.ce_item_financeiro
JOIN tbl_inscricao i           ON i.cp_id_inscricao       = f.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.cp_id_categoria       = i.ce_categoria
WHERE p.dt_confirmacao >= TIMESTAMP ''2024-01-01 00:00:00''
  AND p.dt_confirmacao <  TIMESTAMP ''2024-02-01 00:00:00''
GROUP BY c.nm_categoria, p.tp_pagamento
ORDER BY c.nm_categoria, p.tp_pagamento
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q06', 'RF6, RF26-ii', 'AVANCADA', '
SELECT d.dia, d.nm_faixa,
       COUNT(*) AS inscricoes_no_dia,
       SUM(COUNT(*)) OVER (ORDER BY d.dia) AS inscricoes_acumuladas
FROM (SELECT CAST(i.dt_inscricao AS DATE) AS dia, fx.nm_faixa
      FROM tbl_categoria_inscricao c
      JOIN tbl_inscricao i        ON i.ce_categoria = c.cp_id_categoria
      JOIN tbl_faixa_inscricao fx ON fx.ce_edicao   = c.ce_edicao
                                 AND CAST(i.dt_inscricao AS DATE) BETWEEN fx.dt_inicio_faixa AND fx.dt_fim_faixa
      WHERE c.ce_edicao = 2513) d
GROUP BY d.dia, d.nm_faixa
ORDER BY d.dia
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q07', 'RF10, RF26-vii', 'AVANCADA', '
SELECT a.nm_atividade, a.tp_atividade, a.dt_inicio,
       COUNT(DISTINCT i.ce_pessoa) AS qtd_participantes,
       RANK() OVER (ORDER BY COUNT(DISTINCT i.ce_pessoa) DESC) AS posicao
FROM tbl_atividade a
LEFT JOIN tbl_inscricao_atividade ia ON ia.ce_atividade = a.cp_id_atividade
                                    AND ia.dt_cancelamento IS NULL
LEFT JOIN tbl_inscricao i            ON i.cp_id_inscricao = ia.ce_inscricao
WHERE a.ce_edicao = 2513
GROUP BY a.cp_id_atividade, a.nm_atividade, a.tp_atividade, a.dt_inicio
ORDER BY posicao, a.nm_atividade
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q08', 'RF4, RF27', 'AVANCADA', '
WITH base AS (
    SELECT p.nm_pessoa,
           c.nm_categoria,
           i.dt_inscricao,
           CASE
               WHEN EXISTS (
                   SELECT 1
                   FROM tbl_associacao_sbtc a
                   WHERE a.ce_pessoa = p.cp_id_pessoa
                     AND CAST(i.dt_inscricao AS DATE)
                         BETWEEN a.dt_inicio_associacao AND a.dt_fim_associacao
               ) THEN ''ASSOCIADO''
               ELSE ''NAO ASSOCIADO''
           END AS situacao_na_data
    FROM tbl_categoria_inscricao c
    JOIN tbl_inscricao i ON i.ce_categoria = c.cp_id_categoria
    JOIN tbl_pessoa p    ON p.cp_id_pessoa = i.ce_pessoa
    WHERE c.ce_edicao = 2513
)
SELECT nm_pessoa,
       nm_categoria,
       dt_inscricao,
       situacao_na_data,
       COUNT(*) OVER (PARTITION BY situacao_na_data) AS qtd_na_situacao
FROM base
ORDER BY dt_inscricao
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q09', 'RF6, RF12, RF27', 'INTERMEDIARIA', '
SELECT i.cp_id_inscricao, c.nm_categoria, fx.nm_faixa,
       ROUND(fx.vl_preco_base * c.fator_mult_preco, 2) AS vl_recalculado,
       f.vl_item_financeiro                            AS vl_registrado,
       f.vl_item_financeiro - ROUND(fx.vl_preco_base * c.fator_mult_preco, 2) AS diferenca,
       AVG(f.vl_item_financeiro) OVER (PARTITION BY fx.nm_faixa) AS media_da_faixa
FROM tbl_categoria_inscricao c
JOIN tbl_inscricao i        ON i.ce_categoria = c.cp_id_categoria
JOIN tbl_faixa_inscricao fx ON fx.ce_edicao   = c.ce_edicao
                           AND CAST(i.dt_inscricao AS DATE) BETWEEN fx.dt_inicio_faixa AND fx.dt_fim_faixa
JOIN tbl_item_financeiro f  ON f.ce_inscricao = i.cp_id_inscricao
                           AND f.tp_item_financeiro = ''INSCRICAO''
WHERE c.ce_edicao = 2513
ORDER BY i.cp_id_inscricao
');

INSERT INTO medicao.tbl_consulta_carga VALUES ('Q10', 'RF13, RF14', 'INTERMEDIARIA', '
SELECT p.tp_pagamento,
       SUM(p.vl_pagamento) AS vl_em_aberto,
       MIN(p.dt_criacao)   AS tentativa_mais_antiga,
       MAX(i.dt_inscricao) AS inscricao_mais_recente
FROM tbl_pagamento p
JOIN tbl_item_financeiro f ON f.cp_id_item_financeiro = p.ce_item_financeiro
JOIN tbl_inscricao i       ON i.cp_id_inscricao       = f.ce_inscricao
WHERE p.dt_confirmacao IS NULL
  AND p.dt_criacao < TIMESTAMP ''2023-01-01 00:00:00''
  AND f.dt_cancelamento IS NULL
GROUP BY p.tp_pagamento
ORDER BY vl_em_aberto DESC
');
