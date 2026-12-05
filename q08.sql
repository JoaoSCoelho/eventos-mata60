-- Q08 (RF4, RF27) Situação de associação à SBTC de cada inscrito de uma edição NA DATA DA
-- INSCRIÇÃO (e não na data atual), com o total de inscritos nessa situação.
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
               ) THEN 'ASSOCIADO'
               ELSE 'NAO ASSOCIADO'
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
ORDER BY dt_inscricao;