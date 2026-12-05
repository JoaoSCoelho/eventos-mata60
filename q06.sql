-- Q06 (RF6, RF26-ii) Evolução diária e acumulada das inscrições de uma edição, indicando a
-- faixa de preço vigente em cada dia.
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
