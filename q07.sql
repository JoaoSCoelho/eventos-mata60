-- Q07 (RF10, RF26-vii) Inscritos ativos por atividade de uma edição, com ranking de procura.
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
