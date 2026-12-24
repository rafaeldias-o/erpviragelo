-- Fichas técnicas iniciais dos gelos saborizados (valores informados pelo Rafael em 24/12/2026).
-- Rodar DEPOIS das migrações 021 e 022. Só INSERE linhas na tabela nova product_recipe_lines; não altera nenhum
-- produto, custo ou pedido. Produtos que já têm ficha técnica são ignorados (NOT EXISTS), então pode rodar mais de uma vez.
--
-- Cálculo por pacote (0,19kg):
--   Base de sabor: R$ 57,60 por kg, rende 250 pacotes                        -> R$ 0,2304
--   Embalagem (morango, coco, melancia, maçã verde, maracujá): R$ 166 / 1250 -> R$ 0,1328
--   Embalagem (Busca Brisa): R$ 100 / 500                                    -> R$ 0,2000
--   (Busca Brisa: 1kg de base também rende 250 pacotes.)

-- PASSO 1 — CONFIRA quais produtos serão afetados (rode só estes SELECTs primeiro):
SELECT id, name FROM stock_items
WHERE category = 'produto_acabado' AND deleted_at IS NULL AND name ILIKE '%saborizado%'
  AND (name ILIKE '%morango%' OR name ILIKE '%coco%' OR name ILIKE '%melancia%' OR name ILIKE '%ma%verde%' OR name ILIKE '%maracuj%')
ORDER BY name;
SELECT id, name FROM stock_items
WHERE category = 'produto_acabado' AND deleted_at IS NULL AND name ILIKE '%busca brisa%';

-- PASSO 2 — se as listas acima estão certas (5 sabores + Busca Brisa), rode os dois INSERTs abaixo.
INSERT INTO product_recipe_lines (product_id, ingredient_id, qty, mode, label, manual_paid, manual_yield)
SELECT p.id, NULL, 1, 'per_pack', v.label, v.paid, v.yield
FROM stock_items p
CROSS JOIN (VALUES ('Base de sabor', 57.60, 250), ('Embalagem', 166.00, 1250)) AS v(label, paid, yield)
WHERE p.category = 'produto_acabado' AND p.deleted_at IS NULL AND p.name ILIKE '%saborizado%'
  AND (p.name ILIKE '%morango%' OR p.name ILIKE '%coco%' OR p.name ILIKE '%melancia%' OR p.name ILIKE '%ma%verde%' OR p.name ILIKE '%maracuj%')
  AND NOT EXISTS (SELECT 1 FROM product_recipe_lines r WHERE r.product_id = p.id);

INSERT INTO product_recipe_lines (product_id, ingredient_id, qty, mode, label, manual_paid, manual_yield)
SELECT p.id, NULL, 1, 'per_pack', v.label, v.paid, v.yield
FROM stock_items p
CROSS JOIN (VALUES ('Base de sabor', 57.60, 250), ('Embalagem', 100.00, 500)) AS v(label, paid, yield)
WHERE p.category = 'produto_acabado' AND p.deleted_at IS NULL AND p.name ILIKE '%busca brisa%'
  AND NOT EXISTS (SELECT 1 FROM product_recipe_lines r WHERE r.product_id = p.id);
