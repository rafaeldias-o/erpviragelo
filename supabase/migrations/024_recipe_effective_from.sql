-- Ficha técnica com data de vigência: cada alteração vale a partir de uma data e o custo de períodos
-- passados continua usando a ficha que estava vigente na época.
-- As linhas já existentes recebem 1900-01-01 (valem desde sempre, como antes).
ALTER TABLE product_recipe_lines ADD COLUMN IF NOT EXISTS effective_from date NOT NULL DEFAULT '1900-01-01';
CREATE INDEX IF NOT EXISTS idx_product_recipe_lines_product_from ON product_recipe_lines(product_id, effective_from);
