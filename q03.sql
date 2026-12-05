-- Q03 (RF9, RF12, RF13, RF26-iii) Quantidade e percentual de inscrições pagas, pendentes e
-- canceladas de uma edição. Só pagamentos confirmados contam como pagos (RF13).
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
FROM (SELECT CASE WHEN qtd_itens_ativos = 0 THEN 'CANCELADA'
                  WHEN vl_pago >= vl_devido THEN 'PAGA'
                  ELSE 'PENDENTE' END AS situacao
      FROM totais) s
GROUP BY s.situacao
ORDER BY s.situacao
