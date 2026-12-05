-- Q04 (RF1, RF15, RF26-iv) Receita bruta e líquida (descontados os reembolsos) de cada
-- edição de um evento, considerando apenas pagamentos confirmados.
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
WHERE ev.sg_evento = 'EV503'
GROUP BY ed.cp_id_edicao, ed.nm_edicao, ed.dt_inicio_evento
ORDER BY ed.dt_inicio_evento
