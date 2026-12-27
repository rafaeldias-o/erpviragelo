-- Dados fiscais do cliente para emissão de NF-e (modelo 55): tipo de pessoa, razão social, inscrição estadual,
-- indicador de IE e código IBGE do município. CPF/CNPJ já existiam nas colunas cpf/cnpj.
-- Só ACRESCENTA colunas (todas opcionais no banco); a obrigatoriedade é validada no app ao salvar o cliente.
-- Nada do que já está cadastrado é alterado.
ALTER TABLE clients ADD COLUMN IF NOT EXISTS person_type text;
ALTER TABLE clients ADD COLUMN IF NOT EXISTS legal_name text;
ALTER TABLE clients ADD COLUMN IF NOT EXISTS state_registration text;
ALTER TABLE clients ADD COLUMN IF NOT EXISTS ie_indicator text;
ALTER TABLE clients ADD COLUMN IF NOT EXISTS city_ibge text;
ALTER TABLE clients DROP CONSTRAINT IF EXISTS clients_person_type_check;
ALTER TABLE clients ADD CONSTRAINT clients_person_type_check CHECK (person_type IS NULL OR person_type IN ('pf','pj'));
ALTER TABLE clients DROP CONSTRAINT IF EXISTS clients_ie_indicator_check;
ALTER TABLE clients ADD CONSTRAINT clients_ie_indicator_check CHECK (ie_indicator IS NULL OR ie_indicator IN ('1','2','9'));
