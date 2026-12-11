-- Migration: Bổ sung cột note (ghi chú/text thêm) và example (ví dụ) cho bảng custom_flashcards

ALTER TABLE public.custom_flashcards
  ADD COLUMN IF NOT EXISTS note text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS example text NOT NULL DEFAULT '';
