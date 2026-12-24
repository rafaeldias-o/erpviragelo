-- Permite linhas "manuais" na ficha técnica: um valor pago e quanto ele rende (ex.: 1kg de base de sabor a
-- R$ 57,60 rende 250 pacotes), sem precisar ter o item cadastrado/estocado. Só amplia a tabela criada na 021.
ALTER TABLE product_recipe_lines ALTER COLUMN ingredient_id DROP NOT NULL;
ALTER TABLE product_recipe_lines ADD COLUMN IF NOT EXISTS label text;
ALTER TABLE product_recipe_lines ADD COLUMN IF NOT EXISTS manual_paid numeric(14,4);   -- valor pago (R$)
ALTER TABLE product_recipe_lines ADD COLUMN IF NOT EXISTS manual_yield numeric(14,4);  -- quantos pacotes esse valor rende
ALTER TABLE product_recipe_lines DROP CONSTRAINT IF EXISTS recipe_line_source_check;
ALTER TABLE product_recipe_lines ADD CONSTRAINT recipe_line_source_check
  CHECK (ingredient_id IS NOT NULL OR (manual_paid IS NOT NULL AND manual_yield IS NOT NULL AND manual_yield > 0));
