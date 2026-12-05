-- Q01 (RF3, RF12, RF26) Histórico de inscrições de um participante, localizado pelo CPF,
-- com evento, edição, categoria e valor devido (itens não cancelados).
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
WHERE p.cpf_pessoa = '00000001207'
GROUP BY p.nm_pessoa, ev.sg_evento, ed.nm_edicao, ed.dt_inicio_evento,
         c.nm_categoria, i.cp_id_inscricao, i.dt_inscricao
ORDER BY i.dt_inscricao
