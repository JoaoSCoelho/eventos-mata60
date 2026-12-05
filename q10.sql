-- Q10 (RF13, RF14) Tentativas de pagamento ainda não confirmadas, criadas antes de 2023, de
-- itens não cancelados: valor em aberto e tentativa mais antiga por forma de pagamento.
SELECT p.tp_pagamento,
       SUM(p.vl_pagamento) AS vl_em_aberto,
       MIN(p.dt_criacao)   AS tentativa_mais_antiga,
       MAX(i.dt_inscricao) AS inscricao_mais_recente
FROM tbl_pagamento p
JOIN tbl_item_financeiro f ON f.cp_id_item_financeiro = p.ce_item_financeiro
JOIN tbl_inscricao i       ON i.cp_id_inscricao       = f.ce_inscricao
WHERE p.dt_confirmacao IS NULL
  AND p.dt_criacao < TIMESTAMP '2023-01-01 00:00:00'
  AND f.dt_cancelamento IS NULL
GROUP BY p.tp_pagamento
ORDER BY vl_em_aberto DESC
