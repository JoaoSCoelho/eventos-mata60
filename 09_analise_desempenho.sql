/* =====================================================================
   EventOS - Marco 2 - Passo 9: análise de desempenho
   ---------------------------------------------------------------------
   Para cada consulta e plano: tempo médio e desvio padrão (amostral) das
   20 execuções, e speedup em relação ao baseline.
     speedup_i = média(tempo BASE) / tempo_i do plano      (i = 1..20)
   O speedup médio e o desvio padrão do speedup são calculados sobre os
   20 valores speedup_i de cada plano.
   ===================================================================== */

-- (1) tempo médio, desvio padrão e speedup por consulta e plano
WITH base AS (
    SELECT cd_consulta, AVG(vl_tempo_ms) AS media_base
    FROM medicao.tbl_tempo
    WHERE cd_plano = 'BASE'
    GROUP BY cd_consulta
)
SELECT t.cd_consulta, t.cd_plano,
       ROUND(AVG(t.vl_tempo_ms), 3)                        AS tempo_medio_ms,
       ROUND(STDDEV_SAMP(t.vl_tempo_ms), 3)                AS desvio_tempo_ms,
       ROUND(AVG(b.media_base / t.vl_tempo_ms), 2)         AS speedup_medio,
       ROUND(STDDEV_SAMP(b.media_base / t.vl_tempo_ms), 2) AS desvio_speedup
FROM medicao.tbl_tempo t
JOIN base b ON b.cd_consulta = t.cd_consulta
GROUP BY t.cd_consulta, t.cd_plano
ORDER BY t.cd_consulta, t.cd_plano;

-- (2) resumo por plano: tempo total da carga (soma das médias) e speedup da carga
WITH medias AS (
    SELECT cd_plano, cd_consulta, AVG(vl_tempo_ms) AS media
    FROM medicao.tbl_tempo
    GROUP BY cd_plano, cd_consulta
)
SELECT m.cd_plano,
       ROUND(SUM(m.media), 3) AS tempo_total_carga_ms,
       ROUND((SELECT SUM(media) FROM medias WHERE cd_plano = 'BASE') / SUM(m.media), 2) AS speedup_carga
FROM medias m
GROUP BY m.cd_plano
ORDER BY m.cd_plano;

-- (3) índices de cada plano e consultas em que o otimizador os utilizou
--     (procura o nome do índice no texto do plano guardado na medição)
SELECT i.cd_plano, i.nm_indice, i.nm_tabela, i.ds_colunas,
       COUNT(DISTINCT e.cd_consulta) AS qtd_consultas_que_usaram
FROM medicao.tbl_indice_plano i
LEFT JOIN medicao.tbl_plano_execucao e
       ON e.cd_plano = i.cd_plano
      AND e.tx_linha LIKE '% ' || i.nm_indice || ' %'
GROUP BY i.cd_plano, i.nm_indice, i.nm_tabela, i.ds_colunas
ORDER BY i.cd_plano, i.nm_indice;

SELECT DISTINCT i.cd_plano, i.nm_indice, e.cd_consulta
FROM medicao.tbl_indice_plano i
JOIN medicao.tbl_plano_execucao e
  ON e.cd_plano = i.cd_plano
 AND e.tx_linha LIKE '% ' || i.nm_indice || ' %'
ORDER BY i.cd_plano, i.nm_indice, e.cd_consulta;

-- (4) linhas lidas pelo índice de tbl_pagamento em Q10, mostrando o efeito
--     da 2a coluna do índice composto
SELECT cd_plano, cd_consulta, tx_linha
FROM medicao.tbl_plano_execucao
WHERE cd_consulta = 'Q10' AND tx_linha LIKE '%Index Scan%'
ORDER BY cd_plano, nr_linha;
