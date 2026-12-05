-- ==============================================================
-- FİŞAPP KESİN SUPABASE KURULUMU VE ONARIM SCRIPTİ
-- Bu kodun tamamını Supabase Dashboard > SQL Editor alanına yapıştırıp "RUN" deyin.
-- Mevcut tablolarınız varsa bile bozmadan otomatik onarır.
-- ==============================================================

-- 1. Tablolar yoksa oluştur
CREATE TABLE IF NOT EXISTS public.user_profiles (
  id TEXT PRIMARY KEY,
  full_name TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  password_hash TEXT DEFAULT '',
  monthly_budget NUMERIC(12, 2) DEFAULT 25000.00,
  monthly_salary NUMERIC(12, 2) DEFAULT 0.00,
  is_premium BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.expenses (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  store_name TEXT DEFAULT '',
  amount NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  expense_date TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  category TEXT NOT NULL DEFAULT 'other',
  payment_method TEXT NOT NULL DEFAULT 'creditCard',
  is_receipt_scanned BOOLEAN DEFAULT false,
  receipt_image_path TEXT,
  receipt_raw_text TEXT,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.savings_goals (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  goal_type TEXT NOT NULL DEFAULT 'saveMoney',
  target_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  current_amount NUMERIC(12, 2) DEFAULT 0.00,
  target_date TIMESTAMP WITH TIME ZONE,
  icon_name TEXT DEFAULT 'savings',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 2. Eski şemadan kalan tüm RLS politikalarını dinamik olarak sil
-- (Kolon tipi değiştirirken hata oluşmaması için şarttır)
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN (
        SELECT schemaname, tablename, policyname
        FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename IN ('user_profiles', 'expenses', 'savings_goals')
    ) LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON %I.%I', r.policyname, r.schemaname, r.tablename);
    END LOOP;
END $$;

-- 3. Eski şemadan kalan auth.users Foreign Key kısıtlamalarını kaldır
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN (
        SELECT conname, conrelid::regclass AS table_name
        FROM pg_constraint
        WHERE contype = 'f'
          AND conrelid IN (
            'public.user_profiles'::regclass,
            'public.expenses'::regclass,
            'public.savings_goals'::regclass
          )
    ) LOOP
        EXECUTE format('ALTER TABLE %s DROP CONSTRAINT IF EXISTS %I', r.table_name, r.conname);
    END LOOP;
END $$;

-- 4. id ve user_id kolonlarını hem UUID hem de normal metin ID destekleyecek şekilde TEXT yap
ALTER TABLE public.user_profiles ALTER COLUMN id TYPE TEXT USING id::TEXT;
ALTER TABLE public.expenses ALTER COLUMN user_id TYPE TEXT USING user_id::TEXT;
ALTER TABLE public.savings_goals ALTER COLUMN user_id TYPE TEXT USING user_id::TEXT;

-- 5. Uygulama içi hızlı kayıt/giriş, maaş ve premium sütunlarını ekle
ALTER TABLE public.user_profiles ADD COLUMN IF NOT EXISTS password_hash TEXT DEFAULT '';
ALTER TABLE public.user_profiles ADD COLUMN IF NOT EXISTS monthly_salary NUMERIC(12, 2) DEFAULT 0.00;
ALTER TABLE public.user_profiles ADD COLUMN IF NOT EXISTS is_premium BOOLEAN DEFAULT false;
ALTER TABLE public.savings_goals ADD COLUMN IF NOT EXISTS goal_type TEXT DEFAULT 'saveMoney';

-- 6. İndeksler
CREATE INDEX IF NOT EXISTS idx_user_profiles_email ON public.user_profiles(email);
CREATE INDEX IF NOT EXISTS idx_expenses_user_id ON public.expenses(user_id);
CREATE INDEX IF NOT EXISTS idx_expenses_date ON public.expenses(expense_date DESC);
CREATE INDEX IF NOT EXISTS idx_savings_goals_user_id ON public.savings_goals(user_id);

-- 7. RLS (Satır Düzeyinde Güvenlik) Kapat ve Tüm API İzinlerini Aç
ALTER TABLE public.user_profiles DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses DISABLE ROW LEVEL SECURITY;
ALTER TABLE public.savings_goals DISABLE ROW LEVEL SECURITY;

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL ON TABLE public.user_profiles TO anon, authenticated, service_role;
GRANT ALL ON TABLE public.expenses TO anon, authenticated, service_role;
GRANT ALL ON TABLE public.savings_goals TO anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
