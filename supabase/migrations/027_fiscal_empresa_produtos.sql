-- Dados fiscais da empresa (emitente da NF-e) e dos produtos. Só ACRESCENTA colunas.
-- Nenhum produto ou cliente existente é alterado: produto sem NCM/CFOP/CSOSN próprio usa o padrão da empresa.
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_legal_name text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_trade_name text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_ie text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_crt text;           -- '4' = MEI
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_cnae text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_cep text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_street text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_number text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_complement text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_neighborhood text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_city text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_uf text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_city_ibge text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_default_ncm text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_default_cfop text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_default_csosn text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_nfe_series text;
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_provider text;      -- 'notaas'
ALTER TABLE company_settings ADD COLUMN IF NOT EXISTS fiscal_environment text;   -- 'homologacao' | 'producao'
ALTER TABLE stock_items ADD COLUMN IF NOT EXISTS fiscal_ncm text;
ALTER TABLE stock_items ADD COLUMN IF NOT EXISTS fiscal_cfop text;
ALTER TABLE stock_items ADD COLUMN IF NOT EXISTS fiscal_csosn text;

-- Preenche SOMENTE os campos fiscais novos (ainda vazios) com os dados informados pelo dono.
UPDATE company_settings SET
  fiscal_legal_name  = COALESCE(fiscal_legal_name,  '66.678.502 LUCIA MEDEIROS DIAS'),
  fiscal_trade_name  = COALESCE(fiscal_trade_name,  'ViraGelo'),
  fiscal_ie          = COALESCE(fiscal_ie,          '264326032'),
  fiscal_crt         = COALESCE(fiscal_crt,         '4'),
  fiscal_cnae        = COALESCE(fiscal_cnae,        '1099604'),
  fiscal_cep         = COALESCE(fiscal_cep,         '88706512'),
  fiscal_street      = COALESCE(fiscal_street,      'Rua Antônio de Pieri Sobrinho'),
  fiscal_number      = COALESCE(fiscal_number,      '441'),
  fiscal_neighborhood= COALESCE(fiscal_neighborhood,'Passagem'),
  fiscal_city        = COALESCE(fiscal_city,        'Tubarão'),
  fiscal_uf          = COALESCE(fiscal_uf,          'SC'),
  fiscal_city_ibge   = COALESCE(fiscal_city_ibge,   '4218707'),
  fiscal_default_ncm = COALESCE(fiscal_default_ncm, '22019000'),
  fiscal_default_cfop= COALESCE(fiscal_default_cfop,'5102'),
  fiscal_default_csosn=COALESCE(fiscal_default_csosn,'102'),
  fiscal_nfe_series  = COALESCE(fiscal_nfe_series,  '1'),
  fiscal_provider    = COALESCE(fiscal_provider,    'notaas'),
  fiscal_environment = COALESCE(fiscal_environment, 'homologacao');
-- (O CNPJ 66.678.502/0001-84 continua no campo CNPJ já existente da empresa.)
