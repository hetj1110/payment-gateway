CREATE TABLE IF NOT EXISTS payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  idempotency_key varchar(255),
  merchant_id varchar(255),
  amount_bigint bigint NOT NULL,
  currency varchar(10) NOT NULL,
  payment_method JSONB,
  status varchar(50) NOT NULL DEFAULT 'pending',
  provider_ref varchar(255),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payments_idempotency ON payments(idempotency_key);
CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(status);
