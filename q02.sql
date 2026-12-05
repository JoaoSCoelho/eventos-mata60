-- Q02 (RF5, RF26-i) Número de inscrições e de pessoas distintas por categoria de uma edição.
SELECT c.nm_categoria,
       COUNT(i.cp_id_inscricao)   AS qtd_inscricoes,
       COUNT(DISTINCT i.ce_pessoa) AS qtd_pessoas
FROM tbl_edicao_evento ed
JOIN tbl_categoria_inscricao c ON c.ce_edicao    = ed.cp_id_edicao
LEFT JOIN tbl_inscricao i      ON i.ce_categoria = c.cp_id_categoria
WHERE ed.cp_id_edicao = 2513
GROUP BY c.nm_categoria
ORDER BY qtd_inscricoes DESC, c.nm_categoria
