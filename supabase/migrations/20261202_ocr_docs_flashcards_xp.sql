-- Migration: Kho tài liệu quét OCR, Custom Flashcards từ OCR, và hệ thống XP/Level

-- 1. Thêm cột xp và level vào bảng profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS xp integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS level integer NOT NULL DEFAULT 1;

-- Hàm RPC cộng XP và tự động cập nhật level = floor(xp / 100) + 1
CREATE OR REPLACE FUNCTION public.add_user_xp(p_user_id uuid, p_amount integer)
RETURNS TABLE(xp integer, level integer)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_new_xp integer;
  v_new_level integer;
BEGIN
  IF p_amount <= 0 THEN
    SELECT p.xp, p.level INTO v_new_xp, v_new_level
    FROM public.profiles p
    WHERE p.id = p_user_id;
    RETURN QUERY SELECT COALESCE(v_new_xp, 0), COALESCE(v_new_level, 1);
    RETURN;
  END IF;

  UPDATE public.profiles
  SET
    xp = COALESCE(public.profiles.xp, 0) + p_amount,
    level = FLOOR((COALESCE(public.profiles.xp, 0) + p_amount) / 100.0)::integer + 1
  WHERE id = p_user_id
  RETURNING public.profiles.xp, public.profiles.level INTO v_new_xp, v_new_level;

  RETURN QUERY SELECT COALESCE(v_new_xp, 0), COALESCE(v_new_level, 1);
END;
$$;

-- 2. Bảng scanned_documents (Kho tài liệu quét OCR)
CREATE TABLE IF NOT EXISTS public.scanned_documents (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title text NOT NULL,
  subject text NOT NULL DEFAULT 'Tiếng Anh',
  raw_text text NOT NULL,
  image_path text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_scanned_documents_user_created
  ON public.scanned_documents(user_id, created_at DESC);

ALTER TABLE public.scanned_documents ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own scanned_documents" ON public.scanned_documents;
CREATE POLICY "Users can view own scanned_documents"
  ON public.scanned_documents FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert own scanned_documents" ON public.scanned_documents;
CREATE POLICY "Users can insert own scanned_documents"
  ON public.scanned_documents FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own scanned_documents" ON public.scanned_documents;
CREATE POLICY "Users can update own scanned_documents"
  ON public.scanned_documents FOR UPDATE
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete own scanned_documents" ON public.scanned_documents;
CREATE POLICY "Users can delete own scanned_documents"
  ON public.scanned_documents FOR DELETE
  USING (auth.uid() = user_id);

-- 3. Bảng custom_flashcards (Flashcard tạo từ tài liệu quét OCR)
CREATE TABLE IF NOT EXISTS public.custom_flashcards (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  document_id uuid REFERENCES public.scanned_documents(id) ON DELETE CASCADE,
  word text NOT NULL,
  meaning text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_custom_flashcards_user_doc
  ON public.custom_flashcards(user_id, document_id, created_at DESC);

ALTER TABLE public.custom_flashcards ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own custom_flashcards" ON public.custom_flashcards;
CREATE POLICY "Users can view own custom_flashcards"
  ON public.custom_flashcards FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert own custom_flashcards" ON public.custom_flashcards;
CREATE POLICY "Users can insert own custom_flashcards"
  ON public.custom_flashcards FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own custom_flashcards" ON public.custom_flashcards;
CREATE POLICY "Users can update own custom_flashcards"
  ON public.custom_flashcards FOR UPDATE
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete own custom_flashcards" ON public.custom_flashcards;
CREATE POLICY "Users can delete own custom_flashcards"
  ON public.custom_flashcards FOR DELETE
  USING (auth.uid() = user_id);

-- 4. Storage Bucket 'scanned-docs' cho ảnh tài liệu quét
INSERT INTO storage.buckets (id, name, public)
VALUES ('scanned-docs', 'scanned-docs', false)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Users can upload own scanned-docs" ON storage.objects;
CREATE POLICY "Users can upload own scanned-docs"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'scanned-docs'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Users can view own scanned-docs" ON storage.objects;
CREATE POLICY "Users can view own scanned-docs"
  ON storage.objects FOR SELECT
  USING (
    bucket_id = 'scanned-docs'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Users can delete own scanned-docs" ON storage.objects;
CREATE POLICY "Users can delete own scanned-docs"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'scanned-docs'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );
