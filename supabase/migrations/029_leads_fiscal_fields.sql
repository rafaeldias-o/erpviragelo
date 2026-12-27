-- Dados fiscais no lead (preenchidos ao cadastrar ou exigidos ao mover para "Fechado"). Só ACRESCENTA colunas.
ALTER TABLE leads ADD COLUMN IF NOT EXISTS person_type text;
ALTER TABLE leads ADD COLUMN IF NOT EXISTS cpf text;
ALTER TABLE leads ADD COLUMN IF NOT EXISTS cnpj text;
ALTER TABLE leads ADD COLUMN IF NOT EXISTS legal_name text;
ALTER TABLE leads ADD COLUMN IF NOT EXISTS ie_indicator text;
ALTER TABLE leads ADD COLUMN IF NOT EXISTS state_registration text;
ALTER TABLE leads ADD COLUMN IF NOT EXISTS city_ibge text;
