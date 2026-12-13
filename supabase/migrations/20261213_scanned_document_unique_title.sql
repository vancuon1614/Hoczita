-- Chặn tên trùng trong cùng tài khoản, giữ dấu và không dịch tên.
-- Ràng buộc duy nhất bảo vệ cả khi nhiều thiết bị lưu cùng lúc.
-- Nếu dữ liệu cũ có tên trùng, migration dừng để xử lý thủ công, không xóa tài liệu.
CREATE UNIQUE INDEX IF NOT EXISTS idx_scanned_documents_user_normalized_title
ON public.scanned_documents (
  user_id,
  lower(btrim(regexp_replace(title, '[[:space:]]+', ' ', 'g')))
);
