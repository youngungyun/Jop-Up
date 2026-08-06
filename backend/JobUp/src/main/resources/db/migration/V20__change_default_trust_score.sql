ALTER TABLE trust_score
ALTER COLUMN score SET DEFAULT 100;

UPDATE trust_score SET score = 100;