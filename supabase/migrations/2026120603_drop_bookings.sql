-- Migration: Gỡ bỏ bảng bookings và trigger đặt lịch tư vấn 1:1 (ngoài phạm vi đề tài)

DROP TRIGGER IF EXISTS on_booking_inserted ON public.bookings;
DROP FUNCTION IF EXISTS public.handle_new_booking();
DROP TABLE IF EXISTS public.bookings;
