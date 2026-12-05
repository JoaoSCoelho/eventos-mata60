-- Q05 (RF14, RF26-v) Receita por categoria e forma de pagamento no mês de janeiro de 2024.
SELECT c.nm_categoria, p.tp_pagamento,
       SUM(p.vl_pagamento) AS receita
FROM tbl_pagamento p
JOIN tbl_item_financeiro f     ON f.cp_id_item_financeiro = p.ce_item_financeiro
JOIN tbl_inscricao i           ON i.cp_id_inscricao       = f.ce_inscricao
JOIN tbl_categoria_inscricao c ON c.cp_id_categoria       = i.ce_categoria
WHERE p.dt_confirmacao >= TIMESTAMP '2024-01-01 00:00:00'
  AND p.dt_confirmacao <  TIMESTAMP '2024-02-01 00:00:00'
GROUP BY c.nm_categoria, p.tp_pagamento
ORDER BY c.nm_categoria, p.tp_pagamento
