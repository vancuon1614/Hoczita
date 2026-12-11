-- Migration: Bổ sung cột image_path cho ảnh minh họa của bảng custom_flashcards

ALTER TABLE public.custom_flashcards
  ADD COLUMN IF NOT EXISTS image_path text;
